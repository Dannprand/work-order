import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'http_client.dart';
import 'token_store.dart';

typedef Json = Map<String, dynamic>;

/// kesalahan dari server atau jaringan, dengan pesan yang siap ditampilkan.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message, {this.errors = const {}});

  /// `null` berarti request tidak sampai ke server (offline, timeout).
  final int? statusCode;
  final String message;

  /// kesalahan validasi 422 per field, misalnya `errors['username']`.
  final Map<String, List<String>> errors;

  bool get isUnauthorized => statusCode == 401;
  bool get isValidation => statusCode == 422;

  String? firstError(String field) => errors[field]?.firstOrNull;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Isi file dari `GET /files/{id}` atau unduhan PDF/CSV.
class ApiFile {
  const ApiFile(this.bytes, this.contentType, this.fileName);

  final Uint8List bytes;
  final String? contentType;
  final String? fileName;
}

/// Klien REST Helpdesk API v1 (lihat `Helpdesk-mobile.postman_collection.json`).
///
/// Token disimpan di [TokenStore] agar user tetap masuk setelah aplikasi
/// ditutup; panggil [restoreSession] saat aplikasi dibuka.
class ApiClient {
  ApiClient({http.Client? httpClient, TokenStore? tokenStore})
    : _http = httpClient ?? createHttpClient(),
      _store = tokenStore ?? SecureTokenStore();

  final http.Client _http;
  final TokenStore _store;

  /// Mencetak setiap request ke konsol `flutter run` (hanya mode debug):
  /// method, path, status, durasi, dan *bentuk* JSON balasan (nama field +
  /// tipe, tanpa nilai) untuk mencocokkan field server dengan `api_mapping`.
  /// Nilai tidak dicetak supaya token dan data pribadi tidak masuk log.
  /// Test mematikannya di `flutter_test_config.dart`.
  static bool debugLog = kDebugMode;

  /// Dipanggil saat server membalas 401 (token kedaluwarsa atau dicabut),
  /// supaya aplikasi bisa kembali ke halaman login.
  void Function()? onUnauthorized;

  String? _token;

  String? get token => _token;

  bool get isSignedIn => _token != null;

  /// Header untuk memuat gambar langsung, misalnya
  /// `Image.network(api.fileUrl(id).toString(), headers: api.authHeaders)`.
  Map<String, String> get authHeaders => {
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Uri fileUrl(int attachmentId, {bool download = false}) =>
      _uri('files/$attachmentId', download ? {'download': 1} : null);

  void close() => _http.close();

  // ---------------------------------------------------------------- Auth

  /// Login dengan NIK. Token dan user disimpan untuk [restoreSession].
  Future<Json> login(String username, String password) async {
    final json = await post('login', {
      'username': username,
      'password': password,
      'device_name': ApiConfig.deviceName,
    });
    // Balasan 200 tanpa token berarti yang menjawab bukan API yang benar.
    if (json['token'] is! String || json['user'] is! Json) {
      throw const ApiException(200, _unreadable);
    }
    await _startSession(json);
    return json;
  }

  /// Memulihkan sesi tersimpan; mengembalikan user, atau `null` bila harus
  /// login. Token diperiksa ke `GET /me`. Bila server tidak terjangkau,
  /// user tersimpan dipakai agar aplikasi tetap bisa dibuka.
  Future<Json?> restoreSession() async {
    final StoredSession? stored;
    try {
      stored = await _store.read();
    } on Exception {
      // Penyimpanan rusak (mis. kunci Keystore berganti): mulai dari login.
      await _store.clear().catchError((_) {});
      return null;
    }
    if (stored == null) return null;

    _token = stored.token;
    try {
      final json = await me();
      // Respons bisa berupa user langsung atau dibungkus `data`/`user`.
      final user = (json['user'] ?? json['data'] ?? json) as Json;
      await _store.write(stored.token, user);
      return user;
    } on ApiException catch (e) {
      // 401 sudah menghapus sesi di [_error].
      if (e.isUnauthorized) return null;
      return stored.user;
    }
  }

  Future<void> _startSession(Json json) async {
    _token = json['token'] as String;
    await _store.write(_token!, json['user'] as Json);
  }

  Future<Json> sendRegisterCode({
    required String username,
    required String name,
    required String email,
  }) => post('register/code', {
    'username': username,
    'name': name,
    'email': email,
  });

  /// Langkah kedua registrasi; langsung masuk seperti [login].
  Future<Json> register({
    required String email,
    required String code,
    required String password,
  }) async {
    final json = await post('register', {
      'email': email,
      'code': code,
      'password': password,
      'password_confirmation': password,
      'device_name': ApiConfig.deviceName,
    });
    await _startSession(json);
    return json;
  }

  Future<Json> forgotPassword(String login) =>
      post('forgot-password', {'login': login});

  Future<Json> resetPassword({
    required String resetToken,
    required String email,
    required String password,
  }) => post('reset-password', {
    'token': resetToken,
    'email': email,
    'password': password,
    'password_confirmation': password,
  });

  Future<Json> me() => get('me');

  /// Kirim [email], [newPassword], atau keduanya.
  Future<Json> updateProfile({
    required String currentPassword,
    String? email,
    String? newPassword,
  }) => patch('me', {
    'current_password': currentPassword,
    'email': ?email,
    if (newPassword != null) ...{
      'password': newPassword,
      'password_confirmation': newPassword,
    },
  });

  /// Mendaftarkan HP ini sebagai penerima push untuk user yang sedang masuk.
  /// [fid] adalah Firebase Installation ID.
  Future<Json> registerDevice(String fid) => post('devices', {
    'fid': fid,
    'platform': defaultTargetPlatform.name.toLowerCase(),
  });

  /// [fid] ikut dikirim agar server berhenti mengirim push ke HP ini.
  /// Sesi lokal tetap dihapus meski server tidak terjangkau.
  Future<void> logout({String? fid}) async {
    if (_token == null) return;
    try {
      await post('logout', {'fid': ?fid});
    } finally {
      await _endSession();
    }
  }

  Future<void> _endSession() async {
    _token = null;
    await _store.clear();
  }

  // ------------------------------------------------- Metadata & dashboard

  Future<Json> metadata() => get('metadata');

  /// [from] dan [to] berformat `YYYY-MM-DD` (Asia/Jakarta).
  /// [from]/[to] berformat YYYY-MM-DD; lihat `dashboardDayToApi`.
  Future<Json> dashboard({String? from, String? to}) =>
      get('dashboard', {'from': from, 'to': to});

  // ---------------------------------------------------------------- Files

  /// [inline] = hanya gambar (foto work order, foto serah terima pinjaman).
  Future<Json> uploadFile(
    List<int> bytes,
    String fileName, {
    bool inline = false,
  }) => _send(
    'POST',
    _uri('attachments'),
    multipart: (
      file: http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      fields: {'inline': inline ? '1' : '0'},
    ),
  ).then(_json);

  Future<ApiFile> downloadFile(int attachmentId, {bool download = false}) =>
      _file(fileUrl(attachmentId, download: download));

  Future<void> deleteUpload(int attachmentId) =>
      delete('attachments/$attachmentId');

  // -------------------------------------------------------- Tickets & chat

  /// [status]: open | in_progress | complete. [group]: active | completed.
  /// [sort]: priority | newest | oldest | updated.
  Future<Json> tickets({
    int page = 1,
    String? status,
    String? group,
    bool mine = false,
    String? query,
    int? unitId,
    int? categoryId,
    String? priority,
    String? sort,
  }) => get('tickets', {
    'page': page,
    'status': status,
    'group': group,
    'mine': mine ? 1 : null,
    'q': query,
    'unit_id': unitId,
    'category_id': categoryId,
    'priority': priority,
    'sort': sort,
  });

  Future<Json> createTicket({
    required int unitId,
    required int categoryId,
    required String title,
    required String descriptionHtml,
    Map<String, dynamic> fields = const {},
    List<int> attachmentIds = const [],
  }) => post('tickets', {
    'unit_id': unitId,
    'category_id': categoryId,
    'title': title,
    'description_html': descriptionHtml,
    'fields': fields,
    'attachment_ids': attachmentIds,
  });

  Future<Json> ticket(int id) => get('tickets/$id');

  /// [before] = id pesan tertua yang sudah dimuat, untuk memuat yang lebih lama.
  Future<Json> messages(int ticketId, {int? before}) =>
      get('tickets/$ticketId/messages', {'before': before});

  Future<Json> sendMessage(
    int ticketId, {
    String? body,
    List<int> attachmentIds = const [],
  }) => post('tickets/$ticketId/messages', {
    'body': ?body,
    'attachments': attachmentIds,
  });

  Future<Json> ticketActivities(int ticketId, {int page = 1}) =>
      get('tickets/$ticketId/activities', {'page': page});

  Future<Json> assignTicket(int ticketId, int assigneeId) =>
      patch('tickets/$ticketId/assign', {'assignee_id': assigneeId});

  Future<Json> transferTicket(
    int ticketId, {
    required int toUserId,
    int? fromUserId,
    String? note,
  }) => post('tickets/$ticketId/transfer', {
    'to_user_id': toUserId,
    'from_user_id': fromUserId,
    'note': note,
  });

  Future<Json> releaseTicket(int ticketId, {int? userId}) =>
      post('tickets/$ticketId/release', {'user_id': userId});

  /// [priority]: low | normal | high | urgent.
  Future<Json> setTicketPriority(int ticketId, String priority) =>
      patch('tickets/$ticketId/priority', {'priority': priority});

  /// [status]: complete | in_progress (buka kembali).
  Future<Json> setTicketStatus(int ticketId, String status, {String? note}) =>
      patch('tickets/$ticketId/status', {'status': status, 'note': note});

  // ------------------------------------------------------------ My requests

  /// [source]: ticket | facility. [sort]: updated | newest | oldest.
  Future<Json> myRequests({
    int page = 1,
    String? status,
    String? source,
    String? query,
    String? sort,
  }) => get('my-requests', {
    'page': page,
    'status': status,
    'source': source,
    'q': query,
    'sort': sort,
  });

  // ---------------------------------------------- Loans & IT inventory

  /// [status]: available | reserved | borrowed | maintenance.
  Future<Json> assets({int page = 1, String? status, String? query}) =>
      get('assets', {'page': page, 'status': status, 'q': query});

  Future<Json> createAsset({
    required String code,
    required String name,
    String? serial,
    String? location,
  }) => post('assets', {
    'code': code,
    'name': name,
    'serial': serial,
    'location': location,
  });

  /// [status]: available | maintenance.
  Future<Json> setAssetStatus(int assetId, String status) =>
      patch('assets/$assetId/status', {'status': status});

  Future<Json> loans({int page = 1, String? status, String? query}) =>
      get('loans', {'page': page, 'status': status, 'q': query});

  Future<Json> requestLoan(List<int> assetIds, String purpose) =>
      post('loans', {'asset_ids': assetIds, 'purpose': purpose});

  Future<Json> checkoutLoan(int loanId, {required int photoId, String? note}) =>
      _loanTransition(loanId, 'checkout', {'photo_id': photoId, 'note': note});

  /// [conditions]: per asset id, `good` atau `damaged`.
  Future<Json> returnLoan(
    int loanId,
    Map<int, String> conditions, {
    String? note,
  }) => _loanTransition(loanId, 'return', {
    'conditions': conditions.map((id, c) => MapEntry('$id', c)),
    'note': note,
  });

  Future<Json> approveLoan(int loanId, {String? note}) =>
      _loanTransition(loanId, 'approve', {'note': note});

  Future<Json> rejectLoan(int loanId, {String? note}) =>
      _loanTransition(loanId, 'reject', {'note': note});

  Future<Json> cancelLoan(int loanId, {String? note}) =>
      _loanTransition(loanId, 'cancel', {'note': note});

  Future<Json> _loanTransition(int loanId, String action, Json body) =>
      patch('loans/$loanId/transition', {'action': action, ...body});

  // ------------------------------------- Building & Facility work orders

  /// Filter lain (job_type, scope, scale, floor, sort) lewat [filters].
  Future<Json> facilityJobs({
    int page = 1,
    String? status,
    String? query,
    Map<String, Object?> filters = const {},
  }) => get('facility-jobs', {
    'page': page,
    'status': status,
    'q': query,
    ...filters,
  });

  /// [photoIds]: 1–6 gambar yang diunggah dengan `inline: true`.
  /// [asStaff]: server memeriksa laporan staf B&F dan Super Admin seperti
  /// data lengkap, sehingga `status` wajib (422 bila kosong).
  Future<Json> reportFacilityProblem({
    required String description,
    required List<int> photoIds,
    String? location,
    String? floor,
    bool asStaff = false,
  }) => post('facility-jobs', {
    'description': description,
    'photo_ids': photoIds,
    'location': location,
    'floor': floor,
    if (asStaff) 'status': 'open',
  });

  Future<Json> facilityJob(int jobId) => get('facility-jobs/$jobId');

  Future<Json> facilityJobActivities(int jobId) =>
      get('facility-jobs/$jobId/activities');

  /// Body sesuai Postman: job_type, priority, scope, scope_engineering,
  /// scale, inventory_no, note.
  Future<Json> takeFacilityJob(int jobId, Json classification) =>
      post('facility-jobs/$jobId/take', classification);

  /// [status]: in_progress | done (opsional).
  Future<Json> postFacilityUpdate(
    int jobId, {
    required String note,
    String? status,
    List<int> photoIds = const [],
  }) => post('facility-jobs/$jobId/updates', {
    'note': note,
    'status': status,
    'photo_ids': photoIds,
  });

  Future<Json> setFacilityJobStatus(
    int jobId,
    String status, {
    String? progressNote,
  }) => patch('facility-jobs/$jobId/status', {
    'status': status,
    'progress_note': progressNote,
  });

  /// Edit penuh: `description` dan `status` wajib.
  Future<Json> updateFacilityJob(int jobId, Json data) =>
      patch('facility-jobs/$jobId', data);

  Future<void> deleteFacilityJob(int jobId) => delete('facility-jobs/$jobId');

  Future<ApiFile> facilityJobPdf(int jobId) =>
      _file(_uri('facility-jobs/$jobId/pdf'));

  Future<ApiFile> exportFacilityJobs([
    Map<String, Object?> filters = const {},
  ]) => _file(_uri('facility-jobs/export', filters));

  // ------------------------------------------------- Work order forms

  Future<Json> facilityJobForms(int jobId) => get('facility-jobs/$jobId/forms');

  /// [type]: damage (form 008) | purchase (form 007).
  Future<Json> facilityFormDefaults(int jobId, String type) =>
      get('facility-jobs/$jobId/forms/defaults', {'type': type});

  Future<Json> createFacilityForm(int jobId, String type, Json data) =>
      post('facility-jobs/$jobId/forms', {'type': type, 'data': data});

  Future<Json> updateFacilityForm(int formId, Json data) =>
      patch('facility-job-forms/$formId', {'data': data});

  Future<void> deleteFacilityForm(int formId) =>
      delete('facility-job-forms/$formId');

  Future<ApiFile> facilityFormPdf(int formId) =>
      _file(_uri('facility-job-forms/$formId/pdf'));

  // -------------------------------------------------- Facility inventory

  Future<Json> facilityAssets({
    int page = 1,
    String? query,
    Map<String, Object?> filters = const {},
  }) => get('facility-assets', {'page': page, 'q': query, ...filters});

  Future<Json> createFacilityAsset(Json data) => post('facility-assets', data);

  /// Kirim semua field; field opsional yang tidak dikirim akan dikosongkan.
  Future<Json> updateFacilityAsset(int id, Json data) =>
      patch('facility-assets/$id', data);

  Future<void> deleteFacilityAsset(int id) => delete('facility-assets/$id');

  Future<ApiFile> exportFacilityAssets([
    Map<String, Object?> filters = const {},
  ]) => _file(_uri('facility-assets/export', filters));

  // ------------------------------------- Users & departments (Super Admin)

  Future<Json> users({int page = 1, Map<String, Object?> filters = const {}}) =>
      get('users', {'page': page, ...filters});

  Future<Json> createUser(Json data) => post('users', data);

  Future<Json> updateUser(int userId, Json changes) =>
      patch('users/$userId', changes);

  Future<void> deleteUser(int userId) => delete('users/$userId');

  Future<Json> departments({int page = 1, String? query}) =>
      get('departments', {'page': page, 'q': query});

  Future<Json> createDepartment(String name) =>
      post('departments', {'name': name});

  Future<Json> renameDepartment(int departmentId, String name) =>
      patch('departments/$departmentId', {'name': name});

  Future<void> deleteDepartment(int departmentId) =>
      delete('departments/$departmentId');

  // ------------------------------------------------------------ Real-time

  /// Dipakai klien Pusher untuk private channel (`private-helpdesk.*`).
  Future<Json> authorizeChannel(String socketId, String channelName) => _send(
    'POST',
    ApiConfig.broadcastingAuthUrl,
    form: {'socket_id': socketId, 'channel_name': channelName},
  ).then(_json);

  // ------------------------------------------------------ Generic requests

  Future<Json> get(String path, [Map<String, Object?>? query]) =>
      _send('GET', _uri(path, query)).then(_json);

  Future<Json> post(String path, [Json? body]) =>
      _send('POST', _uri(path), body: body).then(_json);

  Future<Json> patch(String path, [Json? body]) =>
      _send('PATCH', _uri(path), body: body).then(_json);

  Future<void> delete(String path) => _send('DELETE', _uri(path));

  Uri _uri(String path, [Map<String, Object?>? query]) {
    final uri = ApiConfig.apiRoot.resolve(path);
    final params = {
      for (final MapEntry(:key, :value) in (query ?? {}).entries)
        if (value != null && value != '') key: '$value',
    };
    return params.isEmpty ? uri : uri.replace(queryParameters: params);
  }

  Future<ApiFile> _file(Uri uri) async {
    final response = await _send('GET', uri, acceptJson: false);
    final disposition = response.headers['content-disposition'];
    final fileName = disposition == null
        ? null
        : RegExp(r'filename="?([^";]+)"?').firstMatch(disposition)?.group(1);
    return ApiFile(
      response.bodyBytes,
      response.headers['content-type'],
      fileName,
    );
  }

  Future<http.Response> _send(
    String method,
    Uri uri, {
    Json? body,
    Map<String, String>? form,
    ({http.MultipartFile file, Map<String, String> fields})? multipart,
    bool acceptJson = true,
  }) async {
    final http.BaseRequest request;
    if (multipart != null) {
      request = http.MultipartRequest(method, uri)
        ..files.add(multipart.file)
        ..fields.addAll(multipart.fields);
    } else {
      final plain = http.Request(method, uri);
      if (body != null) {
        plain.headers['Content-Type'] = 'application/json';
        plain.body = jsonEncode(body);
      } else if (form != null) {
        plain.bodyFields = form;
      }
      request = plain;
    }
    request.headers.addAll(authHeaders);
    // Server tetap membalas kesalahan sebagai JSON selama Accept-nya JSON.
    if (!acceptJson) request.headers['Accept'] = '*/*, application/json';

    final started = DateTime.now();
    final label = '$method ${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _http.send(request).timeout(ApiConfig.requestTimeout),
      ).timeout(ApiConfig.requestTimeout);
    } on TimeoutException {
      _log('$label → timeout');
      throw const ApiException(null, 'Server tidak merespons. Coba lagi.');
    } on http.ClientException catch (e) {
      _log('$label → tidak terhubung (${e.message})');
      throw const ApiException(
        null,
        'Tidak dapat terhubung ke server. Periksa koneksi jaringan.',
      );
    }

    if (debugLog) {
      final ms = DateTime.now().difference(started).inMilliseconds;
      _log('$label → ${response.statusCode} (${ms}ms) ${_bodyShape(response)}');
    }
    if (response.statusCode >= 400) {
      final error = _error(response);
      _log('$label → kesalahan ditampilkan: ${error.message}');
      throw error;
    }
    return response;
  }

  static void _log(String line) {
    if (debugLog) debugPrint('[API] $line', wrapWidth: 900);
  }

  /// Bentuk balasan untuk log: JSON → struktur field, selain itu tipe + ukuran.
  static String _bodyShape(http.Response response) {
    if (response.bodyBytes.isEmpty) return '(kosong)';
    final type = response.headers['content-type'] ?? '';
    if (!type.contains('json')) {
      return '[$type, ${response.bodyBytes.length} B]';
    }
    try {
      return jsonShape(jsonDecode(utf8.decode(response.bodyBytes)));
    } on FormatException {
      return '[JSON tidak valid, ${response.bodyBytes.length} B]';
    }
  }

  /// `{"data":[{"id":1,"name":"A"}],"token":"x"}` → `{data: [1× {id: int,
  /// name: str}], token: str}`.
  @visibleForTesting
  static String jsonShape(Object? value, [int depth = 0]) => switch (value) {
    null => 'null',
    bool() => 'bool',
    int() => 'int',
    double() => 'double',
    String() => 'str',
    List() when value.isEmpty => '[]',
    // Elemen daftar bisa berbeda bentuk; gabungkan field dari semuanya.
    List() => '[${value.length}× ${jsonShape(_mergeMaps(value), depth)}]',
    Map() when depth >= 5 => '{…}',
    Map() =>
      '{${[for (final MapEntry(:key, value: v) in value.entries) '$key: ${jsonShape(v, depth + 1)}'].join(', ')}}',
    _ => value.runtimeType.toString(),
  };

  static Object? _mergeMaps(List<Object?> list) {
    if (!list.every((e) => e is Map)) return list.first;
    final merged = <String, Object?>{};
    for (final item in list.cast<Map>()) {
      for (final MapEntry(:key, :value) in item.entries) {
        // Pakai contoh yang bukan null bila ada, supaya tipenya terlihat.
        if (merged[key] == null) merged['$key'] = value;
      }
    }
    return merged;
  }

  Json _json(http.Response response) {
    if (response.bodyBytes.isEmpty) return const {};
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // Mis. halaman login Wi-Fi atau proxy yang membalas HTML dengan 200.
      throw ApiException(response.statusCode, _unreadable);
    }
    // Beberapa endpoint (mis. daftar form) bisa membalas array polos.
    return decoded is Json ? decoded : {'data': decoded};
  }

  ApiException _error(http.Response response) {
    final status = response.statusCode;
    if (status == 401) {
      _endSession().ignore();
      onUnauthorized?.call();
    }

    String? message;
    var errors = const <String, List<String>>{};
    try {
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is Json) {
        message = json['message'] as String?;
        if (json['errors'] case final Map<String, dynamic> raw) {
          errors = {
            for (final MapEntry(:key, :value) in raw.entries)
              key: [for (final e in value as List) '$e'],
          };
        }
      }
    } on FormatException {
      // Balasan bukan JSON (mis. halaman kesalahan proxy); pakai pesan umum.
    }

    // Pesan server (berbahasa Inggris) hanya dipakai bila menjelaskan hal
    // spesifik (409, 422); status lain memakai pesan Indonesia yang tetap.
    final specific = status == 409 || status == 422;
    return ApiException(
      status,
      specific
          ? errors.values.firstOrNull?.firstOrNull ??
                message ??
                _defaultMessage(status)
          : _defaultMessage(status),
      errors: errors,
    );
  }

  static const _unreadable =
      'Balasan server tidak bisa dibaca. Coba lagi nanti.';

  static String _defaultMessage(int status) => switch (status) {
    401 => 'Sesi berakhir. Silakan masuk kembali.',
    403 => 'Anda tidak punya akses untuk tindakan ini.',
    404 => 'Data tidak ditemukan.',
    409 => 'Tindakan ini tidak bisa dilakukan pada status saat ini.',
    422 => 'Data yang dikirim tidak valid.',
    429 => 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
    >= 500 => 'Terjadi kesalahan di server. Coba lagi nanti.',
    _ => 'Permintaan gagal ($status).',
  };
}

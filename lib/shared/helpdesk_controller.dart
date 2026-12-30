import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;

import '../admin/admin_model.dart';
import '../api/api_client.dart';
import '../api/api_config.dart';
import '../api/api_mapping.dart';
import '../api/realtime_client.dart';
import '../home/dashboard_model.dart';
import '../facility/facility_form_model.dart';
import '../facility/facility_job_model.dart';
import '../inventory/facility_asset_model.dart';
import '../loan/loan_model.dart';
import '../profile/profile_attribute.dart';
import '../request/request_model.dart';
import '../services/service_model.dart';
import 'notification_model.dart';
import 'notification_text.dart';

enum LoadState { loading, ready, failed }

/// Batas halaman yang diambil per daftar, agar akun dengan riwayat sangat
/// panjang tidak membuat pemuatan awal lambat.
const _maxPages = 10;

class HelpdeskController extends ChangeNotifier {
  /// [realtimeConnector] mengganti WebSocket sungguhan di test; bila
  /// diberikan, real-time aktif walau `REVERB_APP_KEY` kosong.
  HelpdeskController({
    required this.api,
    required this._user,
    this.realtimeConnector,
  });

  final RealtimeConnector? realtimeConnector;

  final ApiClient api;
  Json _user;

  int get userId => (_user['id'] as num?)?.toInt() ?? 0;

  /// Staf dan Super Admin punya daftar "Tugas saya"; pemohon tidak.
  bool get isStaff => const ['staff', 'super_admin'].contains(_user['role']);

  Map<ProfileAttribute, String> get profile => {
    ProfileAttribute.name: '${_user['name'] ?? _user['username'] ?? '-'}',
    ProfileAttribute.email: '${_user['email'] ?? ''}',
    ProfileAttribute.unit: switch (_user['department']) {
      {'name': final String name} => name,
      _ => '',
    },
    ProfileAttribute.role: roleLabel(_user['role']),
  };

  /// Staf unit IT (dan Super Admin) mengelola peminjaman dan inventaris IT.
  bool get isItStaff =>
      _user['role'] == 'super_admin' ||
      (_user['role'] == 'staff' &&
          _metadata['it_unit_id'] != null &&
          _user['department_id'] == _metadata['it_unit_id']);

  /// Staf Building & Facility (dan Super Admin) mengelola work order dan
  /// inventaris Building & Facility. Server menentukannya lewat
  /// `metadata.facility_access`; departemen hanya cadangan bila tidak ada.
  bool get isFacilityStaff =>
      _user['role'] == 'super_admin' ||
      (_user['role'] == 'staff' &&
          switch (_metadata['facility_access']) {
            final bool access => access,
            _ =>
              _metadata['facility_unit_id'] != null &&
                  _user['department_id'] == _metadata['facility_unit_id'],
          });

  Json _metadata = const {};
  List<ServiceUnit> serviceUnits = const [];

  /// Batas ukuran satu berkas unggahan, dalam KB.
  int get maxUploadKb => (_metadata['max_upload_kb'] as num?)?.toInt() ?? 2048;

  bool get _facilityAccess => _metadata['facility_access'] == true;

  bool get isSuperAdmin => _user['role'] == 'super_admin';

  /// Staf dari unit yang menerima tiket (dan Super Admin). `my_units` null
  /// berarti semua unit.
  bool get handlesTickets =>
      isSuperAdmin ||
      (isStaff &&
          switch (_metadata['my_units']) {
            final List<dynamic> mine => serviceUnits.any(
              (unit) => !unit.isFacility && mine.contains(unit.id),
            ),
            _ => true,
          });

  /// Nama daftar tugas (tab, judul halaman, Beranda) menurut unit staf.
  /// Super Admin dan staf yang memegang keduanya memakai nama umum.
  String get taskLabel => switch ((isItStaff, isFacilityStaff)) {
    (true, false) => 'Tugas ICT',
    (false, true) => 'Tugas Building',
    _ => 'Tugas',
  };

  /// Tugas yang sudah saya ambil, sendiri atau bersama rekan.
  bool isMyTask(HelpdeskTicket ticket) => ticket.assigneeIds.contains(userId);

  /// Antrean: belum ada petugasnya. Yang bukan keduanya ditangani rekan.
  bool isQueued(HelpdeskTicket ticket) =>
      ticket.status == TicketStatus.open && ticket.assignee == unassigned;

  /// Unit tujuan tugas. Di daftar tugas, [HelpdeskTicket.department] berisi
  /// departemen asal pengirim.
  String taskUnitName(HelpdeskTicket ticket) => ticket.isFacility
      ? _facilityName
      : serviceUnits
                .where((unit) => unit.id == ticket.unitId)
                .firstOrNull
                ?.name ??
            'Unit lain';

  bool isMyRequest(HelpdeskTicket ticket) =>
      ticket.requesterId == userId ||
      requests.any((request) => request.key == ticket.key);

  /// Pilihan jenis pekerjaan, lingkup, lantai, dan inventaris dari daftar
  /// work order terakhir yang dimuat.
  FacilityJobOptions facilityOptions = const FacilityJobOptions();

  /// Hanya petugas yang mengambil work order (atau Super Admin) yang boleh
  /// mengirim progres, menyelesaikan, dan membuka kembali.
  bool handlesFacilityJob(HelpdeskTicket job) =>
      isSuperAdmin || job.assigneeIds.contains(userId);

  String get _facilityName => facilityName(_metadata);

  List<HelpdeskTicket> requests = const [];
  List<HelpdeskTicket> assignedTickets = const [];
  LoadState state = LoadState.loading;
  String? loadError;

  /// Server tidak menyimpan notifikasi untuk aplikasi; daftar ini dibentuk
  /// dari event real-time selama aplikasi terbuka.
  final notifications = ValueNotifier<List<HelpdeskNotification>>(const []);

  Map<TicketStatus, int> _countsFor(List<HelpdeskTicket> tickets) {
    final counts = {for (final status in TicketStatus.values) status: 0};
    for (final ticket in tickets) {
      counts.update(ticket.status, (count) => count + 1);
    }
    return counts;
  }

  Map<TicketStatus, int> get requestCounts => _countsFor(requests);

  Map<TicketStatus, int> get assignedCounts => _countsFor(assignedTickets);

  /// Memuat ulang metadata, "Tiket saya", "Tugas saya" dan peminjaman. Data
  /// lama tetap tampil bila gagal; yang dikembalikan adalah pesan kesalahannya.
  Future<String?> refresh() => _reload(withMetadata: true);

  int _reloadRequest = 0;

  /// Aksi tiket tidak mengubah metadata, jadi [withMetadata] false sesudahnya.
  /// Daftar server hanya ringkasan: rincian yang dimuat setelah [keepSince]
  /// (default: sejak pemuatan ini dimulai) dipertahankan agar riwayat di
  /// halaman detail tidak hilang.
  Future<String?> _reload({required bool withMetadata, int? keepSince}) async {
    // Hanya hasil permintaan terakhir yang dipakai.
    final request = ++_reloadRequest;
    final since = keepSince ?? _detailCount;
    try {
      if (withMetadata) {
        final metadata = await api.metadata();
        if (_disposed) return null;
        _metadata = metadata;
      }
      final (mine, assigned, loanRows) = await (
        _allPages((page) => api.myRequests(page: page)),
        _loadAssigned(),
        _allPages((page) => api.loans(page: page)),
      ).wait;
      if (_disposed || request != _reloadRequest) return null;
      ({int order, HelpdeskTicket mine, HelpdeskTicket assigned})? kept(
        String key,
      ) => switch (_details[key]) {
        final detail? when detail.order > since => detail,
        _ => null,
      };
      serviceUnits = unitsFromMetadata(_metadata);
      requests = [
        for (final row in mine)
          if (myRequestFromJson(row, api, facilityName: _facilityName)
              case final ticket?)
            kept(ticket.key)?.mine ?? ticket,
      ];
      assignedTickets = [
        for (final ticket in assigned) kept(ticket.key)?.assigned ?? ticket,
      ];
      loans = [for (final row in loanRows) loanFromJson(row, api)];
      state = LoadState.ready;
      loadError = null;
      _syncRealtime();
      return null;
    } on ParallelWaitError<
      (List<Json>?, List<HelpdeskTicket>?, List<Json>?),
      dynamic
    > catch (e) {
      return _failed(e.errors.$1 ?? e.errors.$2 ?? e.errors.$3);
    } on ApiException catch (e) {
      return _failed(e);
    } finally {
      notifyListeners();
    }
  }

  String _failed(Object? error) {
    final message = error is ApiException
        ? error.message
        : 'Data gagal dimuat. Coba lagi.';
    loadError = message;
    if (state == LoadState.loading) state = LoadState.failed;
    return message;
  }

  Future<List<HelpdeskTicket>> _loadAssigned() async {
    if (!isStaff) return const [];
    // Semua yang masih berjalan di unit saya: antrean dan yang ditangani
    // siapa pun, ditambah riwayat tiket saya sendiri (`mine=1`). Tiket rekan
    // yang sudah selesai hanya di "Riwayat tiket", karena terus bertambah.
    final [working, queue, running] = await Future.wait([
      _allPages((page) => api.tickets(page: page, mine: true)),
      _allPages((page) => api.tickets(page: page, status: 'open')),
      _allPages((page) => api.tickets(page: page, status: 'in_progress')),
    ]);
    final ids = <Object?>{};
    final tickets = [
      for (final json in working)
        if (ids.add(json['id'])) json,
      // Daftar server ikut memuat permintaan saya sendiri; itu sudah ada
      // di "Tiket saya".
      for (final json in [...queue, ...running])
        if (ticketRequesterId(json) != userId && ids.add(json['id'])) json,
    ];
    // Seperti tiket. Work order selesai ada di halaman "Semua work order".
    final (openJobs, runningJobs) = isFacilityStaff || _facilityAccess
        ? await (_facilityJobs('open'), _facilityJobs('in_progress')).wait
        : (const <Json>[], const <Json>[]);
    return [
      for (final json in tickets) ticketFromJson(json, api, assignedView: true),
      for (final json in [...openJobs, ...runningJobs])
        if (facilityJobFromJson(
              json,
              api,
              assignedView: true,
              unitName: _facilityName,
            )
            case final job
            // Laporan saya sendiri dikerjakan rekan, seperti tiket.
            when job.requesterId != userId || job.assigneeIds.contains(userId))
          job,
    ];
  }

  Future<List<Json>> _facilityJobs(String status) => _allPages((page) async {
    final json = await api.facilityJobs(page: page, status: status);
    if (page == 1) {
      facilityOptions = facilityJobOptionsFromJson(json['options']);
    }
    return json;
  });

  Future<List<Json>> _allPages(Future<Json> Function(int page) load) async {
    final rows = <Json>[];
    for (var page = 1; page <= _maxPages; page++) {
      final result = pageFromJson(await load(page));
      rows.addAll(result.rows);
      if (!result.hasMore) break;
    }
    return rows;
  }

  /// Detail yang dibuka dari luar kedua daftar, misalnya work order selesai
  /// dari halaman "Semua work order".
  final _opened = <String, HelpdeskTicket>{};

  /// Rincian terakhir tiap tiket untuk kedua sudut pandang, beserta urutan
  /// pemuatannya.
  final _details =
      <String, ({int order, HelpdeskTicket mine, HelpdeskTicket assigned})>{};
  int _detailCount = 0;

  HelpdeskTicket? findTicket(String key) {
    for (final ticket in [...requests, ...assignedTickets]) {
      if (ticket.key == key) return ticket;
    }
    return _opened[key];
  }

  /// Memuat detail lengkap dan riwayat satu tiket, lalu memperbaruinya di
  /// kedua daftar. Mengembalikan pesan kesalahan bila gagal.
  Future<String?> loadTicket(HelpdeskTicket ticket) async {
    try {
      final (detail, activities) = ticket.isFacility
          ? await (
              api.facilityJob(ticket.id),
              api.facilityJobActivities(ticket.id),
            ).wait
          : await (api.ticket(ticket.id), api.ticketActivities(ticket.id)).wait;
      final json = (detail['data'] ?? detail) as Json;
      final events = eventsFromJson(activities['data'], api);

      HelpdeskTicket parse({required bool assignedView}) {
        final parsed = ticket.isFacility
            ? facilityJobFromJson(
                json,
                api,
                assignedView: assignedView,
                unitName: _facilityName,
              )
            : ticketFromJson(json, api, assignedView: assignedView);
        return HelpdeskTicket(
          id: parsed.id,
          source: parsed.source,
          serverNumber: parsed.serverNumber,
          title: parsed.title,
          description: parsed.description,
          status: parsed.status,
          department: parsed.department,
          assignee: parsed.assignee,
          assigneeIds: parsed.assigneeIds,
          assignedStaff: parsed.assignedStaff,
          unitId: parsed.unitId,
          requesterId: parsed.requesterId,
          requestedBy: parsed.requestedBy,
          createdAt: parsed.createdAt,
          attachments: parsed.attachments,
          category: parsed.category,
          location: parsed.location,
          urgency: parsed.urgency,
          details: parsed.details,
          events: events,
          isLoan: parsed.isLoan,
          facility: parsed.facility,
        );
      }

      if (_disposed) return null;
      final mine = parse(assignedView: false);
      final assigned = parse(assignedView: true);
      _details[ticket.key] = (
        order: ++_detailCount,
        mine: mine,
        assigned: assigned,
      );
      requests = [for (final t in requests) t.key == ticket.key ? mine : t];
      assignedTickets = [
        for (final t in assignedTickets) t.key == ticket.key ? assigned : t,
      ];
      // Juga bila masih di "Tugas saya": tiket bisa keluar dari daftar itu
      // (selesai, dilepas) saat halaman detailnya masih terbuka.
      if (!requests.any((t) => t.key == ticket.key)) {
        _opened[ticket.key] = assigned;
      }
      notifyListeners();
      return null;
    } on ParallelWaitError<(Json?, Json?), dynamic> catch (e) {
      final error = e.errors.$1 ?? e.errors.$2;
      return error is ApiException ? error.message : 'Detail gagal dimuat.';
    }
  }

  /// Menjalankan satu aksi tiket, lalu memuat ulang detailnya. Daftar
  /// menyusul di belakang agar layar tidak menunggunya.
  Future<String?> _act(HelpdeskTicket ticket, Future<void> action) async {
    _markOwn(ticket.key);
    try {
      await action;
    } on ApiException catch (e) {
      return e.message;
    }
    return _reloadAfterAction(ticket);
  }

  Future<String?> _reloadAfterAction(HelpdeskTicket ticket) async {
    final since = _detailCount;
    final error = await loadTicket(ticket);
    if (!_disposed) {
      unawaited(_reload(withMetadata: false, keepSince: since));
    }
    return error;
  }

  Future<String?> takeTicket(HelpdeskTicket ticket) =>
      _act(ticket, api.assignTicket(ticket.id, userId));

  Future<String?> releaseTicket(HelpdeskTicket ticket) =>
      _act(ticket, api.releaseTicket(ticket.id));

  Future<String?> completeTicket(HelpdeskTicket ticket, String note) =>
      _act(ticket, api.setTicketStatus(ticket.id, 'complete', note: note));

  Future<String?> reopenTicket(HelpdeskTicket ticket, String note) =>
      _act(ticket, api.setTicketStatus(ticket.id, 'in_progress', note: note));

  /// Petugas yang sedang menangani, atau Super Admin, boleh mengalihkan
  /// tiket dan mengubah prioritasnya.
  bool managesTicket(HelpdeskTicket ticket) =>
      !ticket.isFacility &&
      !ticket.isLoan &&
      ticket.status == TicketStatus.active &&
      (isSuperAdmin || ticket.assigneeIds.contains(userId));

  /// Server membatasi jumlah petugas per tiket (`max_assignees`). Tanpa
  /// batas dari server, server sendiri yang menolak bila penuh.
  bool hasRoom(HelpdeskTicket ticket) =>
      switch ((_metadata['max_assignees'] as num?)?.toInt()) {
        final max? => ticket.assigneeIds.length < max,
        null => true,
      };

  /// Rekan yang bisa ditambahkan atau menerima pengalihan: staf unit tiket yang belum ikut
  /// menangani. Staf tanpa unit yang diketahui tetap ditawarkan. Pengirim
  /// tidak ditawarkan: ia tidak boleh menangani tiketnya sendiri.
  List<StaffMember> colleaguesFor(HelpdeskTicket ticket) => [
    for (final member in staffFromMetadata(_metadata))
      if (member.id != userId &&
          member.id != ticket.requesterId &&
          !ticket.assigneeIds.contains(member.id) &&
          (member.unitIds.isEmpty ||
              ticket.unitId == null ||
              member.unitIds.contains(ticket.unitId)))
        member,
  ];

  /// Petugas lain di tiket yang bisa dikeluarkan tanpa pengganti. Hanya
  /// untuk Super Admin; tempat sendiri dilepas lewat [releaseTicket].
  List<StaffMember> removableStaff(HelpdeskTicket ticket) =>
      isSuperAdmin && managesTicket(ticket)
      ? [
          for (final person in ticket.assignedStaff)
            if (person.id != userId) person,
        ]
      : const [];

  Future<String?> removeStaff(HelpdeskTicket ticket, StaffMember person) =>
      _act(ticket, api.releaseTicket(ticket.id, userId: person.id));

  /// Rekan menjadi petugas tiket. Pada tiket Terbuka, ia petugas pertama dan
  /// status menjadi Diproses.
  Future<String?> addColleague(HelpdeskTicket ticket, StaffMember colleague) =>
      _act(ticket, api.assignTicket(ticket.id, colleague.id));

  /// Menyerahkan tempat [from] (null = tempat saya) kepada [to]. Hanya
  /// Super Admin yang boleh memindahkan tempat orang lain.
  Future<String?> transferTicket(
    HelpdeskTicket ticket, {
    required StaffMember to,
    StaffMember? from,
    String? note,
  }) => _act(
    ticket,
    api.transferTicket(
      ticket.id,
      toUserId: to.id,
      fromUserId: from == null || from.id == userId ? null : from.id,
      note: note,
    ),
  );

  Future<String?> setTicketPriority(HelpdeskTicket ticket, Urgency urgency) =>
      _act(ticket, api.setTicketPriority(ticket.id, urgencyToApi(urgency)));

  /// Mengunggah [attachments] lalu menjalankan [send] dengan id berkasnya.
  ///
  /// Server menyimpan unggahan yang belum terpasang ke apa pun. Bila
  /// unggahan berikutnya atau [send] gagal, berkas yang sudah terunggah
  /// dihapus lagi; percobaan ulang akan mengunggah ulang.
  /// Melempar [ApiException] bila gagal.
  Future<T> _withUploads<T>(
    List<TicketAttachment> attachments,
    Future<T> Function(List<int> ids) send, {
    bool inline = false,
  }) async {
    final files = [
      for (final attachment in attachments)
        (name: attachment.name, bytes: await attachment.bytes()),
    ];
    // Ukuran dicek semua dulu agar tidak ada yang terunggah sia-sia.
    for (final file in files) {
      if (file.bytes.length > maxUploadKb * 1024) {
        throw ApiException(
          null,
          'Foto ${file.name} melebihi batas '
          '${(maxUploadKb / 1024).toStringAsFixed(0)} MB.',
        );
      }
    }
    final ids = <int>[];
    try {
      for (final file in files) {
        final uploaded = await api.uploadFile(
          file.bytes,
          file.name,
          inline: inline,
        );
        ids.add((uploaded['id'] as num).toInt());
      }
      return await send(ids);
    } catch (_) {
      await _discardUploads(ids);
      rethrow;
    }
  }

  /// Penghapusan tidak boleh menutupi kesalahan aslinya; berkas yang sudah
  /// terpasang memang ditolak server.
  Future<void> _discardUploads(List<int> ids) => Future.wait([
    for (final id in ids) api.deleteUpload(id).catchError((Object _) {}),
  ]);

  /// Mengunggah foto lalu membuat tiket atau laporan work order.
  /// Melempar [ApiException] bila gagal.
  Future<HelpdeskTicket> createRequest(
    ServiceUnit unit,
    HelpService service,
    TicketRequest request,
  ) async {
    final created = await _withUploads(
      request.attachments,
      inline: service.isFacility,
      (photoIds) => _submitRequest(unit, service, request, photoIds),
    );
    _markOwn(created.key);
    await _reload(withMetadata: false);
    return findTicket(created.key) ?? created;
  }

  Future<HelpdeskTicket> _submitRequest(
    ServiceUnit unit,
    HelpService service,
    TicketRequest request,
    List<int> photoIds,
  ) async {
    if (service.isFacility) {
      final json = await api.reportFacilityProblem(
        description: request.description,
        photoIds: photoIds,
        location: request.location.isEmpty ? null : request.location,
        floor: request.floor.isEmpty ? null : request.floor,
        asStaff: isFacilityStaff,
      );
      return facilityJobFromJson(
        json,
        api,
        assignedView: false,
        unitName: unit.name,
      );
    }
    final json = await api.createTicket(
      unitId: unit.id,
      categoryId: service.id,
      title: request.title,
      descriptionHtml: textToHtml(request.description),
      fields: request.fields,
      attachmentIds: photoIds,
    );
    return ticketFromJson(json, api, assignedView: false);
  }

  /// Pesan terbaru, atau yang lebih lama dari id [before].
  /// Melempar [ApiException].
  Future<({List<ChatMessage> messages, bool hasMore})> messages(
    HelpdeskTicket ticket, {
    int? before,
  }) async => messagePageFromJson(
    await api.messages(ticket.id, before: before),
    myId: userId,
  );

  Future<ChatMessage> sendMessage(HelpdeskTicket ticket, String body) async {
    _markOwn(ticket.key);
    final json = await api.sendMessage(ticket.id, body: body);
    final message = messageFromJson(
      (json['data'] ?? json) as Json,
      myId: userId,
    );
    return ChatMessage(
      id: message.id,
      sender: message.sender,
      message: message.message,
      at: message.at,
      attachments: message.attachments,
      isMine: true,
      isNew: true,
    );
  }

  /// Hanya email yang bisa diubah dari aplikasi; server meminta kata sandi
  /// saat ini. Melempar [ApiException] bila gagal.
  Future<void> updateEmail(String email, String currentPassword) async {
    final json = await api.updateProfile(
      currentPassword: currentPassword,
      email: email,
    );
    _user = switch (json['user'] ?? json['data'] ?? json) {
      final Json user when user.containsKey('id') => user,
      _ => {..._user, 'email': email},
    };
    notifyListeners();
  }

  /// Staf IT menerima semua peminjaman dari server; pengguna lain hanya
  /// miliknya sendiri.
  List<Loan> loans = const [];

  List<Loan> get myLoans =>
      loans.where((loan) => loan.borrowerId == userId).toList();

  Loan? findLoan(int id) {
    for (final loan in loans) {
      if (loan.id == id) return loan;
    }
    return null;
  }

  /// Memuat ulang daftar peminjaman saja. Mengembalikan pesan kesalahan.
  Future<String?> refreshLoans() async {
    try {
      final rows = await _allPages((page) => api.loans(page: page));
      loans = [for (final row in rows) loanFromJson(row, api)];
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Barang inventaris IT. Selain staf IT, server hanya mengirim yang
  /// tersedia. Melempar [ApiException] bila gagal.
  Future<List<LoanAsset>> loadAssets({String? status, String? query}) async {
    final rows = await _allPages(
      (page) => api.assets(page: page, status: status, query: query),
    );
    return [for (final row in rows) assetFromJson(row)];
  }

  /// Mengajukan peminjaman. Melempar [ApiException] bila gagal, misalnya 409
  /// saat barang baru saja dipinjam orang lain.
  Future<Loan> requestLoan(List<LoanAsset> assets, String purpose) async {
    final json = await api.requestLoan([
      for (final asset in assets) asset.id,
    ], purpose);
    final created = loanFromJson((json['data'] ?? json) as Json, api);
    await refreshLoans();
    return findLoan(created.id) ?? created;
  }

  Future<String?> _loanAct(Loan loan, Future<void> Function() action) async {
    _markOwn('ticket-${loan.ticketId}');
    try {
      await action();
    } on ApiException catch (e) {
      return e.message;
    }
    return refreshLoans();
  }

  Future<String?> approveLoan(Loan loan) =>
      _loanAct(loan, () => api.approveLoan(loan.id));

  Future<String?> rejectLoan(Loan loan, String note) =>
      _loanAct(loan, () => api.rejectLoan(loan.id, note: note));

  Future<String?> cancelLoan(Loan loan, String note) =>
      _loanAct(loan, () => api.cancelLoan(loan.id, note: note));

  /// Serah terima: foto peminjam diunggah dulu, lalu status jadi Dipinjam.
  Future<String?> checkoutLoan(
    Loan loan,
    TicketAttachment photo,
    String? note,
  ) => _loanAct(
    loan,
    () => _withUploads(
      [photo],
      inline: true,
      (ids) => api.checkoutLoan(loan.id, photoId: ids.single, note: note),
    ),
  );

  Future<String?> returnLoan(
    Loan loan,
    Map<int, LoanCondition> conditions,
    String? note,
  ) => _loanAct(
    loan,
    () => api.returnLoan(loan.id, {
      for (final MapEntry(:key, :value) in conditions.entries) key: value.name,
    }, note: note),
  );

  /// Menambah barang inventaris IT. Melempar [ApiException] bila gagal,
  /// termasuk kesalahan validasi 422 per field.
  Future<void> createAsset({
    required String code,
    required String name,
    String? serial,
    String? location,
  }) => api.createAsset(
    code: code,
    name: name,
    serial: serial,
    location: location,
  );

  /// Satu halaman inventaris Building & Facility. Melempar [ApiException].
  Future<FacilityAssetPage> loadFacilityAssets({
    int page = 1,
    String? query,
    FacilityFilter filter = const FacilityFilter(),
  }) async => facilityAssetPageFromJson(
    await api.facilityAssets(
      page: page,
      query: query,
      filters: facilityFilterToQuery(filter),
    ),
  );

  /// Menyimpan barang baru ([FacilityAsset.id] null) atau perubahan.
  /// Melempar [ApiException] bila gagal.
  Future<FacilityAsset> saveFacilityAsset(FacilityAsset asset) async {
    final body = facilityAssetToJson(asset);
    final json = asset.id == null
        ? await api.createFacilityAsset(body)
        : await api.updateFacilityAsset(asset.id!, body);
    return facilityAssetFromJson((json['data'] ?? json) as Json);
  }

  Future<String?> deleteFacilityAsset(FacilityAsset asset) async {
    try {
      await api.deleteFacilityAsset(asset.id!);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// CSV dengan filter yang sama seperti daftar. Melempar [ApiException].
  // ------------------------------------------- Work order Building & Facility

  /// Mengambil work order sekaligus mengisi klasifikasi dan catatan pertama.
  Future<String?> takeFacilityJob(
    HelpdeskTicket job,
    FacilityClassification classification,
    String note,
  ) => _act(
    job,
    api.takeFacilityJob(job.id, facilityTakeToJson(classification, note)),
  );

  /// Progres dengan foto opsional. [status] `done` menyelesaikan,
  /// `in_progress` membuka kembali.
  Future<String?> postFacilityUpdate(
    HelpdeskTicket job, {
    required String note,
    String? status,
    List<TicketAttachment> photos = const [],
  }) => _act(
    job,
    _withUploads(
      photos,
      inline: true,
      (photoIds) => api.postFacilityUpdate(
        job.id,
        note: note,
        status: status,
        photoIds: photoIds,
      ),
    ),
  );

  /// Edit penuh oleh staf Building & Facility. Melempar [ApiException]
  /// agar kesalahan validasi bisa ditampilkan per isian.
  Future<void> updateFacilityJob(
    HelpdeskTicket job,
    FacilityJobInfo info,
  ) async {
    _markOwn(job.key);
    await api.updateFacilityJob(job.id, facilityJobToJson(info));
    await _reloadAfterAction(job);
  }

  /// Staf menghapus; pelapor menarik laporannya selama masih terbuka.
  Future<String?> deleteFacilityJob(HelpdeskTicket job) async {
    _markOwn(job.key);
    try {
      await api.deleteFacilityJob(job.id);
    } on ApiException catch (e) {
      return e.message;
    }
    _opened.remove(job.key);
    return _reload(withMetadata: false);
  }

  /// Formulir 002 dalam PDF. Melempar [ApiException].
  Future<ApiFile> facilityJobPdf(HelpdeskTicket job) =>
      api.facilityJobPdf(job.id);

  /// Formulir 007/008 milik work order. Melempar [ApiException].
  Future<List<FacilityForm>> facilityForms(HelpdeskTicket job) async {
    final json = await api.facilityJobForms(job.id);
    return [
      for (final row in pageFromJson(json).rows) facilityFormFromJson(row),
    ];
  }

  /// Formulir baru yang sudah diisi server dari work order.
  /// Melempar [ApiException].
  Future<FacilityForm> newFacilityForm(
    HelpdeskTicket job,
    FacilityFormType type,
  ) async {
    final json = await api.facilityFormDefaults(
      job.id,
      facilityFormTypeToApi(type),
    );
    return FacilityForm(
      type: type,
      data: facilityFormDataFromJson(json['data'] ?? json),
    );
  }

  /// Membuat atau memperbarui formulir. Melempar [ApiException], termasuk
  /// kesalahan validasi per field (`data.unit`, `data.items.0.name`, ...).
  Future<FacilityForm> saveFacilityForm(
    HelpdeskTicket job,
    FacilityForm form,
  ) async {
    final data = facilityFormDataToJson(form.type, form.data);
    final json = form.id == null
        ? await api.createFacilityForm(
            job.id,
            facilityFormTypeToApi(form.type),
            data,
          )
        : await api.updateFacilityForm(form.id!, data);
    return facilityFormFromResponse(json);
  }

  Future<String?> deleteFacilityForm(FacilityForm form) async {
    try {
      await api.deleteFacilityForm(form.id!);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Formulir dalam PDF. Melempar [ApiException].
  Future<ApiFile> facilityFormPdf(FacilityForm form) =>
      api.facilityFormPdf(form.id!);

  /// Satu halaman semua work order untuk staf. Melempar [ApiException].
  Future<
    ({
      List<HelpdeskTicket> rows,
      bool hasMore,
      int total,
      Map<String, int> counts,
      FacilityJobOptions options,
    })
  >
  loadFacilityJobs({
    int page = 1,
    String? query,
    FacilityJobFilter filter = const FacilityJobFilter(),
  }) async {
    final result = facilityJobPageFromJson(
      await api.facilityJobs(
        page: page,
        query: query,
        filters: facilityJobFilterToQuery(filter),
      ),
      api,
      unitName: _facilityName,
    );
    facilityOptions = result.options;
    return result;
  }

  /// Satu halaman tiket unit saya dengan status apa pun.
  /// Melempar [ApiException].
  Future<TicketPage> loadTickets({
    int page = 1,
    String? query,
    TicketStatus? status,
  }) async {
    final json = await api.tickets(
      page: page,
      query: query,
      status: status == null ? null : ticketStatusToApi(status),
      sort: 'newest',
    );
    return ticketPageFromJson(json, api, myId: userId);
  }

  /// CSV dengan filter yang sama seperti daftar. Melempar [ApiException].
  Future<ApiFile> exportFacilityJobs(String? query, FacilityJobFilter filter) =>
      api.exportFacilityJobs({'q': query, ...facilityJobFilterToQuery(filter)});

  Future<ApiFile> exportFacilityAssets(String? query, FacilityFilter filter) =>
      api.exportFacilityAssets({'q': query, ...facilityFilterToQuery(filter)});

  /// Hanya staf IT, dan hanya saat barang tidak sedang dipesan atau dipinjam.
  Future<String?> setAssetStatus(LoanAsset asset, AssetStatus status) async {
    try {
      await api.setAssetStatus(asset.id, status.name);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Tiket `kind = loan` untuk membuka percakapan peminjaman. Hanya dipanggil
  /// untuk peminjaman yang punya tiket.
  Future<HelpdeskTicket> loanTicket(Loan loan) async {
    final ticketId = loan.ticketId!;
    final known = findTicket('ticket-$ticketId');
    if (known != null) return known;
    final json = await api.ticket(ticketId);
    return ticketFromJson(
      (json['data'] ?? json) as Json,
      api,
      assignedView: loan.borrowerId != userId,
    );
  }

  void markNotificationsRead(int? id) {
    notifications.value = [
      for (final item in notifications.value)
        if (id == null || item.id == id)
          (
            id: item.id,
            kind: item.kind,
            title: item.title,
            ticketKey: item.ticketKey,
            description: item.description,
            status: item.status,
            at: item.at,
            read: true,
          )
        else
          item,
    ];
  }

  // ---------------------------------------------------------- Super Admin

  /// Id unit ICT dan Building & Facility: tidak bisa diganti namanya.
  Set<int> get protectedDepartmentIds => {
    ?_int(_metadata['it_unit_id']),
    ?_int(_metadata['facility_unit_id']),
  };

  static int? _int(Object? value) => value is num ? value.toInt() : null;

  /// Melempar [ApiException].
  Future<UserPage> loadUsers(UserFilter filter, {int page = 1}) async =>
      userPageFromJson(
        await api.users(page: page, filters: userFilterToQuery(filter)),
      );

  /// Membuat atau mengubah pengguna. Melempar [ApiException], termasuk 422
  /// per field. Mengubah tanpa perubahan apa pun tidak memanggil server.
  Future<void> saveUser(AdminUser? user, UserDraft draft) async {
    if (user == null) {
      await api.createUser(userDraftToJson(draft));
    } else {
      final changes = userChangesToJson(user, draft);
      if (changes.isEmpty) return;
      await api.updateUser(user.id, changes);
    }
    // Daftar staf di metadata (pengalihan tiket) bisa ikut berubah.
    await refresh();
  }

  /// Melempar [ApiException]; 409 bila pengguna punya riwayat.
  Future<void> deleteUser(AdminUser user) async {
    await api.deleteUser(user.id);
    await refresh();
  }

  /// Melempar [ApiException].
  Future<DepartmentPage> loadDepartments({String? query, int page = 1}) async =>
      departmentPageFromJson(await api.departments(page: page, query: query));

  /// Semua departemen untuk pilihan di form pengguna (server membatasi
  /// 8 per halaman). Melempar [ApiException].
  Future<List<Department>> allDepartments() async {
    final rows = <Department>[];
    for (var page = 1; ; page++) {
      final result = await loadDepartments(page: page);
      rows.addAll(result.rows);
      if (!result.hasMore || page >= 50) return rows;
    }
  }

  /// Membuat ([department] null) atau mengganti nama departemen.
  /// Melempar [ApiException].
  Future<void> saveDepartment(Department? department, String name) async {
    if (department == null) {
      await api.createDepartment(name);
    } else {
      await api.renameDepartment(department.id, name);
    }
    await refresh();
  }

  /// Melempar [ApiException]; ditolak bila masih ada pengguna atau riwayat.
  Future<void> deleteDepartment(Department department) async {
    await api.deleteDepartment(department.id);
    await refresh();
  }

  // ------------------------------------------------------------ Dashboard

  /// Statistik Beranda untuk staf dan Super Admin. Null sebelum dimuat.
  DashboardStats? dashboard;
  String? dashboardError;
  bool dashboardLoading = false;
  int _dashboardRequest = 0;

  /// Memuat statistik untuk [period] (default: periode terakhir).
  Future<void> loadDashboard() async {
    if (!isStaff || _disposed) return;
    // Hanya balasan permintaan terakhir yang dipakai bila periode cepat
    // diganti.
    final request = ++_dashboardRequest;
    dashboardLoading = true;
    notifyListeners();
    try {
      // Statistik hanya untuk hari ini (keputusan pemilik produk).
      final today = dashboardDayToApi(DateTime.now());
      final json = await api.dashboard(from: today, to: today);
      if (request != _dashboardRequest || _disposed) return;
      dashboard = dashboardFromJson(json);
      dashboardError = null;
    } on ApiException catch (e) {
      if (request != _dashboardRequest || _disposed) return;
      dashboardError = e.message;
    }
    dashboardLoading = false;
    notifyListeners();
  }

  /// Membuka tiket dari notifikasi walau tidak ada di kedua daftar,
  /// misalnya tiket peminjaman. Melempar [ApiException].
  Future<HelpdeskTicket?> fetchTicket(String key) async {
    if (findTicket(key) case final known?) return known;
    return _opened[key] = await _loadTicketByKey(key);
  }

  Future<HelpdeskTicket> _loadTicketByKey(String key) async {
    final [source, rawId] = key.split('-');
    final id = int.parse(rawId);
    final isFacility = source == TicketSource.facility.name;
    final json = await (isFacility ? api.facilityJob(id) : api.ticket(id));
    final data = (json['data'] ?? json) as Json;
    return isFacility
        ? facilityJobFromJson(
            data,
            api,
            assignedView: true,
            unitName: _facilityName,
          )
        : ticketFromJson(data, api, assignedView: true);
  }

  // ------------------------------------------------------------ Real-time

  RealtimeClient? _realtime;
  StreamSubscription<RealtimeMessage>? _realtimeListener;
  final _changes = StreamController<RealtimeChange>.broadcast();
  final _pendingChanges = <RealtimeChange>[];
  Timer? _realtimeDebounce;
  int _nextNotificationId = 1;
  bool _disposed = false;

  /// Perubahan dari server, dikirim setelah daftar dimuat ulang. Halaman
  /// detail dan chat memakainya untuk memuat ulang isinya.
  Stream<RealtimeChange> get changes => _changes.stream;

  /// Aksi sendiri juga memicu event; tidak perlu jadi notifikasi.
  final _ownActions = <String, DateTime>{};

  void _markOwn(String key) => _ownActions[key] = DateTime.now();

  bool _isOwn(String key) {
    final at = _ownActions[key];
    return at != null &&
        DateTime.now().difference(at) < const Duration(seconds: 15);
  }

  bool get _realtimeEnabled =>
      realtimeConnector != null || ApiConfig.realtimeEnabled;

  /// Menyambung (sekali) dan menyesuaikan channel dengan metadata terbaru.
  void _syncRealtime() {
    if (!_realtimeEnabled || _disposed) return;
    final client = _realtime ??= _startRealtime();
    client.setChannels(
      realtimeChannels(
        userId: userId,
        role: _user['role'],
        metadata: _metadata,
        isItStaff: isItStaff,
      ),
    );
  }

  RealtimeClient _startRealtime() {
    final client = RealtimeClient(
      uri: RealtimeClient.buildUri(
        host: ApiConfig.reverbHost,
        port: ApiConfig.reverbPort,
        appKey: ApiConfig.reverbAppKey,
        tls: ApiConfig.reverbUseTls,
      ),
      authorize: (socketId, channel) async =>
          channelAuthFromJson(await api.authorizeChannel(socketId, channel)),
      connect: realtimeConnector,
      // Event yang terlewat selama terputus tidak dikirim ulang server.
      onReconnected: () => refresh(),
    );
    _realtimeListener = client.messages.listen(_onRealtime);
    client.start();
    return client;
  }

  /// Push FCM yang datang saat aplikasi terbuka. Selama Reverb tersambung,
  /// kabar yang sama sudah datang dari sana.
  void receivePush({
    required NotificationKind kind,
    required String ticketKey,
    String? type,
  }) {
    if (_disposed || (_realtime?.isConnected ?? false)) return;
    final [source, id] = ticketKey.split('-');
    _queueChange((
      type: switch (kind) {
        NotificationKind.message => 'message.created',
        NotificationKind.loan => 'loan.changed',
        NotificationKind.ticket => type ?? 'ticket.status',
      },
      ticketId: source == 'ticket' ? int.parse(id) : null,
      jobId: source == 'facility' ? int.parse(id) : null,
    ));
  }

  void _onRealtime(RealtimeMessage message) {
    // Laravel bisa mengirim nama event dengan titik di depan.
    if (!message.event.endsWith('helpdesk.changed')) return;
    _queueChange(realtimeChangeFromJson(message.data));
  }

  void _queueChange(RealtimeChange change) {
    _pendingChanges.add(change);
    // Satu aksi bisa memicu beberapa event; muat ulang sekali saja.
    _realtimeDebounce?.cancel();
    _realtimeDebounce = Timer(
      const Duration(milliseconds: 400),
      _applyRealtime,
    );
  }

  Future<void> _applyRealtime() async {
    final batch = [..._pendingChanges];
    _pendingChanges.clear();
    final before = _listSnapshot();
    await refresh();
    if (_disposed) return;
    // Beberapa event untuk tiket yang sama menjadi satu notifikasi.
    final perTicket = <String, RealtimeChange>{};
    for (final change in batch) {
      final key = changeKey(change);
      if (key != null) {
        final kept = perTicket[key];
        if (kept == null || _weight(change) >= _weight(kept)) {
          perTicket[key] = change;
        }
      }
    }
    for (final change in perTicket.values) {
      _notify(change, before);
    }
    batch.forEach(_changes.add);
    // Statistik ikut berubah; dimuat sekali per kumpulan event.
    if (dashboard != null) loadDashboard();
  }

  /// Kunci tiket dari event: work order atau tiket (termasuk peminjaman).
  static String? changeKey(RealtimeChange change) => switch (change) {
    (jobId: final int id, ticketId: _, type: _) => 'facility-$id',
    (ticketId: final int id, jobId: _, type: _) => 'ticket-$id',
    _ => null,
  };

  /// Memunculkan notifikasi di HP; dipasang oleh sesi aplikasi.
  void Function(HelpdeskNotification item, {required bool silent})?
  onNotification;

  /// Server sudah mengenal HP ini, jadi saat aplikasi di latar belakang FCM
  /// yang memunculkan notifikasi. Tanpa ini kabar yang sama muncul dua kali
  /// selama Reverb masih tersambung.
  bool pushActive = false;

  static bool get _inBackground =>
      switch (WidgetsBinding.instance.lifecycleState) {
        AppLifecycleState.hidden ||
        AppLifecycleState.paused ||
        AppLifecycleState.detached => true,
        _ => false,
      };

  DateTime? _lastSound;

  /// Chat yang terbuka: masing-masing mengembalikan kunci tiketnya selama
  /// halamannya paling atas.
  final openChats = <String? Function()>[];

  bool _isReading(String key) {
    final state = WidgetsBinding.instance.lifecycleState;
    return (state == null || state == AppLifecycleState.resumed) &&
        openChats.any((visibleKey) => visibleKey() == key);
  }

  /// Kabar yang paling jelas bagi pengguna menang saat event digabung.
  static int _weight(RealtimeChange change) => switch (change.type) {
    'loan.changed' => 3,
    'message.created' => 1,
    final type when type.endsWith('.created') => 2,
    _ => 0,
  };

  /// Hanya untuk tombol uji di mode debug: lewat jalur yang sama dengan
  /// event server, memakai tiket yang sudah dimuat. False bila tidak ada.
  bool debugNotify(NotificationKind kind) {
    final id = switch (kind) {
      NotificationKind.loan =>
        loans.where((loan) => loan.ticketId != null).firstOrNull?.ticketId,
      _ =>
        assignedTickets
            .followedBy(requests)
            .where((ticket) => ticket.key.startsWith('ticket-'))
            .firstOrNull
            ?.id,
    };
    if (id == null) return false;
    _notify((
      type: switch (kind) {
        NotificationKind.ticket => 'ticket.status',
        NotificationKind.message => 'message.created',
        NotificationKind.loan => 'loan.changed',
      },
      ticketId: id,
      jobId: null,
    ), _listSnapshot());
    return true;
  }

  bool _isListed(String key) =>
      requests.followedBy(assignedTickets).any((ticket) => ticket.key == key);

  /// Isi daftar sebelum dimuat ulang, untuk mengenali tiket dan tugas baru.
  ({Set<String> listed, Set<String> tasks}) _listSnapshot() => (
    listed: {for (final t in requests.followedBy(assignedTickets)) t.key},
    tasks: {
      for (final t in assignedTickets)
        if (isMyTask(t)) t.key,
    },
  );

  Future<HelpdeskTicket?> _tryLoadTicket(String key) async {
    try {
      return await _loadTicketByKey(key);
    } on ApiException {
      return null;
    }
  }

  /// Event chat tidak membawa isinya; null bila gagal dimuat.
  Future<ChatMessage?> _latestMessage(int? ticketId) async {
    if (ticketId == null) return null;
    try {
      final page = messagePageFromJson(
        await api.messages(ticketId),
        myId: userId,
      );
      return page.messages.where((message) => !message.isMine).lastOrNull;
    } on ApiException {
      return null;
    }
  }

  Future<void> _notify(
    RealtimeChange change,
    ({Set<String> listed, Set<String> tasks}) before,
  ) async {
    final key = changeKey(change);
    if (key == null || _isOwn(key)) return;
    final kind = switch (change.type) {
      'message.created' => NotificationKind.message,
      'loan.changed' => NotificationKind.loan,
      _ => NotificationKind.ticket,
    };
    // Pesannya sudah terlihat di layar.
    if (kind == NotificationKind.message && _isReading(key)) return;
    final loan = loans
        .where((loan) => 'ticket-${loan.ticketId}' == key)
        .firstOrNull;
    var ticket = findTicket(key);
    final NotificationText text;
    if (kind == NotificationKind.message) {
      text = chatNotificationText(
        await _latestMessage(change.ticketId),
        about: ticket?.title ?? loan?.title,
      );
    } else if (loan != null &&
        (kind == NotificationKind.loan || ticket == null)) {
      text = loanNotificationText(loan, mine: loan.borrowerId == userId);
    } else {
      // Tiket yang ditangani rekan tidak ada di daftar saya.
      if (!_isListed(key)) ticket = await _tryLoadTicket(key) ?? ticket;
      text = ticket == null
          ? (
              title: kind == NotificationKind.loan
                  ? 'Peminjaman diperbarui'
                  : 'Tiket diperbarui',
              body: 'Ketuk untuk melihat rinciannya',
            )
          : ticketNotificationText(
              ticket,
              mine: isMyRequest(ticket),
              isNew:
                  change.type.endsWith('.created') ||
                  // Server belum tentu mengirim event ".created".
                  (!before.listed.contains(key) &&
                      ticket.status == TicketStatus.open &&
                      DateTime.now().difference(ticket.createdAt).abs() <
                          const Duration(minutes: 10)),
              newlyAssigned: isMyTask(ticket) && !before.tasks.contains(key),
            );
    }
    if (_disposed) return;
    final now = DateTime.now();
    final item = (
      id: _nextNotificationId++,
      kind: kind,
      title: text.title,
      description: text.body,
      status: kind == NotificationKind.ticket ? ticket?.status : null,
      ticketKey: key,
      at: now,
      read: false,
    );
    notifications.value = [item, ...notifications.value.take(49)];
    if (pushActive && _inBackground) return;
    // Kabar beruntun cukup berbunyi sekali.
    final last = _lastSound;
    final silent =
        last != null && now.difference(last) < const Duration(seconds: 2);
    if (!silent) _lastSound = now;
    onNotification?.call(item, silent: silent);
  }

  /// Request yang masih berjalan bisa selesai setelah logout (mis. 401 di
  /// tengah pull-to-refresh menutup sesi); hasilnya diabaikan saja.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _realtimeDebounce?.cancel();
    _realtimeListener?.cancel();
    _realtime?.dispose();
    _changes.close();
    notifications.dispose();
    super.dispose();
  }
}

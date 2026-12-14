import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../api/api_client.dart';
import '../api/api_mapping.dart';
import '../loan/loan_model.dart';
import '../profile/profile_attribute.dart';
import '../request/request_model.dart';
import '../services/service_model.dart';
import 'notification_model.dart';

enum LoadState { loading, ready, failed }

/// Batas halaman yang diambil per daftar, agar akun dengan riwayat sangat
/// panjang tidak membuat pemuatan awal lambat.
const _maxPages = 10;

class HelpdeskController extends ChangeNotifier {
  HelpdeskController({required this.api, required this._user});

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

  Json _metadata = const {};
  List<ServiceUnit> serviceUnits = const [];

  /// Batas ukuran satu berkas unggahan, dalam KB.
  int get maxUploadKb => (_metadata['max_upload_kb'] as num?)?.toInt() ?? 2048;

  bool get _facilityAccess => _metadata['facility_access'] == true;

  String get _facilityName => facilityName(_metadata);

  List<HelpdeskTicket> requests = const [];
  List<HelpdeskTicket> assignedTickets = const [];
  LoadState state = LoadState.loading;
  String? loadError;

  /// Belum ada endpoint notifikasi; daftar terisi setelah real-time
  /// tersambung.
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
  /// lama tetap tampil bila gagal; yang dikembalikan adalah pesan galatnya.
  Future<String?> refresh() async {
    try {
      final metadata = await api.metadata();
      _metadata = metadata;
      final (mine, assigned, loanRows) = await (
        _allPages((page) => api.myRequests(page: page)),
        _loadAssigned(),
        _allPages((page) => api.loans(page: page)),
      ).wait;
      serviceUnits = unitsFromMetadata(metadata);
      requests = [
        for (final row in mine)
          ?myRequestFromJson(row, api, facilityName: _facilityName),
      ];
      assignedTickets = assigned;
      loans = [for (final row in loanRows) loanFromJson(row)];
      state = LoadState.ready;
      loadError = null;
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
    final tickets = await _allPages(
      (page) => api.tickets(page: page, mine: true),
    );
    final jobs = _facilityAccess
        ? await _allPages((page) => api.facilityJobs(page: page))
        : const <Json>[];
    return [
      for (final json in tickets) ticketFromJson(json, api, assignedView: true),
      for (final json in jobs)
        if (facilityJobFromJson(
              json,
              api,
              assignedView: true,
              unitName: _facilityName,
            )
            case final job when job.assigneeIds.contains(userId))
          job,
    ];
  }

  Future<List<Json>> _allPages(Future<Json> Function(int page) load) async {
    final rows = <Json>[];
    for (var page = 1; page <= _maxPages; page++) {
      final result = pageFromJson(await load(page));
      rows.addAll(result.rows);
      if (!result.hasMore) break;
    }
    return rows;
  }

  HelpdeskTicket? findTicket(String key) {
    for (final ticket in [...requests, ...assignedTickets]) {
      if (ticket.key == key) return ticket;
    }
    return null;
  }

  /// Memuat detail lengkap dan riwayat satu tiket, lalu memperbaruinya di
  /// kedua daftar. Mengembalikan pesan galat bila gagal.
  Future<String?> loadTicket(HelpdeskTicket ticket) async {
    try {
      final path = ticket.isFacility ? 'facility-jobs' : 'tickets';
      final (detail, activities) = await (
        api.get('$path/${ticket.id}'),
        api.get('$path/${ticket.id}/activities'),
      ).wait;
      final json = (detail['data'] ?? detail) as Json;
      final events = eventsFromJson(activities['data']);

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
          requestedBy: parsed.requestedBy,
          createdAt: parsed.createdAt,
          attachments: parsed.attachments,
          category: parsed.category,
          location: parsed.location,
          urgency: parsed.urgency,
          details: parsed.details,
          events: events,
          isLoan: parsed.isLoan,
        );
      }

      requests = [
        for (final t in requests)
          t.key == ticket.key ? parse(assignedView: false) : t,
      ];
      assignedTickets = [
        for (final t in assignedTickets)
          t.key == ticket.key ? parse(assignedView: true) : t,
      ];
      notifyListeners();
      return null;
    } on ParallelWaitError<(Json?, Json?), dynamic> catch (e) {
      final error = e.errors.$1 ?? e.errors.$2;
      return error is ApiException ? error.message : 'Detail gagal dimuat.';
    }
  }

  /// Menjalankan satu aksi tiket, lalu memuat ulang detail dan daftar.
  Future<String?> _act(HelpdeskTicket ticket, Future<void> action) async {
    try {
      await action;
    } on ApiException catch (e) {
      return e.message;
    }
    await refresh();
    return loadTicket(ticket);
  }

  Future<String?> takeTicket(HelpdeskTicket ticket) =>
      _act(ticket, api.assignTicket(ticket.id, userId));

  Future<String?> releaseTicket(HelpdeskTicket ticket) =>
      _act(ticket, api.releaseTicket(ticket.id));

  Future<String?> completeTicket(HelpdeskTicket ticket, String note) =>
      _act(ticket, api.setTicketStatus(ticket.id, 'complete', note: note));

  Future<String?> reopenTicket(HelpdeskTicket ticket, String note) =>
      _act(ticket, api.setTicketStatus(ticket.id, 'in_progress', note: note));

  /// Mengunggah satu foto dan mengembalikan id berkasnya.
  /// Melempar [ApiException] bila terlalu besar atau gagal.
  Future<int> _upload(
    TicketAttachment attachment, {
    bool inline = false,
  }) async {
    final bytes = await attachment.bytes();
    if (bytes.length > maxUploadKb * 1024) {
      throw ApiException(
        null,
        'Foto ${attachment.name} melebihi batas '
        '${(maxUploadKb / 1024).toStringAsFixed(0)} MB.',
      );
    }
    final uploaded = await api.uploadFile(
      bytes,
      attachment.name,
      inline: inline,
    );
    return (uploaded['id'] as num).toInt();
  }

  /// Mengunggah foto lalu membuat tiket atau laporan work order.
  /// Melempar [ApiException] bila gagal.
  Future<HelpdeskTicket> createRequest(
    ServiceUnit unit,
    HelpService service,
    TicketRequest request,
  ) async {
    final photoIds = [
      for (final attachment in request.attachments)
        await _upload(attachment, inline: service.isFacility),
    ];

    final HelpdeskTicket created;
    if (service.isFacility) {
      final json = await api.reportFacilityProblem(
        description: request.description,
        photoIds: photoIds,
        location: request.location.isEmpty ? null : request.location,
        floor: request.floor.isEmpty ? null : request.floor,
      );
      created = facilityJobFromJson(
        json,
        api,
        assignedView: false,
        unitName: unit.name,
      );
    } else {
      final json = await api.createTicket(
        unitId: unit.id,
        categoryId: service.id,
        title: request.title,
        descriptionHtml: textToHtml(request.description),
        fields: request.fields,
        attachmentIds: photoIds,
      );
      created = ticketFromJson(json, api, assignedView: false);
    }
    await refresh();
    return findTicket(created.key) ?? created;
  }

  Future<List<ChatMessage>> messages(HelpdeskTicket ticket) async {
    final json = await api.messages(ticket.id);
    final rows = json['data'];
    return [
      if (rows is List)
        for (final row in rows)
          if (row is Json) messageFromJson(row, myId: userId),
    ];
  }

  Future<ChatMessage> sendMessage(HelpdeskTicket ticket, String body) async {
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

  /// Memuat ulang daftar peminjaman saja. Mengembalikan pesan galat.
  Future<String?> refreshLoans() async {
    try {
      final rows = await _allPages((page) => api.loans(page: page));
      loans = [for (final row in rows) loanFromJson(row)];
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
    final created = loanFromJson((json['data'] ?? json) as Json);
    await refreshLoans();
    return findLoan(created.id) ?? created;
  }

  Future<String?> _loanAct(Future<void> Function() action) async {
    try {
      await action();
    } on ApiException catch (e) {
      return e.message;
    }
    return refreshLoans();
  }

  Future<String?> approveLoan(Loan loan) =>
      _loanAct(() => api.approveLoan(loan.id));

  Future<String?> rejectLoan(Loan loan, String note) =>
      _loanAct(() => api.rejectLoan(loan.id, note: note));

  Future<String?> cancelLoan(Loan loan, String note) =>
      _loanAct(() => api.cancelLoan(loan.id, note: note));

  /// Serah terima: foto peminjam diunggah dulu, lalu status jadi Dipinjam.
  Future<String?> checkoutLoan(Loan loan, XFile photo, String? note) =>
      _loanAct(() async {
        final photoId = await _upload(
          TicketAttachment.file(photo),
          inline: true,
        );
        await api.checkoutLoan(loan.id, photoId: photoId, note: note);
      });

  Future<String?> returnLoan(
    Loan loan,
    Map<int, LoanCondition> conditions,
    String? note,
  ) => _loanAct(
    () => api.returnLoan(loan.id, {
      for (final MapEntry(:key, :value) in conditions.entries) key: value.name,
    }, note: note),
  );

  /// Hanya staf IT, dan hanya saat barang tidak sedang dipesan atau dipinjam.
  Future<String?> setAssetStatus(LoanAsset asset, AssetStatus status) async {
    try {
      await api.setAssetStatus(asset.id, status.name);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Tiket `kind = loan` untuk membuka percakapan peminjaman.
  Future<HelpdeskTicket> loanTicket(Loan loan) async {
    final known = findTicket('ticket-${loan.ticketId}');
    if (known != null) return known;
    final json = await api.get('tickets/${loan.ticketId}');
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
            title: item.title,
            ticketKey: item.ticketKey,
            description: item.description,
            read: true,
          )
        else
          item,
    ];
  }

  @override
  void dispose() {
    notifications.dispose();
    super.dispose();
  }
}

import 'package:flutter/material.dart';

import '../admin/admin_model.dart';
import '../facility/facility_form_model.dart';
import '../facility/facility_job_model.dart';
import '../home/dashboard_model.dart';
import '../inventory/facility_asset_model.dart';
import '../loan/loan_model.dart';
import '../request/request_model.dart';
import '../services/service_model.dart';
import 'api_client.dart';

// Satu-satunya tempat yang mengenal nama field JSON server. Bila server
// ternyata memakai nama lain, perbaiki di file ini saja.
//
// Sumber bentuk data: koleksi Postman (deskripsi endpoint) dan respons login
// sungguhan. Respons tiket, work order, aktivitas dan pesan belum pernah
// dilihat langsung, jadi pembacaannya sengaja toleran: field yang hilang
// tidak membuat aplikasi gagal.

String? _text(Object? value) => switch (value) {
  null => null,
  final String s when s.trim().isEmpty => null,
  final String s => s.trim(),
  final num n => '$n',
  _ => null,
};

/// Nama dari objek relasi (`{ name: ... }`) atau teks langsung.
String? _name(Object? value) =>
    value is Map ? _text(value['name']) : _text(value);

int? _int(Object? value) => switch (value) {
  final int n => n,
  final String s => int.tryParse(s),
  _ => null,
};

DateTime _date(Object? value) =>
    DateTime.tryParse(_text(value) ?? '') ?? DateTime.now();

List<Json> _list(Object? value) => [
  if (value is List)
    for (final item in value)
      if (item is Map<String, dynamic>) item,
];

/// Status tiket (`open | in_progress | complete`) dan work order
/// (`open | in_progress | done`).
TicketStatus statusFromApi(Object? value) => switch (value) {
  'in_progress' => TicketStatus.active,
  // 'resolved' hanya ada di riwayat tiket lama.
  'complete' || 'done' || 'resolved' => TicketStatus.done,
  _ => TicketStatus.open,
};

Urgency urgencyFromApi(Object? value) => switch (value) {
  'low' => Urgency.low,
  'high' => Urgency.high,
  'urgent' => Urgency.urgent,
  'development' => Urgency.development,
  _ => Urgency.normal,
};

/// Nilai `priority` untuk `PATCH tickets/{id}/priority`.
String urgencyToApi(Urgency urgency) => switch (urgency) {
  Urgency.low => 'low',
  Urgency.normal => 'normal',
  Urgency.high => 'high',
  Urgency.urgent => 'urgent',
  Urgency.development => 'development',
};

/// `metadata.staff`: orang yang bisa ditambahkan atau menerima pengalihan.
/// Server mengirim `{ id, name, role, unit_ids: [..] }` (terlihat
/// 15-12-2026); `department_id` tetap dibaca sebagai cadangan.
List<StaffMember> staffFromMetadata(Json metadata) => [
  for (final person in _list(metadata['staff']))
    if ((_int(person['id']), _name(person)) case (final id?, final name?))
      (
        id: id,
        name: name,
        unitIds: switch (person['unit_ids']) {
          final List<dynamic> ids => [for (final unit in ids) ?_int(unit)],
          _ => [?_int(person['department_id'])],
        },
      ),
];

/// Teks polos dari `description_html`; server hanya menyimpan format aman.
String htmlToText(String html) => html
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'</(p|div|li|h\d)>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();

/// Deskripsi dari form (teks polos) menjadi HTML paragraf untuk server.
String textToHtml(String text) {
  String escape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  return text
      .trim()
      .split(RegExp(r'\n\s*\n'))
      .map(
        (paragraph) => '<p>${escape(paragraph).replaceAll('\n', '<br>')}</p>',
      )
      .join();
}

bool _isImage(Json file) =>
    (_text(file['mime']) ?? '').startsWith('image/') ||
    RegExp(
      r'\.(jpe?g|png|gif|webp)$',
      caseSensitive: false,
    ).hasMatch(_text(file['original_name']) ?? '');

List<TicketAttachment> _images(Object? files, ApiClient api) => [
  for (final file in _list(files))
    if (_int(file['id']) case final id? when _isImage(file))
      TicketAttachment.remote(
        name: _text(file['original_name']) ?? 'Gambar $id',
        load: () async => (await api.downloadFile(id)).bytes,
      ),
];

/// Berkas selain gambar tidak ditampilkan di galeri, jadi namanya dicatat
/// di rincian agar tidak hilang.
Map<String, String> _otherFiles(Object? files) {
  final names = [
    for (final file in _list(files))
      if (!_isImage(file)) _text(file['original_name']) ?? 'Berkas',
  ];
  return names.isEmpty ? const {} : {'Berkas lain': names.join(', ')};
}

/// Jawaban isian tambahan: daftar `{label, value}` atau peta label → nilai.
Map<String, String> _customFields(Object? value) {
  if (value is Map) {
    return {
      for (final MapEntry(:key, value: answer) in value.entries)
        '$key': ?_text(answer),
    };
  }
  return {
    for (final field in _list(value))
      if ((
            _text(field['label']) ?? _name(field['field']),
            _text(field['value']),
          )
          case (final label?, final answer?))
        label: answer,
  };
}

/// Id pengirim tiket (`requester`, atau `user` di bentuk lain).
int? ticketRequesterId(Json json) =>
    switch (json['requester'] ?? json['user']) {
      final Map<String, dynamic> person => _int(person['id']),
      _ => _int(json['requester_id']),
    };

/// Tiket (`kind = support` atau `loan`).
///
/// [assignedView]: dari "Tugas saya", sehingga [HelpdeskTicket.department]
/// berisi departemen asal pengirim, bukan unit tujuan.
HelpdeskTicket ticketFromJson(
  Json json,
  ApiClient api, {
  required bool assignedView,
}) {
  final requester = json['requester'] ?? json['user'];
  final assignees = _list(json['assignees']);
  final names = [for (final a in assignees) ?_name(a)];
  return HelpdeskTicket(
    id: _int(json['id']) ?? 0,
    source: TicketSource.ticket,
    serverNumber: _text(json['number']),
    title: _text(json['title']) ?? 'Tanpa judul',
    description: htmlToText(
      _text(json['description_html']) ?? _text(json['description']) ?? '',
    ),
    status: statusFromApi(json['status']),
    department: assignedView
        ? _name(requester is Map ? requester['department'] : null) ?? '-'
        : _name(json['unit']) ?? '-',
    assignee: names.isEmpty ? unassigned : names.join(', '),
    assigneeIds: [for (final a in assignees) ?_int(a['id'])],
    assignedStaff: [
      for (final a in assignees)
        if ((_int(a['id']), _name(a)) case (final id?, final name?))
          (id: id, name: name, unitIds: const []),
    ],
    unitId: switch (json['unit']) {
      final Map<String, dynamic> unit => _int(unit['id']),
      _ => _int(json['unit_id']),
    },
    requesterId: ticketRequesterId(json),
    requestedBy: _name(requester) ?? '-',
    createdAt: _date(json['created_at']),
    attachments: _images(json['attachments'], api),
    category: _name(json['category']),
    urgency: urgencyFromApi(json['priority']),
    details: {
      ..._customFields(json['custom_fields']),
      ..._otherFiles(json['attachments']),
    },
    isLoan: json['kind'] == 'loan',
  );
}

/// Status tiket untuk filter `GET /tickets`; null bila server tidak
/// mengenalnya.
String? ticketStatusToApi(TicketStatus status) => switch (status) {
  TicketStatus.open => 'open',
  TicketStatus.active => 'in_progress',
  TicketStatus.done => 'complete',
  _ => null,
};

/// Satu halaman `GET /tickets`. [counts] = jumlah per status dari server.
typedef TicketPage = ({
  List<HelpdeskTicket> rows,
  bool hasMore,
  int total,
  Map<TicketStatus, int> counts,
});

/// Permintaan milik [myId] dibaca dari sisi pengirim (departemen tujuan).
TicketPage ticketPageFromJson(Json json, ApiClient api, {required int myId}) {
  final page = pageFromJson(json);
  final counts = json['counts'];
  return (
    rows: [
      for (final row in page.rows)
        ticketFromJson(row, api, assignedView: ticketRequesterId(row) != myId),
    ],
    hasMore: page.hasMore,
    total: _int(json['total']) ?? page.rows.length,
    // PHP mengirim `[]` bila tidak ada hitungan.
    counts: {
      if (counts is Map)
        for (final MapEntry(:key, :value) in counts.entries)
          statusFromApi(key): _int(value) ?? 0,
    },
  );
}

FacilityScale? _scale(Object? value) => switch (value) {
  'minor' => FacilityScale.minor,
  'moderate' => FacilityScale.moderate,
  'major' => FacilityScale.major,
  _ => null,
};

/// Isi mentah work order untuk alur petugas.
FacilityJobInfo facilityJobInfoFromJson(Json json) {
  final asset = json['asset'];
  return FacilityJobInfo(
    description: _text(json['description']) ?? '',
    status: _text(json['status']) ?? 'open',
    location: _text(json['location']),
    floor: _text(json['floor']),
    jobType: _text(json['job_type']),
    priority: _text(json['priority']) ?? 'normal',
    scope: _text(json['scope']),
    scopeEngineering: _text(json['scope_engineering']),
    scale: _scale(json['scale']),
    inventoryNo:
        _text(json['inventory_no']) ??
        (asset is Map ? _text(asset['inventory_no']) : null),
    inventoryName: asset is Map ? _text(asset['name']) : null,
    analysis: _text(json['analysis']),
    progressNote: _text(json['progress_note']),
    openedAt: _text(json['opened_at']),
    doneAt: _text(json['done_at']),
  );
}

/// Isi `POST /facility-jobs/{id}/take`.
Json facilityTakeToJson(FacilityClassification value, String note) => {
  ..._classificationToJson(value),
  'note': note,
};

Json _classificationToJson(FacilityClassification value) => {
  'job_type': value.jobType,
  'priority': value.priority,
  'scope': value.scope,
  'scope_engineering': value.scopeEngineering,
  'scale': value.scale?.name,
  'inventory_no': value.inventoryNo,
};

/// Isi edit penuh `PATCH /facility-jobs/{id}`: semua field dikirim, dan
/// waktu buka/selesai dikembalikan apa adanya agar tidak terhapus.
Json facilityJobToJson(FacilityJobInfo info) => {
  'description': info.description,
  'location': info.location,
  'floor': info.floor,
  'status': info.status,
  ..._classificationToJson(info.classification),
  'analysis': info.analysis,
  'progress_note': info.progressNote,
  'opened_at': info.openedAt,
  'done_at': info.doneAt,
};

Map<String, Object?> facilityJobFilterToQuery(FacilityJobFilter filter) => {
  'status': filter.status,
  'job_type': filter.jobType,
  'scope': filter.scope,
  'scale': filter.scale?.name,
  'floor': filter.floor,
  'sort': filter.sort.name,
};

/// `options` daftar work order. Barang inventaris bisa berupa teks atau
/// `{ inventory_no, name }`.
FacilityJobOptions facilityJobOptionsFromJson(Object? options) {
  final inventory = options is Map
      ? (options['inventory'] ??
            options['inventory_items'] ??
            options['assets'])
      : null;
  final jobTypes = _options(options, 'job_type');
  return FacilityJobOptions(
    jobTypes: jobTypes.isEmpty ? defaultJobTypes : jobTypes,
    scopes: _options(options, 'scope'),
    locations: _options(options, 'location'),
    floors: _options(options, 'floor'),
    inventory: [
      if (inventory is List)
        for (final item in inventory)
          if (_text(item is Map ? item['inventory_no'] : item) case final no?)
            (no: no, name: item is Map ? _text(item['name']) ?? no : no),
    ],
  );
}

/// Satu halaman daftar work order beserta jumlah per status (server).
({
  List<HelpdeskTicket> rows,
  bool hasMore,
  int total,
  Map<String, int> counts,
  FacilityJobOptions options,
})
facilityJobPageFromJson(Json json, ApiClient api, {required String unitName}) {
  final page = pageFromJson(json);
  final counts = json['counts'];
  return (
    rows: [
      for (final row in page.rows)
        facilityJobFromJson(row, api, assignedView: true, unitName: unitName),
    ],
    hasMore: page.hasMore,
    total: _int(json['total']) ?? page.rows.length,
    counts: {
      if (counts is Map)
        for (final MapEntry(:key, :value) in counts.entries)
          '$key': _int(value) ?? 0,
    },
    options: facilityJobOptionsFromJson(json['options']),
  );
}

/// Work order Building & Facility. Tidak punya judul, jadi judulnya diambil
/// dari baris pertama deskripsi.
HelpdeskTicket facilityJobFromJson(
  Json json,
  ApiClient api, {
  required bool assignedView,
  required String unitName,
}) {
  final requester = json['requester'] ?? json['user'];
  final description = _text(json['description']) ?? '';
  final assignee = _name(json['assignee']);
  final floor = _text(json['floor']);
  final info = facilityJobInfoFromJson(json);
  return HelpdeskTicket(
    id: _int(json['id']) ?? 0,
    source: TicketSource.facility,
    serverNumber: _text(json['number']),
    title: description.split('\n').first,
    description: description,
    status: statusFromApi(json['status']),
    department: assignedView
        ? _name(requester is Map ? requester['department'] : null) ?? '-'
        : unitName,
    assignee: assignee ?? unassigned,
    assigneeIds: [?_int((json['assignee'] as Map?)?['id'])],
    requesterId: ticketRequesterId(json),
    requestedBy: _name(requester) ?? '-',
    createdAt: _date(json['created_at']),
    attachments: _images(json['photos'], api),
    category: _text(json['job_type']) ?? unitName,
    location: [
      ?_text(json['location']),
      if (floor != null) 'Lantai $floor',
    ].join(', '),
    urgency: urgencyFromApi(json['priority']),
    details: {
      'Lingkup': ?info.scope,
      'Pelaksana': ?info.scopeEngineering,
      'Skala': ?info.scale?.label,
      if (info.inventoryNo != null)
        'Inventaris': [info.inventoryNo!, ?info.inventoryName].join(' · '),
      'Analisis': ?info.analysis,
      'Progres': ?info.progressNote,
    },
    facility: info,
  );
}

/// Satu baris `/my-requests`: `{ type: "ticket" | "facility", item }`.
HelpdeskTicket? myRequestFromJson(
  Json row,
  ApiClient api, {
  required String facilityName,
}) {
  final item = row['item'];
  if (item is! Json) return null;
  return row['type'] == 'facility'
      ? facilityJobFromJson(
          item,
          api,
          assignedView: false,
          unitName: facilityName,
        )
      : ticketFromJson(item, api, assignedView: false);
}

/// Perubahan status di `detail`: `in_progress → done • catatan`.
final _changeDetail = RegExp(
  r'^(\w+)\s*→\s*(\w+)(?:\s*[•·]\s*(.*))?$',
  dotAll: true,
);

/// Merapikan `detail` buatan server untuk kejadian petugas: nama pelaku
/// dibuang karena sudah tampil di bawah judul, kalimat Inggris diterjemahkan.
String? _staffDetail(String? detail, String? actor) {
  if (detail == null) return null;
  const assignedTo = 'Assigned to: ';
  final parts = [
    for (final part in detail.split(' • '))
      if (part.replaceFirst(assignedTo, '') != actor)
        part == 'back to the open queue'
            ? 'Kembali ke antrean terbuka'
            : part.replaceFirst(assignedTo, 'Ditugaskan ke '),
  ];
  return parts.isEmpty ? null : parts.join(' • ');
}

/// Petugas dikeluarkan orang lain: `detail` diawali nama selain pelakunya.
bool _removedByOther(String? detail, String? actor) {
  final person = detail?.split(' • ').first;
  return person != null &&
      actor != null &&
      person != actor &&
      person != 'back to the open queue';
}

/// Aktivitas tiket atau work order, urut dari yang terlama. Kejadian
/// pembuatan dilewati karena [HelpdeskTicket.history] sudah mengawalinya.
List<TicketEvent> eventsFromJson(Object? activities, ApiClient api) {
  final events = <TicketEvent>[];
  for (final activity in _list(activities)) {
    final action = _text(activity['action']) ?? _text(activity['type']) ?? '';
    if (action == 'created') continue;
    final data = switch (activity['data'] ?? activity['meta']) {
      final Map<String, dynamic> map => map,
      _ => const <String, dynamic>{},
    };
    final actor = _name(activity['user'] ?? activity['actor']);
    final rawDetail = _text(activity['detail']);
    final detail = switch (action) {
      'taken' ||
      'joined' ||
      'assigned' ||
      'transferred' ||
      'released' => _staffDetail(rawDetail, actor),
      _ => rawDetail,
    };
    final change = action == 'status' || action == 'priority'
        ? _changeDetail.firstMatch(detail ?? '')
        : null;
    final to =
        activity['to'] ?? data['to'] ?? data['status'] ?? change?.group(2);
    // [statusFromApi] membaca nilai asing sebagai Terbuka. Di riwayat itu
    // menyesatkan, jadi teks asli dari server yang ditampilkan.
    final unknownStatus =
        action == 'status' &&
        !const {
          'open',
          'in_progress',
          'complete',
          'done',
          'resolved',
        }.contains(to);
    events.add((
      title: switch (action) {
        'taken' => 'Tugas diambil',
        'joined' => 'Petugas bergabung',
        'assigned' => 'Petugas ditambahkan',
        'transferred' => 'Tugas dialihkan',
        'released' when _removedByOther(rawDetail, actor) =>
          'Petugas dikeluarkan',
        'released' => 'Petugas melepas tugas',
        'priority' => 'Prioritas diubah: ${urgencyFromApi(to).label}',
        'status' when unknownStatus => 'Status diperbarui',
        'status' => 'Status: ${statusFromApi(to).label}',
        'note' => 'Catatan petugas',
        'update' ||
        'progress' => to == 'done' ? 'Pekerjaan selesai' : 'Progres dikirim',
        'inventory' => 'Inventaris diperbarui',
        final other when other.startsWith('loan.') => 'Peminjaman diperbarui',
        _ => _text(activity['description']) ?? 'Pembaruan',
      },
      actor: actor ?? '-',
      at: _date(activity['created_at']),
      note:
          _text(activity['note']) ??
          _text(activity['body']) ??
          (change == null || unknownStatus ? detail : _text(change.group(3))),
      photos: _images(activity['photos'], api),
    ));
  }
  return events..sort((a, b) => a.at.compareTo(b.at));
}

ChatMessage messageFromJson(Json json, {required int myId}) {
  final user = json['user'];
  return ChatMessage(
    id: _int(json['id']) ?? 0,
    sender: _name(user) ?? '-',
    message: _text(json['body']) ?? htmlToText(_text(json['body_html']) ?? ''),
    at: _date(json['created_at']),
    attachments: [
      for (final file in _list(json['attachments']))
        _text(file['original_name']) ?? 'Lampiran',
    ],
    isMine: user is Map && _int(user['id']) == myId,
  );
}

/// Server mengirim paling banyak 50 pesan per permintaan.
const messagePageSize = 50;

/// Pesan urut dari yang terlama. Bila server tidak mengirim `has_more`,
/// halaman penuh dianggap masih ada pesan yang lebih lama.
({List<ChatMessage> messages, bool hasMore}) messagePageFromJson(
  Json json, {
  required int myId,
}) {
  final rows = _list(json['data']);
  return (
    messages: [for (final row in rows) messageFromJson(row, myId: myId)],
    hasMore: switch (json['has_more']) {
      final bool value => value,
      _ => rows.length >= messagePageSize,
    },
  );
}

ServiceField _fieldFromJson(Json json) {
  final options = json['options'];
  return ServiceField(
    id: '${json['id']}',
    label: _text(json['label']) ?? _text(json['name']) ?? 'Isian',
    options: switch (options) {
      final List list => [for (final o in list) ?_name(o)],
      final String s => [for (final o in s.split(RegExp(r'[,\n]'))) ?_text(o)],
      _ => const [],
    },
    required: json['required'] == true || json['is_required'] == true,
  );
}

/// Unit dan kategori untuk form buat tiket. Kategori peminjaman
/// (`is_loan`) tetap dicantumkan karena membuka alur peminjaman. Building &
/// Facility tidak menerima tiket, jadi ditambahkan sebagai laporan work
/// order bila unitnya dikenal.
List<ServiceUnit> unitsFromMetadata(Json metadata) {
  final itUnitId = _int(metadata['it_unit_id']);
  final facilityId = _int(metadata['facility_unit_id']);
  final units = [
    for (final unit in _list(metadata['units']))
      ServiceUnit(
        id: _int(unit['id']) ?? 0,
        name: _name(unit) ?? 'Unit',
        icon: _int(unit['id']) == itUnitId
            ? Icons.computer_rounded
            : Icons.support_agent_rounded,
        services: [
          for (final category in _list(unit['categories']))
            HelpService(
              id: _int(category['id']) ?? 0,
              name: _name(category) ?? 'Layanan',
              description: _text(category['description']) ?? '',
              icon: category['is_loan'] == true
                  ? Icons.devices_other_rounded
                  : Icons.build_circle_outlined,
              fields: [
                for (final field in _list(category['fields']))
                  _fieldFromJson(field),
              ],
              isLoan: category['is_loan'] == true,
            ),
        ],
      ),
  ];
  if (facilityId != null && !units.any((unit) => unit.id == facilityId)) {
    units.add(
      ServiceUnit(
        id: facilityId,
        name: facilityName(metadata),
        icon: Icons.apartment_rounded,
        isFacility: true,
        services: const [
          HelpService(
            id: 0,
            name: 'Laporkan kerusakan',
            description: 'AC, listrik, air, bangunan, furnitur',
            icon: Icons.handyman_outlined,
            isFacility: true,
          ),
        ],
      ),
    );
  }
  return units;
}

/// Nama unit Building & Facility menurut daftar departemen di metadata.
String facilityName(Json metadata) {
  final id = _int(metadata['facility_unit_id']);
  for (final department in [
    ..._list(metadata['departments']),
    ..._list(metadata['units']),
  ]) {
    if (_int(department['id']) == id) {
      return _name(department) ?? 'Building & Facility';
    }
  }
  return 'Building & Facility';
}

/// Label peran untuk profil.
String roleLabel(Object? role) => switch (role) {
  'super_admin' => 'Super Admin',
  'staff' => 'Staf',
  'requester' => 'Pemohon',
  _ => '-',
};

/// Data halaman berderet Laravel: `{ data, current_page, last_page }`.
({List<Json> rows, bool hasMore}) pageFromJson(Json json) {
  final current = _int(json['current_page']) ?? 1;
  final last = _int(json['last_page']) ?? current;
  return (rows: _list(json['data']), hasMore: current < last);
}

DateTime? _optionalDate(Object? value) =>
    DateTime.tryParse(_text(value) ?? '')?.toLocal();

/// Barang inventaris IT (`GET /assets`).
LoanAsset assetFromJson(Json json) {
  final activeLoan = json['active_loan'];
  return LoanAsset(
    id: _int(json['id']) ?? 0,
    code: _text(json['code']) ?? '-',
    name: _text(json['name']) ?? 'Barang',
    serial: _text(json['serial']) ?? _text(json['serial_number']),
    location: _text(json['location']),
    status: switch (json['status']) {
      'reserved' => AssetStatus.reserved,
      'borrowed' => AssetStatus.borrowed,
      'maintenance' => AssetStatus.maintenance,
      _ => AssetStatus.available,
    },
    borrower: activeLoan is Map
        ? _name(
            activeLoan['borrower'] ??
                activeLoan['user'] ??
                activeLoan['requester'],
          )
        : null,
  );
}

/// Peminjaman (`GET /loans`). Barangnya bisa berupa objek aset langsung
/// atau baris `{ asset, condition }`; kondisi juga dicari di `pivot`.
Loan loanFromJson(Json json, ApiClient api) {
  final borrower = json['borrower'] ?? json['user'] ?? json['requester'];
  final ticket = json['ticket'];
  final items = _list(json['items'] ?? json['assets']);
  return Loan(
    id: _int(json['id']) ?? 0,
    number:
        _text(json['number']) ??
        (ticket is Map ? _text(ticket['number']) : null),
    status: switch (json['status']) {
      'approved' => LoanStatus.approved,
      'borrowed' => LoanStatus.borrowed,
      'returned' => LoanStatus.returned,
      'rejected' => LoanStatus.rejected,
      'cancelled' => LoanStatus.cancelled,
      _ => LoanStatus.waiting,
    },
    borrowerId: borrower is Map ? _int(borrower['id']) ?? 0 : 0,
    borrower: _name(borrower) ?? '-',
    borrowerUnit: borrower is Map ? _name(borrower['department']) : null,
    items: [
      for (final item in items)
        (
          asset: assetFromJson(
            item['asset'] is Map<String, dynamic>
                ? item['asset'] as Json
                : item,
          ),
          condition: switch (item['return_condition'] ??
              item['condition'] ??
              (item['pivot'] is Map ? item['pivot']['condition'] : null)) {
            'good' => LoanCondition.good,
            'damaged' => LoanCondition.damaged,
            _ => null,
          },
        ),
    ],
    purpose: _text(json['purpose']) ?? '-',
    createdAt: _date(json['created_at']).toLocal(),
    borrowedAt: _optionalDate(json['checked_out_at'] ?? json['borrowed_at']),
    returnedAt: _optionalDate(json['returned_at']),
    until: _optionalDate(json['due_at'] ?? json['until']),
    note: _text(json['return_note']) ?? _text(json['note']),
    ticketId:
        _int(json['ticket_id']) ??
        (ticket is Map ? _int(ticket['id']) : null) ??
        (json['kind'] == 'loan' ? _int(json['id']) : null),
    // Server hanya mengirim nomor berkasnya, tanpa nama asli.
    handoverPhoto: switch (_int(json['handover_photo_id'])) {
      final photoId? => TicketAttachment.remote(
        name: 'Foto serah terima',
        load: () async => (await api.downloadFile(photoId)).bytes,
      ),
      null => null,
    },
  );
}

/// Barang inventaris Building & Facility (`GET /facility-assets`).
FacilityAsset facilityAssetFromJson(Json json) => FacilityAsset(
  id: _int(json['id']),
  inventoryNo: _text(json['inventory_no']) ?? '-',
  name: _text(json['name']) ?? 'Barang',
  brand: _text(json['brand']),
  model: _text(json['model']),
  serialNumber: _text(json['serial_number']),
  company: _text(json['company']) ?? facilityCompanies.first,
  division: _text(json['division']),
  location: _text(json['location']),
  floor: _text(json['floor']),
  procurementYear: _int(json['procurement_year']),
  divisionItemNo: _text(json['division_item_no']),
  ownership: FacilityOwnership.values.firstWhere(
    (value) => value.name == json['ownership'],
    orElse: () => FacilityOwnership.hospital,
  ),
  condition: FacilityCondition.values.firstWhere(
    (value) => value.name == json['condition'],
    orElse: () => FacilityCondition.good,
  ),
  notes: _text(json['notes']),
);

/// Isi `POST` dan `PATCH /facility-assets`. Server mengosongkan field
/// opsional yang tidak dikirim, jadi semua field selalu dikirim.
Json facilityAssetToJson(FacilityAsset asset) => {
  'inventory_no': asset.inventoryNo,
  'name': asset.name,
  'brand': asset.brand,
  'model': asset.model,
  'serial_number': asset.serialNumber,
  'company': asset.company,
  'division': asset.division,
  'location': asset.location,
  'floor': asset.floor,
  'procurement_year': asset.procurementYear,
  'division_item_no': asset.divisionItemNo,
  'ownership': asset.ownership.name,
  'condition': asset.condition.name,
  'notes': asset.notes,
};

/// Query filter untuk daftar dan ekspor inventaris.
Map<String, Object?> facilityFilterToQuery(FacilityFilter filter) => {
  'condition': filter.condition?.name,
  'company': filter.company,
  'ownership': filter.ownership?.name,
  'division': filter.division,
  'floor': filter.floor,
  'sort': filter.sort.apiValue,
};

/// Pilihan filter dari server: daftar teks atau `{ value, label }`, di
/// bawah nama tunggal atau jamak (`division` / `divisions`).
List<String> _options(Object? options, String key) {
  if (options is! Map) return const [];
  final values = options[key] ?? options['${key}s'];
  return [
    if (values is List)
      for (final value in values)
        ?(value is Map ? _text(value['value']) : _text(value)),
  ];
}

FacilityAssetPage facilityAssetPageFromJson(Json json) {
  final page = pageFromJson(json);
  final counts = json['counts'];
  return (
    rows: [for (final row in page.rows) facilityAssetFromJson(row)],
    hasMore: page.hasMore,
    total: _int(json['total']) ?? page.rows.length,
    counts: {
      if (counts is Map)
        for (final condition in FacilityCondition.values)
          condition: _int(counts[condition.name]) ?? 0,
    },
    divisions: _options(json['options'], 'division'),
    floors: _options(json['options'], 'floor'),
  );
}

const _formKeys = {
  'date',
  'unit',
  'requester_name',
  'technician_name',
  'reporter_unit',
  'location',
  'asset_name',
  'asset_brand',
  'asset_sn',
  'chronology',
  'analysis',
  'estimate_date',
  'purpose',
  'purpose_note',
  'items',
  'attachments',
};

DateTime? _day(Object? value) => DateTime.tryParse(_text(value) ?? '');

String? _dayToJson(DateTime? date) => date == null
    ? null
    : '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';

/// Isi `data` formulir 007/008, dari formulir tersimpan atau `defaults`.
FacilityFormData facilityFormDataFromJson(Object? value) {
  final json = value is Map<String, dynamic>
      ? value
      : const <String, dynamic>{};
  return FacilityFormData(
    date: _day(json['date']),
    unit: _text(json['unit']),
    requesterName: _text(json['requester_name']),
    technicianName: _text(json['technician_name']),
    reporterUnit: _text(json['reporter_unit']),
    location: _text(json['location']),
    assetName: _text(json['asset_name']),
    assetBrand: _text(json['asset_brand']),
    assetSn: _text(json['asset_sn']),
    chronology: _text(json['chronology']),
    analysis: _text(json['analysis']),
    estimateDate: _day(json['estimate_date']),
    purpose: switch (json['purpose']) {
      'operational' => FacilityPurpose.operational,
      'new' => FacilityPurpose.newItem,
      'other' => FacilityPurpose.other,
      _ => null,
    },
    purposeNote: _text(json['purpose_note']),
    items: [
      for (final item in _list(json['items']))
        (
          name: _text(item['name']) ?? '',
          spec: _text(item['spec']) ?? '',
          qty: _text(item['qty']) ?? '',
          extra: _text(item['extra']) ?? '',
        ),
    ],
    attachments: [
      if (json['attachments'] case final List boxes)
        for (final box in boxes) ?_int(box),
    ],
    unknown: {
      for (final MapEntry(:key, :value) in json.entries)
        if (!_formKeys.contains(key)) key: value,
    },
  );
}

/// `data` lengkap untuk jenis formulirnya, sesuai contoh Postman.
Json facilityFormDataToJson(FacilityFormType type, FacilityFormData data) => {
  ...data.unknown,
  'date': _dayToJson(data.date),
  'unit': data.unit,
  'requester_name': data.requesterName ?? '',
  'technician_name': data.technicianName ?? '',
  if (type == FacilityFormType.damage) ...{
    'reporter_unit': data.reporterUnit ?? '',
    'location': data.location ?? '',
    'asset_name': data.assetName ?? '',
    'asset_brand': data.assetBrand ?? '',
    'asset_sn': data.assetSn ?? '',
    'chronology': data.chronology ?? '',
    'analysis': data.analysis ?? '',
    'estimate_date': _dayToJson(data.estimateDate),
  } else ...{
    'purpose': switch (data.purpose) {
      FacilityPurpose.operational => 'operational',
      FacilityPurpose.newItem => 'new',
      FacilityPurpose.other => 'other',
      null => null,
    },
    'purpose_note': data.purposeNote ?? '',
  },
  'items': [
    for (final item in data.items)
      {
        'name': item.name,
        'spec': item.spec,
        'qty': item.qty,
        'extra': item.extra,
      },
  ],
  'attachments': data.attachments,
};

FacilityForm facilityFormFromJson(Json json) => FacilityForm(
  id: _int(json['id']),
  type: json['type'] == 'purchase'
      ? FacilityFormType.purchase
      : FacilityFormType.damage,
  data: facilityFormDataFromJson(json['data']),
  updatedAt: _optionalDate(json['updated_at'] ?? json['created_at']),
  author: _name(json['user'] ?? json['author']),
);

/// Respons simpan: formulir langsung atau dibungkus `{ data: formulir }`.
FacilityForm facilityFormFromResponse(Json json) =>
    facilityFormFromJson(switch (json['data']) {
      final Json form when form.containsKey('type') => form,
      _ => json,
    });

/// Nilai `type` formulir di server.
String facilityFormTypeToApi(FacilityFormType type) => type.name;

/// Isi event `helpdesk.changed`: apa yang berubah, dan tiket atau work
/// order mana.
typedef RealtimeChange = ({String type, int? ticketId, int? jobId});

RealtimeChange realtimeChangeFromJson(Json data) => (
  type: _text(data['type']) ?? '',
  ticketId: _int(data['ticket_id']),
  jobId: _int(data['job_id']),
);

/// Channel yang dilanggan, sesuai panduan real-time di Postman.
Set<String> realtimeChannels({
  required int userId,
  required Object? role,
  required Json metadata,
  required bool isItStaff,
}) {
  final facilityUnit = _int(metadata['facility_unit_id']);
  final facilityAccess = metadata['facility_access'] == true;
  final units = <int>{
    if (role == 'super_admin')
      for (final unit in _list(metadata['units'])) ?_int(unit['id'])
    else if (role == 'staff')
      if (metadata['my_units'] case final List ids)
        for (final id in ids) ?_int(id),
    if (role != 'requester' && facilityAccess && facilityUnit != null)
      facilityUnit,
  };
  return {
    'private-helpdesk.user.$userId',
    for (final unit in units) 'private-helpdesk.unit.$unit',
    isItStaff ? 'private-helpdesk.it' : 'private-helpdesk.assets',
  };
}

/// Nilai `auth` dari `/broadcasting/auth`.
String channelAuthFromJson(Json json) => '${json['auth'] ?? ''}';

// ------------------------------------------------------------- Akun

/// Balasan `register/code`: ke mana kode dikirim, masa berlaku, dan kapan
/// boleh kirim ulang.
typedef RegisterCode = ({String email, Duration expiresIn, Duration resendIn});

RegisterCode registerCodeFromJson(Json json, {required String email}) => (
  email: _text(json['email']) ?? email,
  expiresIn: Duration(seconds: _int(json['expires_in']) ?? 900),
  resendIn: Duration(seconds: _int(json['resend_in']) ?? 60),
);

/// Token dan email dari tautan reset di email:
/// `.../reset-password/{token}?email=...`. Null bila bukan tautan itu.
({String token, String email})? resetLinkFromText(String text) {
  final uri = Uri.tryParse(text.trim());
  if (uri == null) return null;
  final segments = uri.pathSegments;
  final index = segments.indexOf('reset-password');
  if (index < 0 || index + 1 >= segments.length) return null;
  final token = segments[index + 1];
  final email = uri.queryParameters['email'];
  if (token.isEmpty || email == null || email.isEmpty) return null;
  return (token: token, email: email);
}

// ------------------------------------------------------------- Dashboard
//
// Bentuk dashboard tiket terlihat dari server pada 15-12-2026: `counts`,
// `total`, `unassigned`, `my_tasks`, `volume.{weekday, hour, daily}`,
// `loans_*`, `assets_*`, `facility_open`/`facility_new`. Mode Building &
// Facility (`mode: facility`) belum pernah terlihat, jadi nama lain tetap
// dicoba; bagian yang tidak terbaca tidak ditampilkan.

/// Tanggal `YYYY-MM-DD` untuk parameter `from`/`to` dashboard.
String dashboardDayToApi(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Jumlah dari angka, daftar (panjangnya), atau objek ber-`total`/`count`.
int? _countOf(Object? value) => switch (value) {
  final num n => n.toInt(),
  final List<dynamic> list => list.length,
  final Map<String, dynamic> map =>
    _int(map['total']) ?? _int(map['count']) ?? _int(map['value']),
  final String s => int.tryParse(s),
  _ => null,
};

/// `{kunci: angka}` atau `[{status|key|label: .., count|total|value: ..}]`.
List<(String, int)> _countEntries(Object? value) {
  if (value is Map<String, dynamic>) {
    return [
      for (final MapEntry(:key, value: count) in value.entries)
        if (_countOf(count) case final n?) (key, n),
    ];
  }
  final entries = <(String, int)>[];
  for (final item in _list(value)) {
    final key = _text(item['status'] ?? item['key'] ?? item['label']);
    final count = _countOf(item['count'] ?? item['total'] ?? item['value']);
    if (key != null && count != null) entries.add((key, count));
  }
  return entries;
}

/// Kunci tanpa terjemahan tetap ditampilkan, tidak dibuang.
String _humanKey(String key) => key.replaceAll('_', ' ');

/// Jam bisa berupa daftar 24 angka, daftar `{hour, n}`, atau objek
/// `{jam: angka}`. Bentuk lain diabaikan.
List<int> _hours(Object raw) {
  // Hari tanpa tiket: server boleh mengirim daftar kosong, grafiknya tetap nol.
  if (raw case List(isEmpty: true) || Map(isEmpty: true)) {
    return List.filled(24, 0);
  }
  if (raw is List && raw.length == 24 && raw.every((n) => n is num)) {
    return [for (final n in raw) (n as num).toInt()];
  }
  final entries = raw is Map<String, dynamic>
      ? _countEntries(raw)
      : [
          for (final item in _list(raw))
            if ((item['hour'], _countOf(item['n'] ?? item['count'])) case (
              final Object hour,
              final int n,
            ))
              ('$hour', n),
        ];
  final hours = List.filled(24, 0);
  var found = false;
  for (final (key, n) in entries) {
    final hour = int.tryParse(key);
    if (hour == null || hour < 0 || hour > 23) continue;
    hours[hour] += n;
    found = true;
  }
  return found ? hours : const [];
}

DashboardStats dashboardFromJson(Json json) {
  final data = switch (json['data']) {
    final Map<String, dynamic> inner => inner,
    _ => json,
  };
  final isFacility = data['mode'] == 'facility';

  final statusCounts = <TicketStatus, int>{};
  final rawCounts = data['counts'] ?? data['status_counts'];
  for (final (key, count) in _countEntries(rawCounts)) {
    final status = switch (key) {
      'open' => TicketStatus.open,
      'in_progress' => TicketStatus.active,
      'complete' || 'done' => TicketStatus.done,
      _ => null,
    };
    if (status != null) {
      statusCounts[status] = (statusCounts[status] ?? 0) + count;
    }
  }

  // Status yang tidak disebut server berarti nol, agar donat dan legendanya
  // tetap tampil di hari tanpa tiket.
  if (statusCounts.isNotEmpty ||
      rawCounts is List && rawCounts.isEmpty ||
      rawCounts is Map && rawCounts.isEmpty) {
    for (final status in const [
      TicketStatus.open,
      TicketStatus.active,
      TicketStatus.done,
    ]) {
      statusCounts.putIfAbsent(status, () => 0);
    }
  }

  // Server mengirim `volume: { weekday, hour, daily }`.
  final hours = switch (data['volume']) {
    {'hour': final Object raw} => _hours(raw),
    _ => const <int>[],
  };

  List<DashboardFigure> figures(List<(String, String)> keys) => [
    for (final (key, label) in keys)
      if (_countOf(data[key]) case final value?) (label: label, value: value),
  ];

  return DashboardStats(
    isFacility: isFacility,
    statusCounts: statusCounts,
    serverTotal: _int(data['total']),
    // `open_tickets` adalah daftar contoh, bukan jumlah; `unassigned` jumlahnya.
    untaken: _countOf(
      data['unassigned'] ??
          data['open_tickets'] ??
          data['open_jobs'] ??
          data['untaken'],
    ),
    myTasks: _countOf(data['my_tasks']),
    hours: hours,
    loans: [
      ...figures([
        ('loans_pending', LoanStatus.waiting.label),
        ('loans_active', LoanStatus.borrowed.label),
        ('loans_period', 'Hari ini'),
      ]),
      for (final (key, count) in _countEntries(data['loans']))
        (
          label: switch (key) {
            'pending' || 'waiting' => LoanStatus.waiting.label,
            'approved' => LoanStatus.approved.label,
            'borrowed' || 'active' => LoanStatus.borrowed.label,
            'returned' => LoanStatus.returned.label,
            'late' || 'overdue' => 'Terlambat',
            'total' => 'Total',
            final other => _humanKey(other),
          },
          value: count,
        ),
    ],
    inventory: [
      for (final (key, count) in _countEntries(
        data['inventory'] ?? data['inventory_condition'] ?? data['conditions'],
      ))
        (
          label: switch (key) {
            'total' => 'Total',
            final other =>
              FacilityCondition.values
                      .where((condition) => condition.name == other)
                      .firstOrNull
                      ?.label ??
                  _humanKey(other),
          },
          value: count,
        ),
    ],
    itAssets: figures([
      ('assets_total', 'Total'),
      ('assets_available', 'Tersedia'),
      ('assets_borrowed', 'Dipinjam'),
      ('assets_other', 'Lainnya'),
    ]),
    facilityJobs: figures([
      ('facility_open', 'Masih terbuka'),
      ('facility_new', 'Masuk hari ini'),
    ]),
  );
}

// ------------------------------------------------------------- Super Admin
//
// Pengguna memakai bentuk yang sama dengan `user` dari login. Jumlah per
// peran (`tabs`) dan jumlah di departemen belum pernah terlihat dari server.

UserRole userRoleFromApi(Object? value) => switch (value) {
  'super_admin' => UserRole.superAdmin,
  'staff' => UserRole.staff,
  _ => UserRole.requester,
};

String userRoleToApi(UserRole role) => switch (role) {
  UserRole.superAdmin => 'super_admin',
  UserRole.staff => 'staff',
  UserRole.requester => 'requester',
};

AdminUser adminUserFromJson(Json json) {
  final department = json['department'];
  final email = _text(json['email']);
  return AdminUser(
    id: _int(json['id']) ?? 0,
    name: _text(json['name']) ?? '-',
    username: _text(json['username']) ?? '-',
    email: email,
    departmentId:
        _int(json['department_id']) ??
        (department is Map ? _int(department['id']) : null),
    department: _name(department),
    role: userRoleFromApi(json['role']),
    isActive: json['is_active'] != false && json['is_active'] != 0,
    notifyRequests:
        json['notify_requests'] == true || json['notify_requests'] == 1,
  );
}

Map<String, Object?> userFilterToQuery(UserFilter filter) => {
  'q': filter.query,
  'role': filter.role == null ? null : userRoleToApi(filter.role!),
  'status': switch (filter.status) {
    UserStatusFilter.all => null,
    UserStatusFilter.active => 'active',
    UserStatusFilter.inactive => 'inactive',
  },
};

UserPage userPageFromJson(Json json) {
  final page = pageFromJson(json);
  final tabs = json['tabs'];
  return (
    rows: [for (final row in page.rows) adminUserFromJson(row)],
    hasMore: page.hasMore,
    total: _int(json['total']) ?? page.rows.length,
    roleCounts: {
      if (tabs is Map)
        for (final role in UserRole.values)
          role: ?_int(tabs[userRoleToApi(role)]),
    },
  );
}

/// Membuat pengguna: semua isian. [notify_requests] hanya berarti untuk
/// staf dan Super Admin, jadi pemohon selalu `false`.
Json userDraftToJson(UserDraft draft) => {
  'name': draft.name,
  'username': draft.username,
  'email': draft.email,
  'department_id': draft.departmentId,
  'role': userRoleToApi(draft.role),
  'password': ?draft.password,
  'is_active': draft.isActive,
  'notify_requests': draft.role.handlesTickets && draft.notifyRequests,
};

/// Mengubah pengguna: server meminta hanya isian yang berubah.
Json userChangesToJson(AdminUser user, UserDraft draft) {
  final next = userDraftToJson(draft);
  final before = userDraftToJson((
    name: user.name,
    username: user.username,
    email: user.email,
    departmentId: user.departmentId,
    role: user.role,
    password: null,
    isActive: user.isActive,
    notifyRequests: user.notifyRequests,
  ));
  return {
    for (final MapEntry(:key, :value) in next.entries)
      if (before[key] != value) key: value,
  };
}

Department departmentFromJson(Json json) => Department(
  id: _int(json['id']) ?? 0,
  name: _text(json['name']) ?? '-',
  acceptsTickets:
      json['accepts_tickets'] == true || json['accepts_tickets'] == 1,
  userCount: _int(json['users_count'] ?? json['user_count']),
  ticketCount: _int(json['tickets_count'] ?? json['ticket_count']),
);

DepartmentPage departmentPageFromJson(Json json) {
  final page = pageFromJson(json);
  return (
    rows: [for (final row in page.rows) departmentFromJson(row)],
    hasMore: page.hasMore,
    total: _int(json['total']) ?? page.rows.length,
  );
}

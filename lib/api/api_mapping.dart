import 'package:flutter/material.dart';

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
  'complete' || 'done' => TicketStatus.done,
  _ => TicketStatus.open,
};

Urgency urgencyFromApi(Object? value) => switch (value) {
  'low' => Urgency.low,
  'high' => Urgency.high,
  'urgent' => Urgency.urgent,
  'development' => Urgency.development,
  _ => Urgency.normal,
};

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
      'Lingkup': ?_text(json['scope']),
      'Skala': ?_text(json['scale']),
      'Analisis': ?_text(json['analysis']),
      'Progres': ?_text(json['progress_note']),
    },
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

/// Aktivitas tiket atau work order, urut dari yang terlama. Kejadian
/// pembuatan dilewati karena [HelpdeskTicket.history] sudah mengawalinya.
List<TicketEvent> eventsFromJson(Object? activities) {
  final events = <TicketEvent>[];
  for (final activity in _list(activities)) {
    final action = _text(activity['action']) ?? _text(activity['type']) ?? '';
    if (action == 'created') continue;
    final data = switch (activity['data'] ?? activity['meta']) {
      final Map<String, dynamic> map => map,
      _ => const <String, dynamic>{},
    };
    final to = activity['to'] ?? data['to'] ?? data['status'];
    events.add((
      title: switch (action) {
        'taken' => 'Tugas diambil',
        'joined' => 'Petugas bergabung',
        'assigned' => 'Petugas ditambahkan',
        'transferred' => 'Tugas dialihkan',
        'released' => 'Petugas melepas tugas',
        'priority' => 'Prioritas diubah: ${urgencyFromApi(to).label}',
        'status' => 'Status: ${statusFromApi(to).label}',
        'note' => 'Catatan petugas',
        'inventory' => 'Inventaris diperbarui',
        final other when other.startsWith('loan.') => 'Peminjaman diperbarui',
        _ => _text(activity['description']) ?? 'Pembaruan',
      },
      actor: _name(activity['user'] ?? activity['actor']) ?? '-',
      at: _date(activity['created_at']),
      note: _text(activity['note']) ?? _text(activity['body']),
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
Loan loanFromJson(Json json) {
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
          condition: switch (item['condition'] ??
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
    note: _text(json['note']),
    ticketId:
        _int(json['ticket_id']) ??
        (ticket is Map ? _int(ticket['id']) : null) ??
        (json['kind'] == 'loan' ? _int(json['id']) : null),
  );
}

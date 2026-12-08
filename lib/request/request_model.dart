import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../shared/design_system.dart';

class TicketAttachment {
  const TicketAttachment.asset({
    required String assetPath,
    required String description,
  }) : this._(assetPath: assetPath, description: description);

  TicketAttachment.file({required XFile file, required String description})
    : this._(file: file, description: description);

  const TicketAttachment._({
    this.assetPath,
    this.file,
    required this.description,
  });

  final String? assetPath;
  final XFile? file;
  final String description;
}

const sampleTicketAttachments = <TicketAttachment>[
  TicketAttachment.asset(
    assetPath: 'assets/images/epson.jpg',
    description: 'Tidak dapat mencetak dokumen. Mohon periksa koneksi dan kondisi tinta.',
  ),
  TicketAttachment.asset(
    assetPath: 'assets/images/hp.jpg',
    description:
        'Hasil cetak terlihat buram. Mohon periksa toner dan unit cetak.',
  ),
  TicketAttachment.asset(
    assetPath: 'assets/images/thermal.jpg',
    description:
        'Cetakan terputus-putus. Mohon periksa kertas dan kepala printer.',
  ),
];

enum TicketStatus {
  open('Terbuka', Icons.inbox_outlined, apricotInk, apricotTint),
  active(
    'Diproses',
    Icons.schedule_rounded,
    blue,
    softBlue,
  ),
  done('Selesai', Icons.check_rounded, Color(0xff166455), Color(0xffdff5ed)),
  waitingApproval(
    'Menunggu persetujuan',
    Icons.how_to_reg_outlined,
    Color(0xff5a3f99),
    Color(0xfff0eafb),
  ),
  onHold(
    'Ditunda',
    Icons.pause_circle_outline_rounded,
    Color(0xff6b5b4a),
    Color(0xfff2ede7),
  ),
  waitingConfirm(
    'Menunggu',
    Icons.fact_check_outlined,
    Color(0xff0f6377),
    Color(0xffdff3f8),
  ),
  rejected(
    'Ditolak',
    Icons.block_rounded,
    Color(0xffa63333),
    Color(0xfffdeaea),
  ),
  cancelled(
    'Dibatalkan',
    Icons.close_rounded,
    Color(0xff545f6e),
    Color(0xffedf0f4),
  );

  const TicketStatus(this.label, this.icon, this.color, this.tint);

  final String label;
  final IconData icon;
  final Color color;
  final Color tint;
}

enum Urgency {
  low('Rendah'),
  normal('Sedang'),
  high('Mendesak');

  const Urgency(this.label);

  final String label;
}

typedef TicketEvent = ({String title, String actor, DateTime at, String? note});

class HelpdeskTicket {
  const HelpdeskTicket({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.department,
    required this.assignee,
    required this.requestedBy,
    required this.createdAt,
    required this.attachments,
    this.category,
    this.location = '',
    this.urgency = Urgency.normal,
    this.details = const {},
    this.events = const [],
  });

  final int id;
  final String title;
  final String description;
  final TicketStatus status;
  final String department;
  final String assignee;
  final String requestedBy;
  final DateTime createdAt;
  final List<TicketAttachment> attachments;
  final String? category;
  final String location;
  final Urgency urgency;
  final Map<String, String> details;
  final List<TicketEvent> events;

  /// Nomor work order yang tampil di seluruh aplikasi, misalnya WO-0003.
  String get number => 'WO-${id.toString().padLeft(4, '0')}';

  /// Riwayat selalu diawali pembuatan tiket.
  List<TicketEvent> get history => [
    (title: 'Tiket dibuat', actor: requestedBy, at: createdAt, note: null),
    ...events,
  ];

  bool get isRunning => !const [
    TicketStatus.done,
    TicketStatus.rejected,
    TicketStatus.cancelled,
  ].contains(status);

  HelpdeskTicket copyWith({
    TicketStatus? status,
    String? assignee,
    List<TicketEvent>? events,
  }) => HelpdeskTicket(
    id: id,
    title: title,
    description: description,
    status: status ?? this.status,
    department: department,
    assignee: assignee ?? this.assignee,
    requestedBy: requestedBy,
    createdAt: createdAt,
    attachments: attachments,
    category: category,
    location: location,
    urgency: urgency,
    details: details,
    events: events ?? this.events,
  );
}

typedef TicketRequest = ({
  String title,
  String description,
  String department,
  String category,
  String location,
  Urgency urgency,
  Map<String, String> details,
  List<TicketAttachment> attachments,
});

const unassigned = 'Belum ditunjuk';

final sampleRequests = <HelpdeskTicket>[
  HelpdeskTicket(
    id: 3,
    title: 'Printer administrasi offline',
    description: 'Printer tidak terdeteksi oleh komputer sehingga dokumen administrasi belum dapat dicetak. Mohon periksa koneksi jaringan dan kondisi printer.',
    status: TicketStatus.active,
    department: 'Teknologi Informasi',
    assignee: 'Budi Santoso',
    requestedBy: 'Staf Helpdesk',
    createdAt: DateTime(2026, 12, 2, 9, 15),
    attachments: sampleTicketAttachments,
  ),
  HelpdeskTicket(
    id: 2,
    title: 'Pemeriksaan AC ruang tunggu',
    description: 'AC ruang tunggu tidak mengeluarkan udara dingin dan suhu ruangan terasa meningkat. Mohon periksa unit pendingin.',
    status: TicketStatus.open,
    department: 'Building & Facility',
    assignee: 'Rizky Pratama',
    requestedBy: 'Staf Helpdesk',
    createdAt: DateTime(2026, 12, 1, 14, 30),
    attachments: sampleTicketAttachments,
  ),
  HelpdeskTicket(
    id: 1,
    title: 'Penggantian keyboard',
    description: 'Beberapa tombol keyboard tidak berfungsi dan menghambat input data. Mohon periksa dan ganti jika diperlukan.',
    status: TicketStatus.done,
    department: 'Teknologi Informasi',
    assignee: 'Siti Rahma',
    requestedBy: 'Staf Helpdesk',
    createdAt: DateTime(2026, 11, 30, 8, 45),
    attachments: sampleTicketAttachments,
  ),
];

final sampleAssignments = <HelpdeskTicket>[
  HelpdeskTicket(
    id: 104,
    title: 'Siapkan akses aplikasi untuk staf baru',
    description: 'Buat akun dan atur hak akses aplikasi untuk staf baru sebelum hari pertama bekerja.',
    status: TicketStatus.active,
    department: 'Sumber Daya Manusia',
    assignee: 'Staf Helpdesk',
    requestedBy: 'Kartika Putri',
    createdAt: DateTime(2026, 12, 2, 8, 5),
    attachments: sampleTicketAttachments,
  ),
  HelpdeskTicket(
    id: 103,
    title: 'Periksa koneksi komputer ruang rapat',
    description: 'Komputer di ruang rapat kehilangan koneksi internet secara berkala. Mohon periksa jaringan dan kabel koneksi.',
    status: TicketStatus.open,
    department: 'Administrasi',
    assignee: 'Staf Helpdesk',
    requestedBy: 'Andi Wijaya',
    createdAt: DateTime(2026, 12, 1, 13, 20),
    attachments: sampleTicketAttachments,
  ),
  HelpdeskTicket(
    id: 102,
    title: 'Atur ulang printer ruang keuangan',
    description: 'Printer ruang keuangan menghasilkan halaman kosong setelah toner diganti. Mohon lakukan pemeriksaan.',
    status: TicketStatus.done,
    department: 'Keuangan',
    assignee: 'Staf Helpdesk',
    requestedBy: 'Maya Lestari',
    createdAt: DateTime(2026, 11, 30, 10, 40),
    attachments: sampleTicketAttachments,
  ),
];

String ticketDescription(HelpdeskTicket ticket) =>
    '${ticket.number}: ${ticket.title}';

String ticketCategory(HelpdeskTicket ticket) {
  final chosen = ticket.category;
  if (chosen != null) return chosen;
  final content = '${ticket.title} ${ticket.description}'.toLowerCase();
  if (content.contains('printer') ||
      content.contains('toner') ||
      content.contains('cetak')) {
    return 'Printer';
  }
  if (content.contains('jaringan') ||
      content.contains('network') ||
      content.contains('internet') ||
      content.contains('wi-fi') ||
      content.contains('wifi') ||
      content.contains('koneksi')) {
    return 'Network';
  }
  if (content.contains('komputer') ||
      content.contains('keyboard') ||
      content.contains('laptop') ||
      content.contains('pc')) {
    return 'Komputer';
  }
  if (content.contains('aplikasi') ||
      content.contains('akses') ||
      content.contains('akun')) {
    return 'Aplikasi';
  }
  if (content.startsWith('ac ') ||
      content.contains(' ac ') ||
      content.contains('pendingin')) {
    return 'Fasilitas';
  }
  return 'Lainnya';
}

/// Satu pesan chat tiket. Belum ada backend, jadi pesan hanya hidup selama
/// halaman chat terbuka.
class ChatMessage {
  const ChatMessage({
    required this.sender,
    required this.message,
    required this.time,
    this.isMine = false,
    this.isNew = false,
  });

  final String sender;
  final String message;
  final String time;
  final bool isMine;
  final bool isNew;
}

/// Percakapan contoh untuk prototipe; dapat diubah karena pesan baru
/// ditambahkan ke daftar ini.
List<ChatMessage> sampleChatMessages({
  required String me,
  required String other,
}) => [
  ChatMessage(
    sender: other,
    message:
        'Halo, saya sudah mengirimkan foto untuk tiket ini. Mohon kabari jika ada pembaruan.',
    time: '09:14',
  ),
  ChatMessage(
    sender: me,
    message:
        'Terima kasih, tiket sudah saya terima dan sedang saya tindak lanjuti.',
    time: '09:18',
    isMine: true,
  ),
  ChatMessage(
    sender: other,
    message: 'Baik, saya tunggu informasinya. Terima kasih.',
    time: '09:20',
  ),
];

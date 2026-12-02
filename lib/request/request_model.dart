import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
  open('Terbuka', Icons.inbox_outlined, Color(0xff1654b4), Color(0xffe8f2ff)),
  active(
    'Diproses',
    Icons.schedule_rounded,
    Color(0xff885517),
    Color(0xfffff2da),
  ),
  done('Selesai', Icons.check_rounded, Color(0xff166455), Color(0xffdff5ed));

  const TicketStatus(this.label, this.icon, this.color, this.tint);

  final String label;
  final IconData icon;
  final Color color;
  final Color tint;
}

typedef HelpdeskTicket = ({
  String title,
  String description,
  TicketStatus status,
  int id,
  String department,
  String assignee,
  String requestedBy,
  DateTime createdAt,
  List<TicketAttachment> attachments,
});

typedef TicketRequest = ({
  String title,
  String description,
  String department,
  String assignee,
  List<TicketAttachment> attachments,
});

final sampleRequests = <HelpdeskTicket>[
  (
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
  (
    id: 2,
    title: 'Pemeriksaan AC ruang tunggu',
    description: 'AC ruang tunggu tidak mengeluarkan udara dingin dan suhu ruangan terasa meningkat. Mohon periksa unit pendingin.',
    status: TicketStatus.open,
    department: 'Teknik & Fasilitas',
    assignee: 'Rizky Pratama',
    requestedBy: 'Staf Helpdesk',
    createdAt: DateTime(2026, 12, 1, 14, 30),
    attachments: sampleTicketAttachments,
  ),
  (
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
  (
    id: 104,
    title: 'Siapkan akses aplikasi untuk staf baru',
    description: 'Buat akun dan atur hak akses aplikasi untuk staf baru sebelum hari pertama bekerja.',
    status: TicketStatus.active,
    department: 'Sumber Daya Manusia',
    assignee: 'Staf Helpdesk',
    requestedBy: 'Nadia Putri',
    createdAt: DateTime(2026, 12, 2, 8, 5),
    attachments: sampleTicketAttachments,
  ),
  (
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
  (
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
    'WO-${ticket.id.toString().padLeft(4, '0')} · ${ticket.title}';

String ticketCategory(HelpdeskTicket ticket) {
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

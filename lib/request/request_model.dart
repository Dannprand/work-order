import 'package:flutter/material.dart';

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
});

typedef TicketRequest = ({
  String title,
  String description,
  String department,
  String assignee,
});

const sampleRequests = <HelpdeskTicket>[
  (
    id: 3,
    title: 'Printer administrasi offline',
    description:
        'Printer tidak terdeteksi oleh komputer sehingga dokumen administrasi belum dapat dicetak. Mohon periksa koneksi jaringan dan kondisi printer.',
    status: TicketStatus.active,
    department: 'Teknologi Informasi',
    assignee: 'Budi Santoso',
    requestedBy: 'Staf Helpdesk',
  ),
  (
    id: 2,
    title: 'Pemeriksaan AC ruang tunggu',
    description:
        'AC ruang tunggu tidak mengeluarkan udara dingin dan suhu ruangan terasa meningkat. Mohon periksa unit pendingin.',
    status: TicketStatus.open,
    department: 'Teknik & Fasilitas',
    assignee: 'Rizky Pratama',
    requestedBy: 'Staf Helpdesk',
  ),
  (
    id: 1,
    title: 'Penggantian keyboard',
    description:
        'Beberapa tombol keyboard tidak berfungsi dan menghambat input data. Mohon periksa dan ganti jika diperlukan.',
    status: TicketStatus.done,
    department: 'Teknologi Informasi',
    assignee: 'Siti Rahma',
    requestedBy: 'Staf Helpdesk',
  ),
];

const sampleAssignments = <HelpdeskTicket>[
  (
    id: 104,
    title: 'Siapkan akses aplikasi untuk staf baru',
    description:
        'Buat akun dan atur hak akses aplikasi untuk staf baru sebelum hari pertama bekerja.',
    status: TicketStatus.active,
    department: 'Sumber Daya Manusia',
    assignee: 'Staf Helpdesk',
    requestedBy: 'Nadia Putri',
  ),
  (
    id: 103,
    title: 'Periksa koneksi komputer ruang rapat',
    description:
        'Komputer di ruang rapat kehilangan koneksi internet secara berkala. Mohon periksa jaringan dan kabel koneksi.',
    status: TicketStatus.open,
    department: 'Administrasi',
    assignee: 'Staf Helpdesk',
    requestedBy: 'Andi Wijaya',
  ),
  (
    id: 102,
    title: 'Atur ulang printer ruang keuangan',
    description:
        'Printer ruang keuangan menghasilkan halaman kosong setelah toner diganti. Mohon lakukan pemeriksaan.',
    status: TicketStatus.done,
    department: 'Keuangan',
    assignee: 'Staf Helpdesk',
    requestedBy: 'Maya Lestari',
  ),
];

String ticketDescription(HelpdeskTicket ticket) =>
    'WO-${ticket.id.toString().padLeft(4, '0')} · ${ticket.title}';

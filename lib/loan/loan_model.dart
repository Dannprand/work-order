import 'package:flutter/material.dart';

class LoanItem {
  const LoanItem(this.name, this.unit, this.icon, this.stock, this.condition);

  final String name;
  final String unit;
  final IconData icon;
  final int stock;
  final String condition;
}

const loanItems = [
  LoanItem(
    'Laptop',
    'Teknologi Informasi',
    Icons.laptop_mac_rounded,
    4,
    'Baik, termasuk pengisi daya',
  ),
  LoanItem(
    'Proyektor',
    'Teknologi Informasi',
    Icons.videocam_outlined,
    2,
    'Baik, termasuk kabel HDMI',
  ),
  LoanItem(
    'Speaker portabel',
    'Teknologi Informasi',
    Icons.speaker_outlined,
    3,
    'Baik',
  ),
  LoanItem(
    'Kursi lipat',
    'Building & Facility',
    Icons.chair_alt_outlined,
    40,
    'Baik',
  ),
  LoanItem(
    'Meja lipat',
    'Building & Facility',
    Icons.table_restaurant_outlined,
    8,
    'Baik',
  ),
  LoanItem(
    'Tangga aluminium',
    'Building & Facility',
    Icons.stairs_outlined,
    0,
    'Sedang dipinjam semua',
  ),
];

enum LoanStatus {
  waiting('Menunggu persetujuan', Color(0xff5a3f99), Color(0xfff0eafb)),
  approved('Siap diambil', Color(0xff1654b4), Color(0xffe8f2ff)),
  borrowed('Dipinjam', Color(0xff885517), Color(0xfffff2da)),
  returned('Dikembalikan', Color(0xff166455), Color(0xffdff5ed)),
  rejected('Ditolak', Color(0xffa63333), Color(0xfffdeaea));

  const LoanStatus(this.label, this.color, this.tint);

  final String label;
  final Color color;
  final Color tint;
}

typedef LoanDraft = ({
  LoanItem item,
  int quantity,
  DateTime from,
  DateTime until,
  String purpose,
  String location,
});

class Loan {
  const Loan({
    required this.id,
    required this.item,
    required this.quantity,
    required this.from,
    required this.until,
    required this.purpose,
    required this.location,
    required this.borrower,
    required this.status,
    this.note,
  });

  final int id;
  final LoanItem item;
  final int quantity;
  final DateTime from;
  final DateTime until;
  final String purpose;
  final String location;
  final String borrower;
  final LoanStatus status;
  final String? note;

  bool get isLate =>
      status == LoanStatus.borrowed &&
      DateUtils.dateOnly(DateTime.now()).isAfter(until);

  Loan copyWith({LoanStatus? status, String? note}) => Loan(
    id: id,
    item: item,
    quantity: quantity,
    from: from,
    until: until,
    purpose: purpose,
    location: location,
    borrower: borrower,
    status: status ?? this.status,
    note: note ?? this.note,
  );
}

final sampleLoans = [
  Loan(
    id: 2,
    item: loanItems[1],
    quantity: 1,
    from: DateTime(2026, 12, 7),
    until: DateTime(2026, 12, 8),
    purpose: 'Rapat koordinasi bulanan',
    location: 'Ruang rapat lantai 3',
    borrower: 'Kartika Putri',
    status: LoanStatus.waiting,
  ),
  Loan(
    id: 1,
    item: loanItems[0],
    quantity: 1,
    from: DateTime(2026, 11, 28),
    until: DateTime(2026, 12, 1),
    purpose: 'Pelatihan staf baru',
    location: 'Ruang diklat',
    borrower: 'Staf Helpdesk',
    status: LoanStatus.borrowed,
  ),
];

const _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Tanggal dengan format yang sama seperti tiket, misalnya 07 Desember 2026.
String formatDay(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')} ${_monthNames[date.month - 1]} ${date.year}';

/// Rentang tanggal ringkas: 07–08 Desember 2026, atau
/// 28 November – 01 Desember 2026 bila beda bulan.
String formatDayRange(DateTime from, DateTime until) {
  String day(DateTime date) => date.day.toString().padLeft(2, '0');
  if (DateUtils.isSameDay(from, until)) return formatDay(from);
  if (from.year == until.year && from.month == until.month) {
    return '${day(from)}–${formatDay(until)}';
  }
  if (from.year == until.year) {
    return '${day(from)} ${_monthNames[from.month - 1]} – ${formatDay(until)}';
  }
  return '${formatDay(from)} – ${formatDay(until)}';
}

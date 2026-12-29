import 'package:flutter/material.dart';

import '../request/request_model.dart';

/// Status satu barang inventaris IT di server.
enum AssetStatus {
  available('Tersedia'),
  reserved('Dipesan'),
  borrowed('Dipinjam'),
  maintenance('Perawatan');

  const AssetStatus(this.label);

  final String label;

  /// Status tiket dengan keadaan yang sama; warnanya dipakai bersama.
  TicketStatus get _like => switch (this) {
    available => TicketStatus.done,
    reserved => TicketStatus.waitingConfirm,
    borrowed => TicketStatus.active,
    maintenance => TicketStatus.rejected,
  };

  Color get color => _like.color;
  Color get tint => _like.tint;
}

/// Satu unit barang yang bisa dipinjam, misalnya laptop dengan kode IT-010.
class LoanAsset {
  const LoanAsset({
    required this.id,
    required this.code,
    required this.name,
    this.serial,
    this.location,
    this.status = AssetStatus.available,
    this.borrower,
  });

  final int id;
  final String code;
  final String name;
  final String? serial;
  final String? location;
  final AssetStatus status;

  /// Peminjam saat ini; hanya dikirim server kepada staf IT.
  final String? borrower;

  IconData get icon => assetIcon(name);
}

/// Ikon ditebak dari nama barang; server tidak mengirim jenis atau ikon.
/// Hanya untuk tampilan, tidak dipakai untuk menghitung atau mengelompokkan.
const _assetIcons = [
  (['laptop', 'notebook'], Icons.laptop_mac_rounded),
  (['proyektor', 'projector'], Icons.videocam_outlined),
  (['speaker', 'mic'], Icons.speaker_outlined),
  (['kabel', 'hdmi'], Icons.cable_rounded),
  (['kamera', 'camera'], Icons.photo_camera_outlined),
];

IconData assetIcon(String name) {
  final lower = name.toLowerCase();
  for (final (words, icon) in _assetIcons) {
    if (words.any(lower.contains)) return icon;
  }
  return Icons.devices_other_outlined;
}

enum LoanStatus {
  // Menunggu persetujuan; dipendekkan agar muat di kartu dan chip.
  waiting('Menunggu'),
  approved('Siap diambil'),
  borrowed('Dipinjam'),
  returned('Dikembalikan'),
  rejected('Ditolak'),
  cancelled('Dibatalkan');

  const LoanStatus(this.label);

  final String label;

  /// Status tiket dengan keadaan yang sama; warnanya dipakai bersama:
  /// baru diajukan = Terbuka, menunggu diambil = Menunggu, sedang dipinjam =
  /// Diproses, sudah kembali = Selesai.
  TicketStatus get _like => switch (this) {
    waiting => TicketStatus.open,
    approved => TicketStatus.waitingConfirm,
    borrowed => TicketStatus.active,
    returned => TicketStatus.done,
    rejected => TicketStatus.rejected,
    cancelled => TicketStatus.cancelled,
  };

  Color get color => _like.color;
  Color get tint => _like.tint;

  /// Masih berjalan: belum dikembalikan, ditolak, atau dibatalkan.
  bool get isOpen => this == waiting || this == approved || this == borrowed;
}

/// Kondisi barang saat dikembalikan.
enum LoanCondition {
  good('Baik'),
  damaged('Rusak');

  const LoanCondition(this.label);

  final String label;
}

/// Satu barang di dalam peminjaman, dengan kondisinya bila sudah kembali.
typedef LoanLine = ({LoanAsset asset, LoanCondition? condition});

class Loan {
  const Loan({
    required this.id,
    required this.status,
    required this.borrowerId,
    required this.borrower,
    required this.items,
    required this.purpose,
    required this.createdAt,
    this.number,
    this.borrowerUnit,
    this.borrowedAt,
    this.returnedAt,
    this.until,
    this.note,
    this.ticketId,
    this.handoverPhoto,
  });

  final int id;
  final String? number;
  final LoanStatus status;
  final int borrowerId;
  final String borrower;
  final String? borrowerUnit;
  final List<LoanLine> items;
  final String purpose;
  final DateTime createdAt;
  final DateTime? borrowedAt;
  final DateTime? returnedAt;

  /// Batas kembali; kosong bila server tidak menetapkannya.
  final DateTime? until;
  final String? note;

  /// Tiket `kind = loan` yang dibuat server, untuk percakapan.
  final int? ticketId;

  /// Foto peminjam saat menerima barang; kosong sebelum diserahkan.
  final TicketAttachment? handoverPhoto;

  String get title => items.isEmpty
      ? 'Peminjaman'
      : items.map((line) => line.asset.name).join(', ');

  IconData get icon =>
      items.isEmpty ? Icons.inventory_2_outlined : items.first.asset.icon;

  bool get isLate =>
      status == LoanStatus.borrowed &&
      until != null &&
      DateUtils.dateOnly(DateTime.now()).isAfter(until!);
}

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

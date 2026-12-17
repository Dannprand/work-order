import 'package:flutter/material.dart';

import '../shared/design_system.dart';

/// Status satu barang inventaris IT di server.
enum AssetStatus {
  available('Tersedia', success, successTint),
  reserved('Dipesan', accentBlue, softBlue),
  borrowed('Dipinjam', apricotInk, apricotTint),
  maintenance('Perawatan', danger, dangerTint);

  const AssetStatus(this.label, this.color, this.tint);

  final String label;
  final Color color;
  final Color tint;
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

/// Jenis barang ditebak dari namanya; server tidak mengirim jenis atau ikon.
const _assetKinds = [
  (['laptop', 'notebook'], 'Laptop', Icons.laptop_mac_rounded),
  (['proyektor', 'projector'], 'Proyektor', Icons.videocam_outlined),
  (['speaker', 'mic'], 'Audio', Icons.speaker_outlined),
  (['kabel', 'hdmi'], 'Kabel', Icons.cable_rounded),
  (['kamera', 'camera'], 'Kamera', Icons.photo_camera_outlined),
];

(List<String>, String, IconData) _assetKindOf(String name) {
  final lower = name.toLowerCase();
  return _assetKinds.firstWhere(
    (kind) => kind.$1.any(lower.contains),
    orElse: () => (const [], 'Lainnya', Icons.devices_other_outlined),
  );
}

String assetKind(String name) => _assetKindOf(name).$2;

IconData assetIcon(String name) => _assetKindOf(name).$3;

enum LoanStatus {
  waiting('Menunggu persetujuan', Color(0xff5a3f99), Color(0xfff0eafb)),
  approved('Siap diambil', Color(0xff1654b4), Color(0xffe8f2ff)),
  borrowed('Dipinjam', Color(0xff885517), Color(0xfffff2da)),
  returned('Dikembalikan', success, successTint),
  rejected('Ditolak', Color(0xffa63333), Color(0xfffdeaea)),
  cancelled('Dibatalkan', muted, paperRaised);

  const LoanStatus(this.label, this.color, this.tint);

  final String label;
  final Color color;
  final Color tint;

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

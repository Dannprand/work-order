import 'package:flutter/material.dart';

import '../shared/design_system.dart';

/// Perusahaan pemilik pencatatan inventaris.
const facilityCompanies = ['CLM', 'CCCC', 'IVF'];

enum FacilityOwnership {
  hospital('Milik rumah sakit'),
  kso('KSO'),
  rental('Sewa'),
  doctor('Milik dokter');

  const FacilityOwnership(this.label);

  final String label;
}

enum FacilityCondition {
  good('Baik'),
  damaged('Rusak'),
  disposed('Dihapuskan');

  const FacilityCondition(this.label);

  final String label;
  Color get color => switch (this) {
    good => success,
    damaged => danger,
    disposed => muted,
  };
  Color get tint => switch (this) {
    good => successTint,
    damaged => dangerTint,
    disposed => paperRaised,
  };
}

/// Urutan daftar yang didukung server.
enum FacilitySort {
  inventoryNo('No. inventaris'),
  name('Nama'),
  newest('Terbaru ditambahkan'),
  updated('Terakhir diubah'),
  year('Tahun pengadaan');

  const FacilitySort(this.label);

  final String label;

  String get apiValue => switch (this) {
    FacilitySort.inventoryNo => 'inventory_no',
    FacilitySort.name => 'name',
    FacilitySort.newest => 'newest',
    FacilitySort.updated => 'updated',
    FacilitySort.year => 'year',
  };
}

/// Satu barang inventaris Building & Facility, misalnya AC di ruang rapat.
/// Juga dipakai sebagai isian formulir tambah dan ubah ([id] null).
class FacilityAsset {
  const FacilityAsset({
    this.id,
    required this.inventoryNo,
    required this.name,
    this.brand,
    this.model,
    this.serialNumber,
    required this.company,
    this.division,
    this.location,
    this.floor,
    this.procurementYear,
    this.divisionItemNo,
    required this.ownership,
    required this.condition,
    this.notes,
  });

  final int? id;
  final String inventoryNo;
  final String name;
  final String? brand;
  final String? model;
  final String? serialNumber;
  final String company;
  final String? division;
  final String? location;
  final String? floor;
  final int? procurementYear;
  final String? divisionItemNo;
  final FacilityOwnership ownership;
  final FacilityCondition condition;
  final String? notes;

  /// Merek dan model dalam satu teks, misalnya "Panasonic CS-PN12".
  String? get brandModel {
    final parts = [?brand, ?model];
    return parts.isEmpty ? null : parts.join(' ');
  }

  /// Lokasi dan lantai, misalnya "Meeting Room A · Lantai 3".
  String? get place {
    final parts = [?location, if (floor != null) 'Lantai $floor'];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// Filter daftar inventaris; null berarti semua.
class FacilityFilter {
  const FacilityFilter({
    this.condition,
    this.company,
    this.ownership,
    this.division,
    this.floor,
    this.sort = FacilitySort.inventoryNo,
  });

  final FacilityCondition? condition;
  final String? company;
  final FacilityOwnership? ownership;
  final String? division;
  final String? floor;
  final FacilitySort sort;

  /// Jumlah filter aktif, untuk lencana tombol filter.
  int get activeCount => [
    condition,
    company,
    ownership,
    division,
    floor,
  ].where((value) => value != null).length;
}

/// Satu halaman hasil daftar inventaris.
typedef FacilityAssetPage = ({
  List<FacilityAsset> rows,
  bool hasMore,
  int total,
  Map<FacilityCondition, int> counts,
  List<String> divisions,
  List<String> floors,
});

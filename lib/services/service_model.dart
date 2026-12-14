import 'package:flutter/material.dart';

import '../shared/design_system.dart';

/// Isian tambahan satu kategori dari `/metadata`. Tanpa [options] berarti
/// teks bebas.
class ServiceField {
  const ServiceField({
    required this.id,
    required this.label,
    this.options = const [],
    this.required = false,
  });

  final String id;
  final String label;
  final List<String> options;
  final bool required;
}

/// Satu kategori layanan. Laporan Building & Facility tidak punya kategori;
/// ia dikirim sebagai work order ([isFacility]).
class HelpService {
  const HelpService({
    required this.id,
    required this.name,
    required this.icon,
    this.description = '',
    this.fields = const [],
    this.isLoan = false,
    this.isFacility = false,
  });

  final int id;
  final String name;
  final String description;
  final IconData icon;
  final List<ServiceField> fields;
  final bool isLoan;
  final bool isFacility;
}

class ServiceUnit {
  const ServiceUnit({
    required this.id,
    required this.name,
    required this.icon,
    required this.services,
    this.isFacility = false,
  });

  final int id;
  final String name;
  final IconData icon;
  final List<HelpService> services;
  final bool isFacility;
}

/// Warna penanda unit agar unit di Beranda dan katalog mudah dibedakan.
/// Bukan warna status.
Color unitColor(ServiceUnit unit) => unit.isFacility ? success : blue;

import 'package:flutter/material.dart';

import '../shared/design_system.dart';

/// Isian tambahan khusus satu layanan. Tanpa [options] berarti teks bebas.
class ServiceField {
  const ServiceField(this.label, [this.options = const []]);

  final String label;
  final List<String> options;
}

class HelpService {
  const HelpService(
    this.name,
    this.description,
    this.icon, {
    this.fields = const [],
    this.isLoan = false,
  });

  final String name;
  final String description;
  final IconData icon;
  final List<ServiceField> fields;
  final bool isLoan;
}

class ServiceUnit {
  const ServiceUnit(this.name, this.icon, this.services);

  final String name;
  final IconData icon;
  final List<HelpService> services;
}

/// Menambah unit atau layanan baru cukup dengan menambah data di sini.
const serviceUnits = [
  ServiceUnit('Teknologi Informasi', Icons.computer_rounded, [
    HelpService(
      'Komputer dan printer',
      'Komputer mati, printer gagal mencetak',
      Icons.print_outlined,
      fields: [ServiceField('Nomor aset (bila ada)')],
    ),
    HelpService(
      'Jaringan dan internet',
      'Koneksi putus atau lambat',
      Icons.wifi_rounded,
    ),
    HelpService(
      'Maintenance aplikasi',
      'Error atau data tidak sesuai',
      Icons.bug_report_outlined,
      fields: [
        ServiceField('Nama aplikasi'),
        ServiceField('Dampak', ['Satu pengguna', 'Satu unit', 'Semua unit']),
      ],
    ),
    HelpService(
      'Akun dan hak akses',
      'Akun baru, lupa sandi, tambah akses',
      Icons.key_outlined,
      fields: [
        ServiceField('Jenis permintaan', [
          'Akun baru',
          'Atur ulang sandi',
          'Ubah hak akses',
        ]),
        ServiceField('Nama pengguna akun'),
      ],
    ),
    HelpService(
      'Permintaan fitur aplikasi',
      'Usulan fitur atau perubahan',
      Icons.lightbulb_outline_rounded,
      fields: [ServiceField('Nama aplikasi')],
    ),
    HelpService(
      'Pinjam perangkat IT',
      'Laptop, proyektor, speaker',
      Icons.devices_other_rounded,
      isLoan: true,
    ),
  ]),
  ServiceUnit('Building & Facility', Icons.apartment_rounded, [
    HelpService('AC', 'Tidak dingin, bocor, berisik', Icons.ac_unit_rounded),
    HelpService(
      'Listrik dan lampu',
      'Lampu mati, stop kontak bermasalah',
      Icons.electrical_services_rounded,
    ),
    HelpService(
      'Air dan saluran',
      'Keran bocor, saluran mampet',
      Icons.water_drop_outlined,
    ),
    HelpService(
      'Pintu, plafon, bangunan',
      'Kerusakan bagian gedung',
      Icons.door_front_door_outlined,
    ),
    HelpService(
      'Kerusakan furnitur atau barang',
      'Kursi, meja, lemari',
      Icons.chair_outlined,
      fields: [ServiceField('Nama barang')],
    ),
    HelpService(
      'Pinjam barang dan perlengkapan',
      'Kursi, meja, tangga',
      Icons.inventory_2_outlined,
      isLoan: true,
    ),
  ]),
];

const buildings = ['Gedung utama', 'Gedung rawat inap', 'Gedung penunjang'];

/// Warna penanda unit, bergantian agar unit yang bersebelahan mudah
/// dibedakan di Beranda dan katalog layanan. Bukan warna status.
Color unitColor(ServiceUnit unit) =>
    serviceUnits.indexOf(unit).isEven ? blue : success;

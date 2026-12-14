import 'package:flutter/material.dart';

enum ProfileAttribute {
  name('Nama lengkap', Icons.person_outline),
  email('Email profil', Icons.mail_outline),
  unit('Unit kerja', Icons.apartment_rounded),
  role('Jabatan', Icons.badge_outlined);

  const ProfileAttribute(this.label, this.icon);

  final String label;
  final IconData icon;

  /// Nama, unit dan jabatan dikelola server; hanya email yang bisa diubah.
  bool get isLocked => this != email;
}

String? validateEmail(String? input) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(input?.trim() ?? '')
    ? null
    : 'Masukkan alamat email yang valid.';

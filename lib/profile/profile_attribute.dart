import 'package:flutter/material.dart';

enum ProfileAttribute {
  name('Nama lengkap', Icons.person_outline),
  email('Email profil', Icons.mail_outline, TextInputType.emailAddress),
  phone('Nomor telepon', Icons.phone_outlined, TextInputType.phone),
  unit('Unit kerja', Icons.apartment_rounded),
  role('Jabatan', Icons.badge_outlined);

  const ProfileAttribute(
    this.label,
    this.icon, [
    this.keyboard = TextInputType.text,
  ]);

  final String label;
  final IconData icon;
  final TextInputType keyboard;

  bool get isLocked => this == unit || this == role;

  String? validate(String? input) {
    final value = input?.trim() ?? '';
    return switch (this) {
      name when value.isEmpty => 'Masukkan nama lengkap.',
      email when !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value) =>
        'Masukkan alamat email yang valid.',
      phone
          when value.isNotEmpty &&
              !RegExp(r'^\+?[\d ()-]*\d[\d ()-]*$').hasMatch(value) =>
        'Masukkan nomor telepon yang valid.',
      _ => null,
    };
  }
}

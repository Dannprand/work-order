import 'package:flutter/material.dart';

/// Satu sumber token visual Ciputra Hospital Helpdesk.
///
/// Nilai mengikuti "Ciputra Helpdesk Flutter Design System" pada skill
/// `mobile-app-design-standards`. File lain cukup memakai konstanta di sini,
/// jangan menulis ulang warna atau ukuran mentah.

// ---------------------------------------------------------------------------
// Warna
// ---------------------------------------------------------------------------

/// Teks utama.
const ink = Color(0xff152c4a);

/// Teks pendukung (kontras 6.2:1 pada putih).
const muted = Color(0xff4c6380);

/// Biru utama aplikasi dan navigasi.
const blue = Color(0xff135dca);

/// Aksen halaman tiket dan aksi utama tiket.
const accentBlue = Color(0xff2f70b6);

/// Aksen tugas yang ditugaskan kepada saya.
const navy = Color(0xff103469);

/// Latar lembut (scaffold).
const mist = Color(0xffeff5fb);

/// Garis tipis kartu, pemisah, dan bingkai isian.
const ticketLine = Color(0xffdeebf8);

/// Isian formulir.
const fieldFill = Color(0xfffbfdff);

/// Permukaan biru muda untuk ikon dan pilihan aktif.
const softBlue = Color(0xffe8f2ff);

/// Aksi berisiko (tolak, batalkan, keluar).
const danger = Color(0xffa63333);
const dangerTint = Color(0xfffdeaea);

/// Kondisi berhasil atau tersedia.
const success = Color(0xff166455);
const successTint = Color(0xffdff5ed);

/// Titik notifikasi belum dibaca.
const unreadDot = Color(0xffe5484d);

// ---------------------------------------------------------------------------
// Tata letak dan bentuk
// ---------------------------------------------------------------------------

/// Jarak tepi halaman.
const pageInset = 22.0;

/// Lebar maksimum isi halaman.
const pageMaxWidth = 560.0;

abstract final class AppRadius {
  /// Kartu isi biasa.
  static const card = 18.0;

  /// Kartu ringkasan yang menonjol.
  static const overview = 22.0;

  /// Kartu ringkas di Beranda dan baris daftar.
  static const compact = 16.0;

  /// Isian formulir dan tombol.
  static const field = 14.0;

  /// Sudut atas lembar bawah.
  static const sheet = 24.0;
}

// ---------------------------------------------------------------------------
// Tipografi (Plus Jakarta Sans dari tema global)
// ---------------------------------------------------------------------------

abstract final class AppText {
  /// Judul halaman pada header bersama.
  static const pageTitle = TextStyle(
    color: ink,
    fontSize: 19,
    height: 1.16,
    fontWeight: FontWeight.w800,
  );

  /// Pembuka halaman atau formulir.
  static const intro = TextStyle(
    color: ink,
    fontSize: 18,
    height: 1.25,
    fontWeight: FontWeight.w800,
  );

  /// Judul bagian.
  static const section = TextStyle(
    color: ink,
    fontSize: 14,
    height: 1.3,
    fontWeight: FontWeight.w800,
  );

  /// Judul kartu.
  static const cardTitle = TextStyle(
    color: ink,
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w700,
  );

  /// Isi bacaan panjang, misalnya deskripsi keluhan.
  static const body = TextStyle(color: ink, fontSize: 14, height: 1.55);

  /// Isi ringkas di dalam kartu.
  static const bodySmall = TextStyle(color: ink, fontSize: 13, height: 1.45);

  /// Keterangan pendukung.
  static const meta = TextStyle(color: muted, fontSize: 12, height: 1.4);

  /// Label kecil, tanggal, dan nomor. Batas bawah ukuran teks aplikasi.
  static const caption = TextStyle(color: muted, fontSize: 11, height: 1.35);

  /// Label tombol ringkas dan aksi teks.
  static const action = TextStyle(fontSize: 13, fontWeight: FontWeight.w700);

  /// Isi chip status.
  static const chip = TextStyle(fontSize: 11, fontWeight: FontWeight.w700);

  /// Isi kolom formulir.
  static const field = TextStyle(color: ink, fontSize: 14);
}

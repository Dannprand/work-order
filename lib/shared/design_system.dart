import 'package:flutter/material.dart';

/// Satu sumber token visual Ciputra Hospital Helpdesk.
///
/// Nilai mengikuti tema Dusk versi terang di `DESIGN.md`. File lain cukup
/// memakai konstanta di sini, jangan menulis ulang warna atau ukuran mentah.

// ---------------------------------------------------------------------------
// Warna
// ---------------------------------------------------------------------------

/// Teks utama (Dusk `well-ink`).
const ink = Color(0xff151820);

/// Teks pendukung abu-abu dingin.
const muted = Color(0xff545b69);

/// Biru periwinkle dalam: satu aksi utama per layar, navigasi aktif, fokus
/// (Dusk `accent-deep`, kontras 7.0:1 pada `mist`).
const blue = Color(0xff3e4999);

/// Aksi tiket memakai sinyal yang sama.
const accentBlue = blue;

/// Konteks tugas yang ditugaskan kepada saya: biru yang lebih dalam.
const navy = Color(0xff2c337b);

/// Latar halaman: abu-abu kebiruan pucat (seperti Affirm), selaras dengan
/// biru utama; kartu putih berdiri di atasnya tanpa garis.
const mist = Color(0xfff1f3f7);

/// Latar tingkat dua: baki segmented control dan isian.
const paperRaised = Color(0xffe6e9f0);

/// Pemisah baris dan bingkai tipis (Dusk `well-rule`).
const ticketLine = Color(0xffdce0e8);

/// Muka kartu dan tombol sekunder (Dusk `card`).
const fieldFill = Color(0xffffffff);

/// Basuhan periwinkle untuk pilihan aktif (Dusk `accent-soft`).
const softBlue = Color(0xffd9e0fb);

/// Tombol nonaktif dan baki yang lebih dalam.
const paperSunken = Color(0xffdde1e9);

/// Garis yang lebih tegas: pegangan lembar bawah, border tombol sekunder.
const ruleStrong = Color(0xffbfc6d1);

/// Sinyal kedua Dusk: apricot untuk yang terbuka atau menunggu. Teks memakai
/// `apricotInk` (5.7:1 pada kartu); `apricot` hanya di atas slate.
const apricot = Color(0xfff4ba87);
const apricotInk = Color(0xff985521);
const apricotTint = Color(0xfffcecd9);

/// Aksi berisiko (tolak, batalkan, keluar).
const danger = Color(0xffa63333);
const dangerTint = Color(0xfffdeaea);

/// Kondisi berhasil atau tersedia.
const success = Color(0xff166455);
const successTint = Color(0xffdff5ed);

/// Titik notifikasi belum dibaca.
const unreadDot = Color(0xffe5484d);

/// Bintang penilaian (kontras 3.6:1 sebagai grafik).
const ratingStar = Color(0xffb57c0f);

// ---------------------------------------------------------------------------
// Slate: satu-satunya permukaan gelap, paling banyak satu per layar
// ---------------------------------------------------------------------------

/// Panel gelap: ringkasan Beranda dan slip detail tiket (Dusk `paper`).
const slate = Color(0xff151820);

/// Bagian terangkat di atas slate.
const slateRaised = Color(0xff1f2330);

/// Teks utama di atas slate.
const slateInk = Color(0xfff4f1ed);

/// Teks pendukung di atas slate (kontras 7.1:1).
const slateMuted = Color(0xff999fa9);

/// Periwinkle terang: sinyal biru di atas slate (9.1:1).
const slateSignal = Color(0xffa0b0f4);

/// Lapisan penghalang layar saat memproses (`mist`, nyaris pekat).
const processingScrim = Color(0xeaf1f3f7);

// ---------------------------------------------------------------------------
// Tata letak dan bentuk
// ---------------------------------------------------------------------------

/// Jarak tepi halaman.
const pageInset = 22.0;

/// Lebar maksimum isi halaman.
const pageMaxWidth = 560.0;

/// Dusk memakai sudut lembut: kartu 18, bagian dalam 10, tombol pil.
abstract final class AppRadius {
  /// Kartu isi biasa.
  static const card = 18.0;

  /// Kartu ringkasan yang menonjol.
  static const overview = 18.0;

  /// Kartu ringkas di Beranda dan baris daftar.
  static const compact = 14.0;

  /// Isian formulir, chip, dan kotak di dalam kartu.
  static const field = 10.0;

  /// Sudut atas lembar bawah.
  static const sheet = 20.0;
}

/// Sudut panel yang tidak memakai `cardSurface`.
abstract final class AppCorner {
  /// Panel dan dialog.
  static const large = 18.0;

  /// Kotak di dalam panel, chip, dan label.
  static const small = 10.0;

  /// Batang tipis seperti bilah sebaran.
  static const corner = 4.0;
}

// ---------------------------------------------------------------------------
// Tipografi
// ---------------------------------------------------------------------------

/// Satu keluarga untuk judul dan isi: Poppins (pilihan pemilik produk),
/// geometris dan jelas di ukuran kecil, tegas di judul pada bobot 600.
const appFont = 'Poppins';

/// Nilai mesin seperti nomor WO: setiap karakter mudah dibedakan (0/O, 1/l).
/// Tidak dipakai untuk judul atau label.
const monoFont = 'JetBrains Mono';

abstract final class AppText {
  /// Judul halaman pada header bersama.
  static const pageTitle = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 19,
    height: 1.16,
    // Tracking -0.015em: Poppins lebar, judul dirapatkan sedikit.
    letterSpacing: -0.29,
    fontWeight: FontWeight.w600,
  );

  /// Pembuka halaman atau formulir.
  static const intro = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 18,
    height: 1.25,
    // Tracking -0.015em: Poppins lebar, judul dirapatkan sedikit.
    letterSpacing: -0.27,
    fontWeight: FontWeight.w600,
  );

  /// Judul bagian.
  static const section = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 14,
    height: 1.3,
    // Tracking -0.015em: Poppins lebar, judul dirapatkan sedikit.
    letterSpacing: -0.21,
    fontWeight: FontWeight.w600,
  );

  /// Judul kartu.
  static const cardTitle = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 15,
    height: 1.3,
    // Tracking -0.015em: Poppins lebar, judul dirapatkan sedikit.
    letterSpacing: -0.23,
    fontWeight: FontWeight.w500,
  );

  /// Isi bacaan panjang, misalnya deskripsi keluhan.
  static const body = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 14,
    height: 1.55,
  );

  /// Isi ringkas di dalam kartu.
  static const bodySmall = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 13,
    height: 1.45,
  );

  /// Keterangan pendukung.
  static const meta = TextStyle(
    fontFamily: appFont,
    color: muted,
    fontSize: 12,
    height: 1.4,
  );

  /// Label kecil, tanggal, dan nomor. Batas bawah ukuran teks aplikasi.
  static const caption = TextStyle(
    fontFamily: appFont,
    color: muted,
    fontSize: 11,
    height: 1.35,
  );

  /// Label tombol ringkas dan aksi teks.
  static const action = TextStyle(
    fontFamily: appFont,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  /// Isi chip status.
  static const chip = TextStyle(
    fontFamily: appFont,
    fontSize: 11,
    fontWeight: FontWeight.w500,
  );

  /// Angka ringkasan yang menjadi fokus layar, misalnya total tugas.
  static const figure = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 32,
    height: 1,
    letterSpacing: -0.48,
    fontWeight: FontWeight.w600,
  );

  /// Angka pendamping, misalnya jumlah per status.
  static const count = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 18,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );

  /// Label kecil di atas daftar atau angka.
  static const label = TextStyle(
    fontFamily: appFont,
    color: muted,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  /// Nomor WO dan kode lain yang dibaca karakter per karakter.
  static const code = TextStyle(
    fontFamily: monoFont,
    color: ink,
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );

  /// Isi kolom formulir.
  static const field = TextStyle(fontFamily: appFont, color: ink, fontSize: 14);
}

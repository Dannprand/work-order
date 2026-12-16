import 'package:flutter/material.dart';

/// Satu sumber token visual Ciputra Hospital Helpdesk.
///
/// Nilai mengikuti `DESIGN.md`: struktur tema Dusk versi terang dengan palet
/// biru langit dari ilustrasi gedung Ciputra Hospital Surabaya (hue 205-211).
/// File lain cukup memakai konstanta di sini, jangan menulis ulang warna atau
/// ukuran mentah.

// ---------------------------------------------------------------------------
// Warna
// ---------------------------------------------------------------------------

/// Teks utama: biru-hitam fasad kaca gedung.
const ink = Color(0xff13202c);

/// Teks pendukung abu-abu kebiruan (6.2:1 pada `mist`).
const muted = Color(0xff4d5c6a);

/// Biru langit yang didalamkan: satu aksi utama per layar, navigasi aktif,
/// fokus (6.1:1 pada `mist`, teks putih 6.8:1).
const blue = Color(0xff1f5f8f);

/// Aksi tiket memakai sinyal yang sama.
const accentBlue = blue;

/// Konteks tugas yang ditugaskan kepada saya: biru fasad yang lebih dalam.
const navy = Color(0xff173452);

/// Langit pucat: latar sekunder (penanda peran, gelembung, baki ringan).
const mist = Color(0xffeef3f7);

/// Latar isi halaman di bawah header biru dan lembar form akun: putih.
/// Kartu di atasnya dipisahkan garis `ticketLine`.
const pageSurface = Color(0xffffffff);

/// Latar tingkat dua: baki segmented control dan isian.
const paperRaised = Color(0xffe1e9f0);

/// Pemisah baris dan bingkai tipis.
const ticketLine = Color(0xffd8e1e9);

/// Muka kartu dan tombol sekunder (Dusk `card`).
const fieldFill = Color(0xffffffff);

/// Basuhan biru langit untuk pilihan aktif.
const softBlue = Color(0xffd4e6f2);

/// Tombol nonaktif dan baki yang lebih dalam.
const paperSunken = Color(0xffd6e0e9);

/// Garis yang lebih tegas: pegangan lembar bawah, border tombol sekunder.
const ruleStrong = Color(0xffb7c5d1);

/// Sinyal kedua: apricot, cahaya senja di ilustrasi gedung, untuk yang
/// terbuka atau menunggu. Teks memakai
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

/// Warna baris paling atas dan paling bawah ilustrasi gedung, kiri ke kanan.
/// Menyambung gambar yang ditampilkan utuh di layar akun tanpa garis batas.
const heroSky = [
  Color(0xff94b2ca),
  Color(0xff83abc5),
  Color(0xff7ca3c0),
  Color(0xff739ab9),
  Color(0xff7192b1),
  Color(0xff5f85aa),
  Color(0xff597ca2),
  Color(0xff557397),
  Color(0xff5b7492),
];
const heroGround = [Color(0xff96855a), Color(0xff8b7e16)];

// ---------------------------------------------------------------------------
// Slate: satu-satunya permukaan gelap, paling banyak satu per layar
// ---------------------------------------------------------------------------

/// Panel gelap (penampil foto): biru-hitam fasad.
const slate = Color(0xff13202c);

/// Bagian terangkat di atas slate.
const slateRaised = Color(0xff1d2d3c);

/// Teks utama di atas slate.
const slateInk = Color(0xfff4f1ed);

/// Teks pendukung di atas slate (kontras 6.8:1).
const slateMuted = Color(0xff9aa8b5);

/// Biru langit terang: sinyal biru di atas slate (9.3:1).
const slateSignal = Color(0xff9cc8e6);

/// Lapisan penghalang layar saat memproses (`pageSurface`, nyaris pekat).
const processingScrim = Color(0xeaffffff);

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

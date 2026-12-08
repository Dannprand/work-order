import 'package:flutter/material.dart';

/// Satu sumber token visual Ciputra Hospital Helpdesk.
///
/// Nilai mengikuti tema Cobalt di `DESIGN.md`. File lain cukup memakai
/// konstanta di sini, jangan menulis ulang warna atau ukuran mentah.

// ---------------------------------------------------------------------------
// Warna
// ---------------------------------------------------------------------------

/// Teks utama (Cobalt `ink`).
const ink = Color(0xff111825);

/// Teks pendukung (Cobalt `muted`, kontras 5.8:1 pada `mist`).
const muted = Color(0xff5d646e);

/// Sinyal cobalt: satu aksi utama per layar, navigasi aktif, fokus.
const blue = Color(0xff0462d3);

/// Aksi tiket memakai sinyal yang sama; Cobalt hanya punya satu aksen.
const accentBlue = blue;

/// Konteks tugas yang ditugaskan kepada saya (Cobalt `accentDeep`).
const navy = Color(0xff0040bb);

/// Kertas halaman dan scaffold (Cobalt `paper`).
const mist = Color(0xfff8fbfe);

/// Kertas tingkat dua untuk ujung gradasi latar (Cobalt `paper2`).
const paperRaised = Color(0xffeff3f8);

/// Hairline kartu, pemisah, dan bingkai isian (Cobalt `rule`).
const ticketLine = Color(0xffdadee4);

/// Isian formulir dan muka tombol sekunder (Cobalt `keyFace`).
const fieldFill = Color(0xfffcfdff);

/// Basuhan cobalt untuk ikon dan pilihan aktif (Cobalt `accentWash`).
const softBlue = Color(0xffe3f0ff);

/// Kertas cekung untuk tombol nonaktif dan baki pilihan (Cobalt `paper3`).
const paperSunken = Color(0xffe3e8ef);

/// Garis yang lebih tegas: pegangan lembar bawah (Cobalt `rule2`).
const ruleStrong = Color(0xffc2c8cf);

/// Tepi bawah tombol sekunder (Cobalt `keyEdge`).
const keyEdge = Color(0xffb7bec8);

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
// Grafit: satu-satunya permukaan gelap, paling banyak satu per layar
// ---------------------------------------------------------------------------

/// Panel gelap, misalnya slip detail tiket (Cobalt `graphite`).
const graphite = Color(0xff121823);

/// Baris terpilih di atas grafit (Cobalt `graphite2`).
const graphiteRaised = Color(0xff1e2532);

/// Teks utama di atas grafit (kontras 14.4:1).
const graphiteInk = Color(0xffe3e8ee);

/// Teks pendukung di atas grafit (kontras 6.4:1).
const graphiteMuted = Color(0xff939ca9);

/// Lapisan penghalang layar saat memproses (kertas Cobalt, nyaris pekat).
const processingScrim = Color(0xeaf8fbfe);

// ---------------------------------------------------------------------------
// Tata letak dan bentuk
// ---------------------------------------------------------------------------

/// Jarak tepi halaman.
const pageInset = 22.0;

/// Lebar maksimum isi halaman.
const pageMaxWidth = 560.0;

/// Cobalt memakai sudut kecil yang presisi; hierarki datang dari kertas dan
/// hairline, bukan dari radius besar.
abstract final class AppRadius {
  /// Kartu isi biasa.
  static const card = 8.0;

  /// Kartu ringkasan yang menonjol.
  static const overview = 8.0;

  /// Kartu ringkas di Beranda dan baris daftar.
  static const compact = 8.0;

  /// Isian formulir dan tombol.
  static const field = 6.0;

  /// Sudut atas lembar bawah; lebih besar agar tepi lembar tetap terbaca.
  static const sheet = 16.0;
}

/// Potongan sudut Cobalt: dua sudut berseberangan dipotong, dua lainnya kecil.
abstract final class AppCut {
  /// Kartu dan panel.
  static const large = 16.0;

  /// Bagian kecil seperti label.
  static const small = 8.0;

  /// Dua sudut yang tidak dipotong.
  static const corner = 4.0;
}

// ---------------------------------------------------------------------------
// Tipografi
// ---------------------------------------------------------------------------

/// Satu keluarga untuk judul dan isi: Manrope bersih dan halus, mudah dibaca
/// di ukuran kecil, dan tetap tegas di judul pada bobot 600.
const appFont = 'Manrope';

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
    // Tracking -0.015em: Manrope sudah rapat.
    letterSpacing: -0.29,
    fontWeight: FontWeight.w600,
  );

  /// Pembuka halaman atau formulir.
  static const intro = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 18,
    height: 1.25,
    // Tracking -0.015em: Manrope sudah rapat.
    letterSpacing: -0.27,
    fontWeight: FontWeight.w600,
  );

  /// Judul bagian.
  static const section = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 14,
    height: 1.3,
    // Tracking -0.015em: Manrope sudah rapat.
    letterSpacing: -0.21,
    fontWeight: FontWeight.w600,
  );

  /// Judul kartu.
  static const cardTitle = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 15,
    height: 1.3,
    // Tracking -0.015em: Manrope sudah rapat.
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
  static const field = TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 14,
  );
}

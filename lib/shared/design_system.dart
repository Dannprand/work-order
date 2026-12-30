import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Satu sumber token visual Ciputra Hospital Helpdesk.
///
/// Gaya soft UI modern dengan warna dari
/// `docs/design/color_pallete/`; tema gelap netral hampir hitam dengan aksen yang
/// sama. Ketentuannya di `DESIGN.md`.
/// File lain cukup memakai konstanta di sini, jangan menulis ulang warna atau
/// ukuran mentah.

// ---------------------------------------------------------------------------
// Warna
// ---------------------------------------------------------------------------

/// Warna yang berbeda antara tema terang dan gelap. Layar tidak memakai kelas
/// ini langsung, melainkan getter di bawahnya, yang membaca [palette].
class AppPalette {
  const AppPalette._({
    required this.brightness,
    required this.ink,
    required this.muted,
    required this.blue,
    required this.navy,
    required this.mist,
    required this.pageSurface,
    required this.paperRaised,
    required this.ticketLine,
    required this.fieldFill,
    required this.glassRim,
    required this.softShadow,
    required this.softBlue,
    required this.paperSunken,
    required this.ruleStrong,
    required this.apricotInk,
    required this.apricotTint,
    required this.danger,
    required this.dangerTint,
    required this.success,
    required this.successTint,
    required this.violet,
    required this.violetTint,
    required this.taupe,
    required this.taupeTint,
    required this.teal,
    required this.tealTint,
    required this.neutral,
    required this.neutralTint,
    required this.skyTop,
    required this.skyMiddle,
    required this.skyBottom,
  });

  final Brightness brightness;
  final Color ink;
  final Color muted;
  final Color blue;
  final Color navy;
  final Color mist;
  final Color pageSurface;
  final Color paperRaised;
  final Color ticketLine;
  final Color fieldFill;
  final Color glassRim;
  final Color softShadow;
  final Color softBlue;
  final Color paperSunken;
  final Color ruleStrong;
  final Color apricotInk;
  final Color apricotTint;
  final Color danger;
  final Color dangerTint;
  final Color success;
  final Color successTint;
  final Color violet;
  final Color violetTint;
  final Color taupe;
  final Color taupeTint;
  final Color teal;
  final Color tealTint;
  final Color neutral;
  final Color neutralTint;
  final Color skyTop;
  final Color skyMiddle;
  final Color skyBottom;

  static const light = AppPalette._(
    brightness: Brightness.light,
    ink: Color(0xff0b3b59),
    muted: Color(0xff4a6478),
    blue: Color(0xff0d6eb5),
    navy: Color(0xff0b3b59),
    mist: Color(0xffeaf4fc),
    pageSurface: Color(0xffffffff),
    paperRaised: Color(0xffe3f0fa),
    ticketLine: Color(0xffdce8f3),
    fieldFill: Color(0xffffffff),
    glassRim: Color(0xffe8eaed),
    softShadow: Color(0x12000000),
    softBlue: Color(0xffe0effb),
    paperSunken: Color(0xffdde6ee),
    ruleStrong: Color(0xffcdd2d9),
    apricotInk: Color(0xff7a5700),
    apricotTint: Color(0xfffff4d1),
    danger: Color(0xffb01e1e),
    dangerTint: Color(0xfffde7e7),
    success: Color(0xff1b6e30),
    successTint: Color(0xffe3f4e7),
    violet: Color(0xff006d6d),
    violetTint: Color(0xffdcf2f2),
    taupe: Color(0xff6b5b4a),
    taupeTint: Color(0xfff2ede7),
    teal: Color(0xff006d6d),
    tealTint: Color(0xffdcf2f2),
    neutral: Color(0xff545f6e),
    neutralTint: Color(0xffedf0f4),
    skyTop: Color(0xffeaf4fc),
    skyMiddle: Color(0xffffffff),
    skyBottom: Color(0xffffffff),
  );

  static const dark = AppPalette._(
    brightness: Brightness.dark,
    ink: Color(0xffe8eaed),
    muted: Color(0xffa8b0ba),
    blue: Color(0xff6cb8f0),
    navy: Color(0xffa3c4ec),
    mist: Color(0xff25282e),
    pageSurface: Color(0xff121316),
    paperRaised: Color(0xff1a1c20),
    ticketLine: Color(0xff2c2f36),
    fieldFill: Color(0xe61e2025),
    glassRim: Color(0x1fffffff),
    softShadow: Color(0x99000000),
    softBlue: Color(0xff172c44),
    paperSunken: Color(0xff282b31),
    ruleStrong: Color(0xff4b515b),
    apricotInk: Color(0xffffd04d),
    apricotTint: Color(0xff2f2713),
    danger: Color(0xffff8f8f),
    dangerTint: Color(0xff361b1f),
    success: Color(0xff6fd68a),
    successTint: Color(0xff172a1b),
    violet: Color(0xff4fd0d0),
    violetTint: Color(0xff10292d),
    taupe: Color(0xffd8c5b0),
    taupeTint: Color(0xff2a251f),
    teal: Color(0xff4fd0d0),
    tealTint: Color(0xff10292d),
    neutral: Color(0xffc1cbd8),
    neutralTint: Color(0xff25282e),
    skyTop: Color(0xff0a0b0d),
    skyMiddle: Color(0xff0b0c0e),
    skyBottom: Color(0xff121316),
  );
}

/// Palet yang sedang dipakai. Hanya diganti oleh aplikasi saat tema sistem
/// berubah, lalu seluruh pohon widget dibangun ulang (lihat `main.dart`).
AppPalette palette = AppPalette.light;

/// Teks utama.
Color get ink => palette.ink;

/// Teks pendukung; lolos AA juga di atas latar gradasi.
Color get muted => palette.muted;

/// Aksi utama, navigasi aktif, fokus. Sebagai isian, teksnya [onColor].
Color get blue => palette.blue;

/// Konteks tugas yang ditugaskan kepada saya.
Color get navy => palette.navy;

/// Isian, pil, tombol bulat, jalur grafik.
Color get mist => palette.mist;

/// Permukaan pekat: lembar, dialog, popup.
Color get pageSurface => palette.pageSurface;

/// Latar tingkat dua: baki segmented control.
Color get paperRaised => palette.paperRaised;

/// Pemisah baris.
Color get ticketLine => palette.ticketLine;

/// Muka kartu kaca: hampir pekat agar warna status tetap terbaca.
Color get fieldFill => palette.fieldFill;

/// Tepi terang kaca.
Color get glassRim => palette.glassRim;

/// Bayangan lembut di bawah permukaan terangkat.
Color get softShadow => palette.softShadow;

/// Basuhan biru untuk pilihan aktif.
Color get softBlue => palette.softBlue;

/// Tombol nonaktif.
Color get paperSunken => palette.paperSunken;

/// Garis lebih tegas: pegangan lembar, tombol sekunder.
Color get ruleStrong => palette.ruleStrong;

/// Teks untuk yang terbuka atau menunggu.
Color get apricotInk => palette.apricotInk;
Color get apricotTint => palette.apricotTint;

/// Aksi berisiko (tolak, batalkan, keluar).
Color get danger => palette.danger;
Color get dangerTint => palette.dangerTint;

/// Berhasil atau tersedia.
Color get success => palette.success;
Color get successTint => palette.successTint;

/// Menunggu persetujuan.
Color get violet => palette.violet;
Color get violetTint => palette.violetTint;

/// Ditunda.
Color get taupe => palette.taupe;
Color get taupeTint => palette.taupeTint;

/// Menunggu konfirmasi.
Color get teal => palette.teal;
Color get tealTint => palette.tealTint;

/// Dibatalkan.
Color get neutral => palette.neutral;
Color get neutralTint => palette.neutralTint;

/// Siap diambil.

/// Dipinjam.

/// Warna palet yang tegas untuk ikon dan grafik; teks tetap memakai versi
/// gelapnya ([success], [danger], [teal], [apricotInk]) agar lolos kontras. Di tema
/// gelap warnanya sudah terang, jadi dipakai apa adanya.
Color vivid(Color color) {
  if (palette.brightness == Brightness.dark) return color;
  if (color == success) return const Color(0xff28a745);
  if (color == danger) return const Color(0xffd92525);
  if (color == teal) return solidTeal;
  if (color == apricotInk) return apricot;
  return color;
}

/// Untuk angka statistik besar: sama dengan [vivid], kecuali emas yang tidak
/// terbaca sebagai huruf.
Color vividFigure(Color color) => color == apricotInk ? color : vivid(color);

/// Bidang berwarna status. Di tema terang warnanya pekat seperti di palet,
/// bukan pastel; di tema gelap tetap [tint] yang redup agar tidak menyilaukan.
Color statusFill(Color color, Color tint) =>
    palette.brightness == Brightness.dark ? tint : vivid(color);

/// Teks dan ikon di atas [statusFill].
Color statusText(Color color) =>
    palette.brightness == Brightness.dark ? color : Colors.white;

/// Latar halaman, atas ke bawah.
Color get skyTop => palette.skyTop;
Color get skyMiddle => palette.skyMiddle;
Color get skyBottom => palette.skyBottom;

/// Lapisan di atas foto latar halaman dan splash. Di tema terang putih tipis;
/// di tema gelap hampir hitam dan lebih pekat, agar langit fotonya tidak
/// memberi semburat biru keabu-abuan.
Color get backdropWash => palette.brightness == Brightness.dark
    ? skyMiddle.withValues(alpha: 0.92)
    : pageSurface.withValues(alpha: 0.85);

/// Aksi tiket memakai sinyal yang sama.
Color get accentBlue => blue;

/// Ikon bilah status yang terbaca di atas latar tema aktif.
SystemUiOverlayStyle get statusBarStyle => palette.brightness == Brightness.dark
    ? SystemUiOverlayStyle.light
    : SystemUiOverlayStyle.dark;

/// Logo aslinya biru tua; di tema gelap diberi warna terang agar terlihat.
Color? get logoTint => palette.brightness == Brightness.dark ? ink : null;

/// Teks dan ikon di atas isian [fill]. Di tema terang selalu putih (permintaan
/// pemilik produk), di tema gelap menjadi gelap bila isiannya terang.
Color onColor(Color fill) =>
    palette.brightness == Brightness.dark && fill.computeLuminance() > 0.3
    ? const Color(0xff0b0c0e)
    : Colors.white;

/// Versi pekat [color] untuk bidang besar bertulisan putih, agar aksen terang
/// tema gelap tidak menjadi blok yang menyilaukan.
Color deepFill(Color color) {
  if (color.computeLuminance() <= 0.18) return color;
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withLightness(0.27)
      .withSaturation(math.min(hsl.saturation, 0.6))
      .toColor();
}

/// Sinyal kedua: emas, untuk yang terbuka atau menunggu di atas bidang
/// gelap. Teks di permukaan terang memakai [apricotInk].
const apricot = Color(0xffffc107);

/// Titik notifikasi belum dibaca.
const unreadDot = alertRed;

/// Merah dan teal pekat palet, dipakai apa adanya di kedua tema untuk bidang
/// bertulisan putih.
const alertRed = Color(0xffd92525);
const solidTeal = Color(0xff008b8b);

/// Bintang penilaian.
const ratingStar = Color(0xffffc107);

/// Warna baris paling atas dan paling bawah ilustrasi gedung, kiri ke kanan.
/// Menyambung gambar yang ditampilkan utuh di splash tanpa garis batas.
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

// ---------------------------------------------------------------------------
// Slate: satu-satunya permukaan gelap, paling banyak satu per layar
// ---------------------------------------------------------------------------

/// Panel gelap (penampil foto): biru-hitam fasad.
const slate = Color(0xff2f353c);

/// Bagian terangkat di atas slate.
const slateRaised = Color(0xff3c434b);

/// Teks utama di atas slate.
const slateInk = Color(0xfff4f1ed);

/// Teks pendukung di atas slate (kontras 6.8:1).
const slateMuted = Color(0xffb4babf);

/// Lapisan penghalang layar saat memproses: slate tembus pandang, agar kartu
/// putih di tengahnya menonjol dan halaman di belakang tetap terlihat.
const processingScrim = Color(0x732f353c);

// ---------------------------------------------------------------------------
// Tata letak dan bentuk
// ---------------------------------------------------------------------------

/// Jarak tepi halaman.
const pageInset = 22.0;

/// Lebar maksimum isi halaman.
const pageMaxWidth = 560.0;

/// Sudut squircle yang lembut: kartu 26, bagian dalam 16, tombol pil.
abstract final class AppRadius {
  /// Kartu isi biasa.
  static const card = 26.0;

  /// Kartu ringkasan yang menonjol.
  static const overview = 30.0;

  /// Kartu ringkas di Beranda dan baris daftar.
  static const compact = 20.0;

  /// Isian formulir, chip, dan kotak di dalam kartu.
  static const field = 16.0;

  /// Sudut atas lembar bawah.
  static const sheet = 32.0;
}

/// Sudut panel yang tidak memakai `cardSurface`.
abstract final class AppCorner {
  /// Panel dan dialog.
  static const large = 26.0;

  /// Kotak di dalam panel, chip, dan label.
  static const small = 16.0;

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
  static TextStyle get pageTitle => TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 19,
    height: 1.16,
    // Tracking -0.015em: Poppins lebar, judul dirapatkan sedikit.
    letterSpacing: -0.29,
    fontWeight: FontWeight.w600,
  );

  /// Pembuka halaman atau formulir.
  static TextStyle get intro => TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 18,
    height: 1.25,
    // Tracking -0.015em: Poppins lebar, judul dirapatkan sedikit.
    letterSpacing: -0.27,
    fontWeight: FontWeight.w600,
  );

  /// Judul bagian.
  static TextStyle get section => TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 14,
    height: 1.3,
    // Tracking -0.015em: Poppins lebar, judul dirapatkan sedikit.
    letterSpacing: -0.21,
    fontWeight: FontWeight.w600,
  );

  /// Judul kartu.
  static TextStyle get cardTitle => TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 15,
    height: 1.3,
    // Tracking -0.015em: Poppins lebar, judul dirapatkan sedikit.
    letterSpacing: -0.23,
    fontWeight: FontWeight.w500,
  );

  /// Isi bacaan panjang, misalnya deskripsi keluhan.
  static TextStyle get body =>
      TextStyle(fontFamily: appFont, color: ink, fontSize: 14, height: 1.55);

  /// Isi ringkas di dalam kartu.
  static TextStyle get bodySmall =>
      TextStyle(fontFamily: appFont, color: ink, fontSize: 13, height: 1.45);

  /// Keterangan pendukung.
  static TextStyle get meta =>
      TextStyle(fontFamily: appFont, color: muted, fontSize: 12, height: 1.4);

  /// Label kecil, tanggal, dan nomor. Batas bawah ukuran teks aplikasi.
  static TextStyle get caption =>
      TextStyle(fontFamily: appFont, color: muted, fontSize: 11, height: 1.35);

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
  static TextStyle get figure => TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 32,
    height: 1,
    letterSpacing: -0.48,
    fontWeight: FontWeight.w600,
  );

  /// Angka pendamping, misalnya jumlah per status.
  static TextStyle get count => TextStyle(
    fontFamily: appFont,
    color: ink,
    fontSize: 18,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );

  /// Label kecil di atas daftar atau angka.
  static TextStyle get label => TextStyle(
    fontFamily: appFont,
    color: muted,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  /// Nomor WO dan kode lain yang dibaca karakter per karakter.
  static TextStyle get code => TextStyle(
    fontFamily: monoFont,
    color: ink,
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );

  /// Isi kolom formulir.
  static TextStyle get field =>
      TextStyle(fontFamily: appFont, color: ink, fontSize: 14);
}

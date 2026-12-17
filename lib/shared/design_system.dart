import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Satu sumber token visual Ciputra Hospital Helpdesk.
///
/// Gaya soft UI modern (terang mengikuti
/// `docs/design/references/modern functional soft UI.jpg`, gelap mengikuti
/// tema HP). Ketentuannya di `DESIGN.md`.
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
    required this.stone,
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
    required this.info,
    required this.infoTint,
    required this.amber,
    required this.amberTint,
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
  final Color stone;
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
  final Color info;
  final Color infoTint;
  final Color amber;
  final Color amberTint;
  final Color skyTop;
  final Color skyMiddle;
  final Color skyBottom;

  static const light = AppPalette._(
    brightness: Brightness.light,
    ink: Color(0xff2f353c),
    muted: Color(0xff45505c),
    blue: Color(0xff1a527e),
    navy: Color(0xff143e5e),
    mist: Color(0xffe9eff7),
    pageSurface: Color(0xffffffff),
    paperRaised: Color(0xffe1e8f2),
    ticketLine: Color(0xffdae2ee),
    fieldFill: Color(0xe6ffffff),
    glassRim: Color(0xffffffff),
    softShadow: Color(0x1f27456b),
    softBlue: Color(0xffdbe9f8),
    paperSunken: Color(0xffd9e0ea),
    ruleStrong: Color(0xffb9c4d4),
    stone: Color(0xffe2d3b8),
    apricotInk: Color(0xff684711),
    apricotTint: Color(0xfff8ecd9),
    danger: Color(0xff952626),
    dangerTint: Color(0xfffde7e7),
    success: Color(0xff39552a),
    successTint: Color(0xffe4efdc),
    violet: Color(0xff5a3f99),
    violetTint: Color(0xfff0eafb),
    taupe: Color(0xff6b5b4a),
    taupeTint: Color(0xfff2ede7),
    teal: Color(0xff0f6377),
    tealTint: Color(0xffdff3f8),
    neutral: Color(0xff545f6e),
    neutralTint: Color(0xffedf0f4),
    info: Color(0xff1654b4),
    infoTint: Color(0xffe8f2ff),
    amber: Color(0xff885517),
    amberTint: Color(0xfffff2da),
    skyTop: Color(0xffa9d8ef),
    skyMiddle: Color(0xffd8e2ef),
    skyBottom: Color(0xffb9c9e6),
  );

  static const dark = AppPalette._(
    brightness: Brightness.dark,
    ink: Color(0xffeef3f9),
    muted: Color(0xffb4c2d4),
    blue: Color(0xff8cc8f5),
    navy: Color(0xffa3c4ec),
    mist: Color(0xff24344d),
    pageSurface: Color(0xff17243a),
    paperRaised: Color(0xff1e2c44),
    ticketLine: Color(0xff31435f),
    fieldFill: Color(0xe61b2940),
    glassRim: Color(0x24ffffff),
    softShadow: Color(0x66000000),
    softBlue: Color(0xff1f3d60),
    paperSunken: Color(0xff2a3952),
    ruleStrong: Color(0xff516482),
    stone: Color(0xff5a4e39),
    apricotInk: Color(0xffedc487),
    apricotTint: Color(0xff3f3122),
    danger: Color(0xffffa49e),
    dangerTint: Color(0xff46232b),
    success: Color(0xffa9d68e),
    successTint: Color(0xff233820),
    violet: Color(0xffc6b2ff),
    violetTint: Color(0xff302850),
    taupe: Color(0xffd8c5b0),
    taupeTint: Color(0xff39312a),
    teal: Color(0xff84d6e6),
    tealTint: Color(0xff153a45),
    neutral: Color(0xffc1cbd8),
    neutralTint: Color(0xff2b3546),
    info: Color(0xff9ec2ff),
    infoTint: Color(0xff1d3358),
    amber: Color(0xfff0bd72),
    amberTint: Color(0xff423018),
    skyTop: Color(0xff12304d),
    skyMiddle: Color(0xff0f1a2a),
    skyBottom: Color(0xff172542),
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

/// Batu hangat: lingkaran inisial di Beranda.
Color get stone => palette.stone;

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
Color get info => palette.info;
Color get infoTint => palette.infoTint;

/// Dipinjam.
Color get amber => palette.amber;
Color get amberTint => palette.amberTint;

/// Latar halaman, atas ke bawah.
Color get skyTop => palette.skyTop;
Color get skyMiddle => palette.skyMiddle;
Color get skyBottom => palette.skyBottom;

/// Aksi tiket memakai sinyal yang sama.
Color get accentBlue => blue;

/// Ikon bilah status yang terbaca di atas latar tema aktif.
SystemUiOverlayStyle get statusBarStyle => palette.brightness == Brightness.dark
    ? SystemUiOverlayStyle.light
    : SystemUiOverlayStyle.dark;

/// Logo aslinya biru tua; di tema gelap diberi warna terang agar terlihat.
Color? get logoTint => palette.brightness == Brightness.dark ? ink : null;

/// Peredup ilustrasi gedung di tema gelap: menurunkan kecerahan, terutama
/// cahaya senja yang hangat, agar tidak silau.
const nightShade = Color(0xff7f889e);

/// [color] apa adanya di tema terang, diredupkan dengan [nightShade] di gelap.
Color atNight(Color color) => palette.brightness == Brightness.dark
    ? Color.from(
        alpha: color.a,
        red: color.r * nightShade.r,
        green: color.g * nightShade.g,
        blue: color.b * nightShade.b,
      )
    : color;

/// Teks dan ikon di atas isian [fill]: putih, atau gelap bila isiannya terang
/// (warna aksen di tema gelap).
Color onColor(Color fill) =>
    fill.computeLuminance() > 0.3 ? const Color(0xff0c1a2a) : Colors.white;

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

/// Daun terang: status selesai di atas bidang biru.
const slateSuccess = Color(0xffb5d39b);

/// Sinyal kedua: apricot, untuk yang terbuka atau menunggu di atas bidang
/// gelap. Teks di permukaan terang memakai [apricotInk].
const apricot = Color(0xffd2a25d);

/// Titik notifikasi belum dibaca.
const unreadDot = Color(0xffe5484d);

/// Bintang penilaian.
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
const slate = Color(0xff2f353c);

/// Bagian terangkat di atas slate.
const slateRaised = Color(0xff3c434b);

/// Teks utama di atas slate.
const slateInk = Color(0xfff4f1ed);

/// Teks pendukung di atas slate (kontras 6.8:1).
const slateMuted = Color(0xffb4babf);

/// Biru langit terang: sinyal biru di atas slate (9.3:1).
const slateSignal = Color(0xff7ba8d1);

/// Merah muda: barang dalam perawatan di atas bidang biru.
const slateAlert = Color(0xfff2b3ad);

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

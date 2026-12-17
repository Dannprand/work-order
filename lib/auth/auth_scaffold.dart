import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/branding.dart';

/// Ilustrasi gedung Ciputra Hospital Surabaya (salinan 1280px dari
/// `Ciputra-Hospital-Surabaya-cartoon-dreamworks.jpg`).
const _heroAsset = 'assets/images/login_hero.jpg';

/// Perbandingan lebar dan tinggi gambar (1280 x 853).
const _heroAspect = 1280 / 853;

/// Tinggi lembar putih, sama di semua layar akun; diukur dari isi Login.
/// Isi yang lebih panjang digulir di dalam lembar.
const _sheetHeight = 380.0;

/// Kerangka Login, Daftar akun, Lupa dan Atur ulang kata sandi: ilustrasi
/// gedung ditampilkan utuh (tanpa dipotong) tepat di atas lembar form putih
/// yang menempel di bawah. Ruang di atasnya disambung dengan warna langit
/// gambar. Tidak ada teks di atas gambar.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Keyboard ditangani sebagai jarak bawah di dalam gulungan, bukan dengan
    // mengecilkan Scaffold, agar gambar di belakang tidak ikut melompat.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final screen = MediaQuery.sizeOf(context);
    // Selebar layar; dibatasi di layar lebar agar form tidak terdorong habis.
    final imageHeight = math.min(
      screen.width / _heroAspect,
      screen.height * 0.6,
    );
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        // Langit terang memakai ikon gelap; di tema gelap langitnya redup.
        value: statusBarStyle,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [...heroSky.map(atNight)]),
          ),
          child: LayoutBuilder(
            builder: (context, viewport) => SingleChildScrollView(
              padding: EdgeInsets.only(bottom: keyboard),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, viewport.maxHeight - keyboard),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HospitalImage(height: imageHeight),
                    // Warna tanah gambar terlihat di sudut lengkung lembar.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [...heroGround.map(atNight)],
                        ),
                      ),
                      child: _FormSheet(children: children),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormSheet extends StatelessWidget {
  const _FormSheet({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Teks yang diperbesar pengguna ikut meninggikan lembar.
    final textScale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    return Container(
      key: const ValueKey('auth-sheet'),
      height: _sheetHeight * textScale + MediaQuery.paddingOf(context).bottom,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: pageSurface, borderRadius: sheetRadius),
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 424),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  pageInset,
                  22,
                  pageInset,
                  12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tautan teks kecil bergaris bawah untuk berpindah antar layar akun.
class AuthLink extends StatelessWidget {
  const AuthLink(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      textStyle: AppText.caption.copyWith(decoration: TextDecoration.underline),
    ),
    child: Text(label, textAlign: TextAlign.center),
  );
}

/// Judul halaman akun di tengah lembar form.
class AuthTitle extends StatelessWidget {
  const AuthTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.figure.copyWith(fontSize: 24),
          ),
        ),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: 2),
          Text(subtitle, textAlign: TextAlign.center, style: AppText.meta),
        ],
      ],
    ),
  );
}

class _HospitalImage extends StatelessWidget {
  const _HospitalImage({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    // Tepi atas gambar dipudarkan sedikit agar menyatu dengan warna langit
    // di atasnya; jaraknya pendek supaya gedung tidak ikut pudar.
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black],
        stops: [0, 0.1],
      ).createShader(bounds),
      child: Image.asset(
        _heroAsset,
        color: palette.brightness == Brightness.dark ? nightShade : null,
        colorBlendMode: BlendMode.modulate,
        key: const ValueKey('auth-hero'),
        width: width,
        height: height,
        // Seluruh gambar terlihat; tidak ada bagian yang dipotong.
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        cacheWidth: math.min(1280, (width * ratio).round()),
        excludeFromSemantics: true,
        gaplessPlayback: true,
      ),
    );
  }
}

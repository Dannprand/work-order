import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../request/request_page_shell.dart' show BackCircleButton;
import '../shared/branding.dart';

/// Ilustrasi gedung Ciputra Hospital Surabaya (salinan 1280px dari
/// `Ciputra-Hospital-Surabaya-cartoon-dreamworks.jpg`).
const _heroAsset = 'assets/images/login_hero.jpg';

/// Kerangka Login, Daftar akun, Lupa dan Atur ulang kata sandi: ilustrasi
/// gedung di atas, lalu lembar form `mist` bersudut atas melengkung yang
/// menumpuk ke gambar. Tidak ada teks di atas gambar karena warna langitnya
/// berubah-ubah, sehingga kontrasnya tidak terjamin; judul ada di lembar.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.children,
    this.heroFraction = 0.26,
    this.showBack = true,
  });

  final List<Widget> children;

  /// Tinggi gambar sebagai bagian dari tinggi layar.
  final double heroFraction;

  final bool showBack;

  @override
  Widget build(BuildContext context) {
    // Tinggi gambar dihitung dari layar penuh, bukan ruang yang tersisa,
    // agar tidak melompat saat keyboard terbuka.
    final screen = MediaQuery.sizeOf(context).height;
    final heroHeight = math.max(150.0, screen * heroFraction);
    return Scaffold(
      backgroundColor: mist,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        // Langit di bagian atas gambar terang, jadi ikon bilah status gelap.
        value: SystemUiOverlayStyle.dark,
        child: LayoutBuilder(
          builder: (context, viewport) => SingleChildScrollView(
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  // Gambar berlanjut di belakang sudut lembar yang melengkung.
                  height: heroHeight + sheetRadius.topLeft.y,
                  child: _HospitalImage(
                    height: heroHeight + sheetRadius.topLeft.y,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: heroHeight),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(0, viewport.maxHeight - heroHeight),
                      ),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: mist,
                          borderRadius: sheetRadius,
                        ),
                        child: SafeArea(
                          top: false,
                          // Isi mulai dari atas lembar, bukan di tengahnya.
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 424),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  pageInset,
                                  24,
                                  pageInset,
                                  16,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: children,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (showBack)
                  const Positioned(
                    top: 0,
                    left: 0,
                    child: SafeArea(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(pageInset - 6, 8, 0, 0),
                        child: BackCircleButton(onPhoto: true),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Judul halaman akun di lembar form.
class AuthTitle extends StatelessWidget {
  const AuthTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: AppText.figure.copyWith(fontSize: 24)),
      ),
      if (subtitle case final subtitle?) ...[
        const SizedBox(height: 4),
        Text(subtitle, style: AppText.meta),
      ],
      const SizedBox(height: 16),
    ],
  );
}

class _HospitalImage extends StatelessWidget {
  const _HospitalImage({required this.height});

  final double height;

  /// Perbandingan lebar dan tinggi gambar (1280 x 853).
  static const _aspect = 1280 / 853;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    // Lebar gambar setelah `cover`: mengikuti tinggi atau lebar layar,
    // mana yang lebih besar. Ukuran decode dibatasi ke situ.
    final shown = math.max(MediaQuery.sizeOf(context).width, height * _aspect);
    return ColoredBox(
      // Warna langit selama gambar dimuat.
      color: softBlue,
      child: Image.asset(
        _heroAsset,
        key: const ValueKey('auth-hero'),
        fit: BoxFit.cover,
        // Gedung ada di kanan tengah gambar; geser potongannya ke sana.
        alignment: const Alignment(0.35, 0),
        cacheWidth: math.min(1280, (shown * ratio).round()),
        excludeFromSemantics: true,
        gaplessPlayback: true,
      ),
    );
  }
}

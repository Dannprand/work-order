import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../shared/branding.dart';

/// Ilustrasi gedung Ciputra Hospital Surabaya, dipakai buram di header
/// seperti pada splash.
const _heroAsset = 'assets/images/login_hero.jpg';

/// Kedalaman gelombang di tepi bawah header.
const _waveDepth = 34.0;

/// Kerangka Login, Daftar akun, Lupa dan Atur ulang kata sandi: header biru
/// bergelombang berisi logo dan nama aplikasi (senada splash), lalu form di
/// halaman penuh di bawahnya. Header tetap sama di semua layar akun, jadi
/// berpindah layar hanya mengganti isi form.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Keyboard ditangani sebagai jarak bawah di dalam gulungan, bukan dengan
    // mengecilkan Scaffold, agar header tidak ikut melompat.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final screen = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final headerHeight = (screen.height * 0.34).clamp(210.0, 340.0) + top;
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        // Header selalu biru pekat, jadi ikon bilah status selalu terang.
        value: SystemUiOverlayStyle.light,
        child: DecoratedBox(
          decoration: helpdeskBackground,
          child: LayoutBuilder(
            builder: (context, viewport) => SingleChildScrollView(
              padding: EdgeInsets.only(bottom: keyboard),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, viewport.maxHeight - keyboard),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(height: headerHeight, topInset: top),
                    _FormBody(
                      minHeight: math.max(
                        0,
                        viewport.maxHeight - keyboard - headerHeight,
                      ),
                      children: children,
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

class _FormBody extends StatelessWidget {
  const _FormBody({required this.minHeight, required this.children});

  final double minHeight;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    key: const ValueKey('auth-sheet'),
    constraints: BoxConstraints(minHeight: minHeight),
    child: SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 424),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              pageInset + 4,
              4,
              pageInset + 4,
              20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Header biru: gedung rumah sakit yang jelas di atas gradasi biru, merek
/// kecil di pojok kiri atas, dan tepi bawah bergelombang.
class _Header extends StatelessWidget {
  const _Header({required this.height, required this.topInset});

  final double height;
  final double topInset;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _WaveClipper(),
    child: SizedBox(
      key: const ValueKey('auth-hero'),
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                // Di tema gelap warna aksen terang; dipekatkan agar header
                // tidak menyilaukan dan merek putih tetap terbaca.
                colors: [deepFill(blue), deepFill(navy)],
              ),
            ),
          ),
          Opacity(
            opacity: palette.brightness == Brightness.dark ? 0.45 : 0.6,
            child: Image.asset(
              _heroAsset,
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
              excludeFromSemantics: true,
            ),
          ),
          // Bayangan tipis di atas agar merek tetap terbaca di atas gambar.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [Color(0x66000000), Color(0x00000000)],
              ),
            ),
          ),
          Positioned(
            left: pageInset + 4,
            top: topInset + 14,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/helpdesk_logo_icon.png',
                  key: const ValueKey('auth-logo'),
                  color: Colors.white,
                  height: 22,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 8),
                Text(
                  'Ciputra Hospital Helpdesk',
                  style: AppText.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Tepi bawah header: satu gelombang landai, seperti contoh rujukan.
class _WaveClipper extends CustomClipper<Path> {
  const _WaveClipper();

  @override
  Path getClip(Size size) {
    final base = size.height - _waveDepth;
    return Path()
      ..lineTo(0, base + _waveDepth * 0.35)
      ..cubicTo(
        size.width * 0.28,
        base - _waveDepth * 0.2,
        size.width * 0.5,
        base + _waveDepth * 0.1,
        size.width * 0.72,
        base + _waveDepth * 0.7,
      )
      ..cubicTo(
        size.width * 0.84,
        size.height,
        size.width * 0.94,
        base + _waveDepth * 0.9,
        size.width,
        base + _waveDepth * 0.6,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(_WaveClipper oldClipper) => false;
}

/// Tautan teks kecil tanpa garis bawah untuk berpindah antar layar akun.
class AuthLink extends StatelessWidget {
  const AuthLink(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 10),
      minimumSize: const Size(0, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: AppText.caption.copyWith(fontWeight: FontWeight.w600),
    ),
    child: Text(label),
  );
}

/// Dua tautan sebaris: satu di kiri, satu di kanan. Bila hanya satu, ia
/// berada di sisinya.
class AuthLinks extends StatelessWidget {
  const AuthLinks({super.key, this.left, this.right});

  final Widget? left;
  final Widget? right;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      if (left case final left?) Flexible(child: left),
      if (right case final right?) Flexible(child: right),
    ],
  );
}

/// Judul halaman akun, rata kiri di bawah gelombang.
class AuthTitle extends StatelessWidget {
  const AuthTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: AppText.figure.copyWith(fontSize: 24)),
        ),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: 2),
          Text(subtitle, style: AppText.meta),
        ],
      ],
    ),
  );
}

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'branding.dart';

/// Durasi bersama perpindahan layar, agar semua transisi terasa satu irama.
abstract final class AppMotion {
  /// Membuka halaman.
  static const push = Duration(milliseconds: 320);

  /// Kembali ke halaman sebelumnya; sedikit lebih cepat dari membuka.
  static const pop = Duration(milliseconds: 260);

  /// Pindah tab utama dan pergantian Login ↔ Beranda.
  static const swap = Duration(milliseconds: 280);

  /// Overlay proses muncul dan hilang.
  static const overlayIn = Duration(milliseconds: 220);
  static const overlayOut = Duration(milliseconds: 300);
}

/// Transisi halaman: halaman baru masuk dari kanan sambil memudar masuk,
/// halaman lama bergeser sedikit ke kiri (paralaks), sehingga keduanya
/// terbaca sebagai satu gerakan. Kembali memutar gerakan yang sama.
class HelpdeskPageTransitionsBuilder extends PageTransitionsBuilder {
  const HelpdeskPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.push;

  @override
  Duration get reverseTransitionDuration => AppMotion.pop;

  static final _enterSlide = Tween(
    begin: const Offset(0.08, 0),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeOutCubic));

  // Halaman baru cepat menjadi pekat agar dua halaman tidak lama
  // terlihat bertumpuk.
  static final _enterFade = CurveTween(
    curve: const Interval(0, 0.55, curve: Curves.easeOut),
  );

  static final _exitSlide = Tween(
    begin: Offset.zero,
    end: const Offset(-0.03, 0),
  ).chain(CurveTween(curve: Curves.easeOutCubic));

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Scaffold tembus pandang (lihat tema), jadi tiap halaman membawa
    // latarnya sendiri agar tidak tumpang tindih saat berpindah.
    final page = DecoratedBox(decoration: helpdeskBackground, child: child);
    if (MediaQuery.disableAnimationsOf(context)) return page;
    return SlideTransition(
      position: secondaryAnimation.drive(_exitSlide),
      child: FadeTransition(
        opacity: animation.drive(_enterFade),
        child: SlideTransition(
          position: animation.drive(_enterSlide),
          child: RepaintBoundary(child: page),
        ),
      ),
    );
  }
}

/// Transisi bawaan iOS, dengan latar halaman yang sama.
class HelpdeskCupertinoTransitionsBuilder
    extends CupertinoPageTransitionsBuilder {
  const HelpdeskCupertinoTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => super.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    DecoratedBox(decoration: helpdeskBackground, child: child),
  );
}

/// Pudar silang untuk pergantian isi besar (tab utama, Login ↔ Beranda).
Widget fadeSwap(Widget child, Animation<double> animation) => FadeTransition(
  opacity: animation.drive(CurveTween(curve: Curves.easeInOutCubic)),
  child: child,
);

import 'package:flutter/material.dart';

/// Transisi halaman singkat: geser tipis disertai fade.
class HelpdeskPageTransitionsBuilder extends PageTransitionsBuilder {
  const HelpdeskPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 260);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 220);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curve = CurveTween(curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: animation.drive(curve),
      child: SlideTransition(
        position: animation.drive(
          Tween(begin: const Offset(0.08, 0), end: Offset.zero).chain(curve),
        ),
        child: RepaintBoundary(child: child),
      ),
    );
  }
}

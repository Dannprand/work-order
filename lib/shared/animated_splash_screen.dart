import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design_system.dart';

class AnimatedSplashScreen extends StatefulWidget {
  const AnimatedSplashScreen({super.key, required this.nextPage});

  final Widget nextPage;

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _iconOpacity;
  late final Animation<double> _iconScale;
  late final Animation<double> _contentOpacity;
  late final Animation<Offset> _contentOffset;
  var _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..addStatusListener(_handleAnimationStatus);

    _iconOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.4, curve: Curves.easeOut),
    );
    _iconScale =
        TweenSequence<double>([
          TweenSequenceItem(
            tween: Tween<double>(
              begin: 0.75,
              end: 1.05,
            ).chain(CurveTween(curve: Curves.easeOutBack)),
            weight: 72,
          ),
          TweenSequenceItem(
            tween: Tween<double>(
              begin: 1.05,
              end: 1,
            ).chain(CurveTween(curve: Curves.easeOutCubic)),
            weight: 28,
          ),
        ]).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0, 0.62, curve: Curves.linear),
          ),
        );
    _contentOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.72, curve: Curves.easeOut),
    );
    _contentOffset =
        Tween<Offset>(begin: const Offset(0, 0.16), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.35, 0.78, curve: Curves.easeOutCubic),
          ),
        );

    _controller.forward();
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _hasNavigated || !mounted) {
      return;
    }

    _hasNavigated = true;
    Navigator.of(context).pushReplacement<void, void>(
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (context, animation, secondaryAnimation) =>
            widget.nextPage,
        transitionDuration: const Duration(milliseconds: 550),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final smoothAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
          );
          return FadeTransition(opacity: smoothAnimation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_handleAnimationStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    // Latar biru penuh sampai bilah status, sama seperti header aplikasi.
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      key: const ValueKey('animated-splash-screen'),
      backgroundColor: blue,
      body: LayoutBuilder(
        builder: (context, screen) {
          final silhouetteSize =
              math.max(screen.maxWidth, screen.maxHeight) * 0.62;
          return DecoratedBox(
            // Pengecualian khusus splash (DESIGN.md): gradien radial tipis
            // dari `blue` ke `navy`, tetap dalam satu keluarga warna header.
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.15),
                radius: 1.1,
                colors: [blue, navy],
              ),
            ),
            child: Stack(
              children: [
                // Siluet logo besar yang nyaris transparan di pojok bawah.
                Positioned(
                  right: -silhouetteSize * 0.3,
                  bottom: -silhouetteSize * 0.22,
                  child: ExcludeSemantics(
                    child: Image.asset(
                      'assets/images/helpdesk_logo_icon.png',
                      width: silhouetteSize,
                      height: silhouetteSize,
                      fit: BoxFit.contain,
                      color: Colors.white.withValues(alpha: 0.05),
                      colorBlendMode: BlendMode.srcIn,
                    ),
                  ),
                ),
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) =>
                        _buildContent(constraints),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );

  Widget _buildContent(BoxConstraints constraints) {
    final graphicSize = math.min(
      220.0,
      math.max(168.0, constraints.maxWidth * 0.62),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: graphicSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) => CustomPaint(
                          painter: _SplashRipplePainter(
                            progress: _controller.value,
                          ),
                        ),
                      ),
                    ),
                    FadeTransition(
                      opacity: _iconOpacity,
                      child: ScaleTransition(
                        scale: _iconScale,
                        // Ikon putih agar Hero mendarat mulus di logo putih
                        // header Login.
                        child: Hero(
                          tag: 'helpdesk-logo',
                          child: Image.asset(
                            'assets/images/helpdesk_logo_icon.png',
                            key: const ValueKey('splash-logo'),
                            width: graphicSize * 0.44,
                            height: graphicSize * 0.44,
                            fit: BoxFit.contain,
                            color: Colors.white,
                            colorBlendMode: BlendMode.srcIn,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FadeTransition(
                opacity: _contentOpacity,
                child: SlideTransition(
                  position: _contentOffset,
                  child: Column(
                    children: [
                      Text(
                        'Ciputra Hospital Helpdesk',
                        textAlign: TextAlign.center,
                        style: AppText.intro.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: 76,
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) => LinearProgressIndicator(
                            value: _controller.value,
                            minHeight: 2,
                            borderRadius: BorderRadius.circular(2),
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.22,
                            ),
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplashRipplePainter extends CustomPainter {
  const _SplashRipplePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = math.min(size.width, size.height) * 0.25;
    const ringStarts = [0.02, 0.32];
    const ringEnds = [0.68, 0.96];

    for (var index = 0; index < ringStarts.length; index++) {
      final start = ringStarts[index];
      final end = ringEnds[index];
      if (progress < start || progress > end) continue;

      final phase = Curves.easeOutCubic.transform(
        ((progress - start) / (end - start)).clamp(0.0, 1.0),
      );
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.28 * (1 - phase));
      canvas.drawCircle(center, baseRadius + phase * baseRadius * 0.78, paint);
    }
  }

  @override
  bool shouldRepaint(_SplashRipplePainter oldDelegate) =>
      progress != oldDelegate.progress;
}

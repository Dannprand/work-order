import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_system.dart';

typedef ProcessingOperation = FutureOr<void> Function();
typedef ProcessingAction = Future<void> Function(ProcessingOperation operation);

class ProcessingActions extends InheritedWidget {
  const ProcessingActions({
    super.key,
    required this.runWithLoading,
    required super.child,
  });

  final ProcessingAction runWithLoading;

  static Future<void> run(BuildContext context, ProcessingOperation operation) {
    final scope = context.getInheritedWidgetOfExactType<ProcessingActions>();
    if (scope == null) {
      throw FlutterError(
        'ProcessingActions.run requires a ProcessingActions ancestor.',
      );
    }
    return scope.runWithLoading(operation);
  }

  @override
  bool updateShouldNotify(ProcessingActions oldWidget) =>
      runWithLoading != oldWidget.runWithLoading;
}

class ProcessingLoadingScreen extends StatefulWidget {
  const ProcessingLoadingScreen({super.key});

  @override
  State<ProcessingLoadingScreen> createState() =>
      _ProcessingLoadingScreenState();
}

class _ProcessingLoadingScreenState extends State<ProcessingLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotationController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _rotationController.stop();
    } else if (!_rotationController.isAnimating) {
      _rotationController.repeat();
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    key: const ValueKey('processing-loading-screen'),
    fit: StackFit.expand,
    children: [
      const ModalBarrier(dismissible: false, color: processingScrim),
      Center(
        child: Semantics(
          container: true,
          liveRegion: true,
          label: 'Sedang memproses permintaan',
          // Lambang membesar lembut saat overlay muncul, bersamaan dengan
          // pudar masuk lapisan di belakangnya.
          child: TweenAnimationBuilder<double>(
            tween: Tween(
              begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0.88,
              end: 1,
            ),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: SizedBox.square(
              dimension: 92,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  RotationTransition(
                    key: const ValueKey('loading-spinner'),
                    // Linear agar sambungan antar putaran tidak tersentak.
                    turns: _rotationController,
                    child: const RepaintBoundary(
                      child: CustomPaint(
                        size: Size.square(92),
                        painter: _LoadingSpinnerPainter(),
                      ),
                    ),
                  ),
                  Image.asset(
                    'assets/images/helpdesk_logo_icon.png',
                    key: const ValueKey('loading-logo'),
                    width: 54,
                    height: 54,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _LoadingSpinnerPainter extends CustomPainter {
  const _LoadingSpinnerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 3;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final trackPaint = Paint()
      ..color = softBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final spinnerPaint = Paint()
      ..color = blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(bounds, -math.pi / 2, math.pi / 2, false, spinnerPaint);
  }

  @override
  bool shouldRepaint(_LoadingSpinnerPainter oldDelegate) => false;
}

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_system.dart';
import 'ui.dart' show SlipShape, cardShadow;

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
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Potongan bawah ikut membesar bersama skala teks.
    final stub = math.max(44.0, MediaQuery.textScalerOf(context).scale(44));
    return Stack(
      key: const ValueKey('processing-loading-screen'),
      fit: StackFit.expand,
      children: [
        const ModalBarrier(dismissible: false, color: processingScrim),
        Center(
          child: Semantics(
            container: true,
            liveRegion: true,
            label: 'Sedang memproses permintaan',
            excludeSemantics: true,
            // Karcis membesar lembut saat overlay muncul, bersamaan dengan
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
              // Bentuk karcis yang sama dengan kartu di seluruh aplikasi.
              child: Material(
                color: pageSurface,
                elevation: 8,
                shadowColor: cardShadow,
                shape: SlipShape(stub: stub),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  width: 168,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Image.asset(
                          'assets/images/helpdesk_logo_icon.png',
                          key: const ValueKey('loading-logo'),
                          color: logoTint,
                          height: 60,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Container(
                        height: stub,
                        color: softBlue,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Memproses',
                              style: AppText.action.copyWith(color: ink),
                            ),
                            const SizedBox(width: 10),
                            _LoadingDots(_pulse),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tiga titik warna aplikasi yang bergiliran membesar.
class _LoadingDots extends StatelessWidget {
  const _LoadingDots(this.pulse);

  final Animation<double> pulse;

  static List<Color> get _colors => [blue, apricot, vivid(success)];

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: pulse,
    builder: (context, child) => Row(
      key: const ValueKey('loading-dots'),
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (final (index, color) in _colors.indexed)
          Transform.scale(
            // Tiap titik tertinggal seperlima putaran dari titik sebelumnya.
            scale:
                0.65 +
                0.35 *
                    math.max(
                      0,
                      math.sin((pulse.value - index * 0.2) * 2 * math.pi),
                    ),
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 8),
            ),
          ),
      ],
    ),
  );
}

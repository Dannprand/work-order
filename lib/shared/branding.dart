import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'design_system.dart';

export 'design_system.dart';

/// Latar semua halaman: gradasi langit ke biru lembut (gelap: biru malam).
BoxDecoration get helpdeskBackground => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [skyTop, skyMiddle, skyBottom],
    stops: const [0, 0.45, 1],
  ),
);

/// Sudut atas lembar form halaman masuk.
const sheetRadius = BorderRadius.vertical(
  top: Radius.circular(AppRadius.sheet),
);

/// Latar untuk bilah yang menempel: melukis potongan gradasi halaman sesuai
/// posisinya, sehingga menyatu tetapi tetap menutupi isi yang digulir.
class BackgroundSlice extends StatelessWidget {
  const BackgroundSlice({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _BackgroundSlicePainter(context), child: child);
}

class _BackgroundSlicePainter extends CustomPainter {
  const _BackgroundSlicePainter(this.context);

  final BuildContext context;

  @override
  void paint(Canvas canvas, Size size) {
    final box = context.findRenderObject()! as RenderBox;
    var page = box.parent;
    while (page != null &&
        !(page is RenderDecoratedBox &&
            page.decoration == helpdeskBackground)) {
      page = page.parent;
    }
    final area = page is RenderBox
        ? -box.localToGlobal(Offset.zero, ancestor: page) & page.size
        : Offset.zero & size;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = helpdeskBackground.gradient!.createShader(area),
    );
  }

  @override
  bool shouldRepaint(_BackgroundSlicePainter oldDelegate) => true;
}

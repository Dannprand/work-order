import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

const navy = Color(0xff103469);
const blue = Color(0xff135dca);
const mist = Color(0xffeff5fb);

const helpdeskBackground = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xffd6e9fc), Color(0xfff5faff), Color(0xffcfe6ff)],
    stops: [0, 0.52, 1],
  ),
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

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xffe0e7f1)),
    ),
    child: Hero(
      tag: 'helpdesk-logo',
      child: Image.asset(
        'assets/images/helpdesk-icon.png',
        excludeFromSemantics: true,
      ),
    ),
  );
}

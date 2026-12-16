import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'design_system.dart';

export 'design_system.dart';

/// Latar semua halaman: `pageSurface` putih yang rata. Tetap berbentuk gradien
/// (dua warna sama) karena `BackgroundSlice` melukis potongannya.
const helpdeskBackground = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [pageSurface, pageSurface],
  ),
);

/// Sudut atas lembar isi yang menumpuk ke header biru.
const sheetRadius = BorderRadius.vertical(top: Radius.circular(28));

/// Header biru bersama untuk Login dan semua halaman: warna penuh sampai
/// bawah bilah status. Lengkungnya ada di [HeaderSheet] di bawahnya.
/// Ikon bilah status dibuat terang agar terbaca di atas biru.
class CurvedHeader extends StatelessWidget {
  const CurvedHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 12),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: ColoredBox(
      color: blue,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: pageMaxWidth),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    ),
  );
}

/// Lembar isi di bawah [CurvedHeader]: sudut atas melengkung yang menumpuk
/// ke bidang biru, seperti lembar formulir di atas header. Isi yang digulir
/// terpotong mengikuti lengkungnya.
class HeaderSheet extends StatelessWidget {
  const HeaderSheet({super.key, required this.child});

  final Widget child;

  // Bilah status sudah ditangani header, jadi jarak atasnya dibuang agar
  // SafeArea di dalam lembar (misalnya bilah navigasi) tidak menambah ruang
  // kosong lagi.
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: blue,
    child: ClipRRect(
      borderRadius: sheetRadius,
      child: ColoredBox(
        color: pageSurface,
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: child,
        ),
      ),
    ),
  );
}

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
  const AppLogo({super.key, this.size = 38, this.color});

  final double size;

  /// Warna ikon polos, misalnya putih di atas header biru. Kosong berarti
  /// warna asli logo.
  final Color? color;

  @override
  // Logo PNG sudah transparan, jadi ditampilkan langsung di atas latar
  // halaman tanpa kotak/border tambahan.
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Hero(
      tag: 'helpdesk-logo',
      child: Image.asset(
        'assets/images/helpdesk_logo_icon.png',
        fit: BoxFit.contain,
        color: color,
        colorBlendMode: color == null ? null : BlendMode.srcIn,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    ),
  );
}

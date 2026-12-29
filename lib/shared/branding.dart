import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'design_system.dart';

export 'design_system.dart';

/// Foto latar diperkecil: saat dibesarkan lagi ia tampak agak buram, tanpa
/// filter blur yang dihitung ulang di setiap halaman.
const _backdropPhoto = ResizeImage(
  AssetImage('assets/images/login_hero.jpg'),
  width: 480,
);

/// Foto di splash dan latar halaman diperbesar dari dasar layar, agar
/// gedungnya naik tanpa menyisakan celah di bawahnya. Sisinya terpotong.
const heroZoom = 1.25;

/// Gradasi polos untuk layar akun, yang sudah menampilkan foto gedung di
/// kepalanya sendiri.
BoxDecoration get plainBackground => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [skyTop, skyMiddle, skyBottom],
    stops: const [0, 0.45, 1],
  ),
);

/// Latar semua halaman selain layar akun, seperti splash: foto gedung di
/// dasar layar, langitnya menyambung ke atas, semua dilapisi warna halaman.
/// Lapisannya tebal, agar fotonya samar: terang tetap dominan putih, gelap
/// tetap pekat.
Decoration get helpdeskBackground =>
    _Backdrop(pageSurface.withValues(alpha: 0.85));

class _Backdrop extends Decoration {
  const _Backdrop(this.wash);

  final Color wash;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _BackdropPainter(wash, onChanged ?? () {});

  @override
  bool operator ==(Object other) => other is _Backdrop && other.wash == wash;

  @override
  int get hashCode => wash.hashCode;
}

class _BackdropPainter extends BoxPainter {
  _BackdropPainter(this.wash, VoidCallback onChanged)
    : _photo = DecorationImage(
        image: _backdropPhoto,
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        filterQuality: FilterQuality.medium,
        colorFilter: ColorFilter.mode(wash, BlendMode.srcOver),
      ).createPainter(onChanged);

  final Color wash;
  final DecorationImagePainter _photo;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final area = offset & configuration.size!;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          colors: [for (final color in heroSky) Color.alphaBlend(wash, color)],
        ).createShader(area),
    );
    final extra = area.width * (heroZoom - 1) / 2;
    canvas
      ..save()
      ..clipRect(area);
    _photo.paint(
      canvas,
      Rect.fromLTRB(
        area.left - extra,
        area.top,
        area.right + extra,
        area.bottom,
      ),
      null,
      configuration,
    );
    canvas.restore();
  }

  @override
  void dispose() {
    _photo.dispose();
    super.dispose();
  }
}

/// Latar untuk bilah yang menempel: melukis potongan latar halaman sesuai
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
    // Fotonya sudah dimuat oleh latar halaman, jadi terlukis seketika.
    final painter = helpdeskBackground.createBoxPainter(() {});
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    painter.paint(canvas, area.topLeft, ImageConfiguration(size: area.size));
    canvas.restore();
    painter.dispose();
  }

  @override
  bool shouldRepaint(_BackgroundSlicePainter oldDelegate) => true;
}

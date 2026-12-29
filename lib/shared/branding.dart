import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'design_system.dart';

export 'design_system.dart';

/// Foto latar diperkecil: saat dibesarkan lagi ia tampak buram seperti di
/// splash, tanpa filter blur yang dihitung ulang di setiap halaman.
const _backdropPhoto = ResizeImage(
  AssetImage('assets/images/login_hero.jpg'),
  width: 240,
);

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

/// Latar semua halaman selain layar akun, seperti splash: foto gedung di dasar layar,
/// langitnya menyambung ke atas, semua dilapisi warna halaman.
BoxDecoration get helpdeskBackground {
  // Tebal, agar fotonya samar: terang tetap dominan putih, gelap tetap pekat.
  final wash = pageSurface.withValues(alpha: 0.85);
  return BoxDecoration(
    gradient: LinearGradient(
      colors: [for (final color in heroSky) Color.alphaBlend(wash, color)],
    ),
    image: DecorationImage(
      image: _backdropPhoto,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      filterQuality: FilterQuality.medium,
      colorFilter: ColorFilter.mode(wash, BlendMode.srcOver),
    ),
  );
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

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_system.dart';

export 'design_system.dart';

/// Jarak isi halaman: sejajar tepi, dengan ruang bawah untuk menggulir.
const pagePadding = EdgeInsets.fromLTRB(pageInset, 4, pageInset, 24);

void pushPage(BuildContext context, Widget page) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

// ---------------------------------------------------------------------------
// Judul bagian
// ---------------------------------------------------------------------------

/// Judul bagian sederhana di antara kartu.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.top = 20, this.badge});

  final String text;
  final Widget? badge;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 10),
    child: Semantics(
      header: true,
      // Judul bagian setingkat di bawah judul halaman, seperti Wise.
      child: Row(
        spacing: 8,
        children: [
          Flexible(
            child: Text(text, style: AppText.section.copyWith(fontSize: 16)),
          ),
          ?badge,
        ],
      ),
    ),
  );
}

/// Jumlah dalam lingkaran, pengganti "(n)" di luar filter. Warnanya sama di
/// semua tempat; [onColor] membalik warna bila diletakkan di bidang biru.
class CountBadge extends StatelessWidget {
  const CountBadge(
    this.count, {
    super.key,
    required this.label,
    this.onColor = false,
    this.textColor,
  });

  final int count;

  /// Benda yang dihitung, dibacakan pembaca layar bersama angkanya.
  final String label;
  final bool onColor;

  /// Warna angka pada lencana putih ([onColor]); bawaan biru.
  final Color? textColor;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: ShapeDecoration(
      color: onColor ? Colors.white : blue,
      shape: const StadiumBorder(),
    ),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Text(
        '$count',
        semanticsLabel: '$count $label',
        style: AppText.action.copyWith(
          color: onColor ? textColor ?? deepFill(blue) : _onBlueFill,
        ),
      ),
    ),
  );
}

/// Teks di atas isian biru. Dipisah karena [CountBadge.onColor] menutupi
/// fungsi `onColor` di dalam kelas itu.
Color get _onBlueFill => onColor(blue);

/// Judul bagian dengan keterangan dan aksi opsional di kanan.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                // Judul bagian besar seperti Wise: bagian halaman terbaca
                // dari ukuran judul, bukan dari kotak atau garis.
                child: Text(title, style: AppText.intro),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: AppText.meta),
              ],
            ],
          ),
        ),
        if (actionLabel != null) ...[
          const SizedBox(width: 8),
          // Pil kecil bertint dengan tanda panah, supaya terbaca sebagai tombol.
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: onColor(blue),
              backgroundColor: blue,
              padding: const EdgeInsets.fromLTRB(12, 0, 6, 0),
              minimumSize: const Size(0, 30),
              shape: const StadiumBorder(),
              textStyle: AppText.caption.copyWith(fontWeight: FontWeight.w600),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(actionLabel!),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Permukaan dan baris
// ---------------------------------------------------------------------------

/// Kartu kaca bersudut squircle dengan tepi terang dan bayangan lembut. Tanpa
/// blur: di atas gradasi halus, isian hampir pekat terlihat sama, dan daftar
/// panjang tetap ringan digulir.
ShapeBorder get cardShape => raisedShape(AppRadius.card);

/// Tepi terang yang membuat bidang terasa timbul. Dipakai semua kartu dan
/// kotak berwarna.
BorderSide get rimSide => BorderSide(color: glassRim, width: 1.5);

RoundedSuperellipseBorder raisedShape([double cut = AppRadius.compact]) =>
    panelShape(cut: cut, side: rimSide);

/// Kotak berwarna di dalam halaman: isian [color], tepi terang, dan bayangan.
ShapeDecoration raisedBox(Color color, {double cut = AppRadius.compact}) =>
    ShapeDecoration(
      color: color,
      shape: raisedShape(cut),
      shadows: softShadows,
    );

ShapeDecoration get cardSurface =>
    ShapeDecoration(color: fieldFill, shape: cardShape, shadows: softShadows);

/// Dua lapis bayangan: rapat untuk tepi, lebar untuk kedalaman.
List<BoxShadow> get softShadows => [
  BoxShadow(color: softShadow, blurRadius: 3, offset: const Offset(0, 1)),
  BoxShadow(color: softShadow, blurRadius: 14, offset: const Offset(0, 5)),
];

/// Bayangan yang sama untuk kartu berbasis [Material].
const cardElevation = 3.0;
Color get cardShadow =>
    softShadow.withValues(alpha: math.min(0.4, softShadow.a * 2));

/// Sudut squircle untuk permukaan selain kartu standar: panel, kotak di dalam
/// panel (`AppCorner.small`), chip, dan dialog.
RoundedSuperellipseBorder panelShape({
  double cut = AppCorner.large,
  BorderSide side = BorderSide.none,
}) => RoundedSuperellipseBorder(
  side: side,
  borderRadius: BorderRadius.circular(cut),
);

Divider get cardDivider => Divider(height: 28, thickness: 1, color: ticketLine);

/// Tepi tombol ikon, agar batasnya jelas di atas latar putih.
BorderSide get keyEdge => BorderSide(color: glassRim);

/// Alas semua tombol ikon: bulat putih bertepi, sedikit timbul, ikon biru.
/// Hanya tombol tambah ([AddButton]) yang terisi biru.
ButtonStyle glassCircle({double size = 48, Color? color}) =>
    IconButton.styleFrom(
      foregroundColor: color ?? accentBlue,
      backgroundColor: pageSurface,
      side: keyEdge,
      fixedSize: Size.square(size),
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: cardShadow,
    );

/// Cincin sebaran (donat) berujung bulat di atas bidang pekat.
void paintRing(
  Canvas canvas,
  Size size, {
  required List<({Color color, int value})> slices,
  required double progress,
  required Color track,
}) {
  const width = 14.0;
  final rect = (Offset.zero & size).deflate(width / 2);
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width;
  canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
  final visible = [
    for (final slice in slices)
      if (slice.value > 0) slice,
  ];
  final total = visible.fold(0, (sum, slice) => sum + slice.value);
  if (total == 0) return;
  // Ujung bulat menambah setengah lebar di tiap sisi, jadi busur dipendekkan.
  final cap = width / (rect.width / 2);
  final gap = visible.length > 1 ? cap + 0.05 : 0.0;
  var start = -math.pi / 2;
  for (final slice in visible) {
    final sweep = math.pi * 2 * slice.value / total * progress;
    if (sweep > 0) {
      canvas.drawArc(
        rect,
        start + gap / 2,
        math.max(0.001, sweep - gap),
        false,
        paint..color = slice.color,
      );
    }
    start += sweep;
  }
}

/// Satu panel putih berisi baris-baris yang dipisah garis tipis.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: fieldFill,
    shape: cardShape,
    elevation: cardElevation,
    shadowColor: cardShadow,
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0)
            Divider(
              height: 1,
              thickness: 1,
              indent: 16,
              endIndent: 16,
              color: ticketLine,
            ),
          child,
        ],
      ],
    ),
  );
}

/// Ikon polos penanda jenis item. Tanpa lingkaran berwarna: lingkaran ikon
/// di setiap baris adalah pola template, dan Dusk tidak memakainya.
/// Kotak `size` dipertahankan agar teks di sebelahnya tetap sejajar.
class LeadingIcon extends StatelessWidget {
  const LeadingIcon(this.icon, {super.key, this.size = 40, this.color});

  final IconData icon;
  final double size;
  final Color? color;

  // Ikon di lingkaran basuhan warnanya sendiri, seperti ikon penawaran di
  // Affirm: memberi warna pada daftar tanpa blok berwarna penuh.
  @override
  Widget build(BuildContext context) {
    final color = vivid(this.color ?? accentBlue);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: color.withValues(alpha: 0.14),
          shape: CircleBorder(side: BorderSide(color: glassRim)),
        ),
        child: SizedBox.square(
          dimension: size,
          child: Icon(icon, color: color, size: size * 0.5),
        ),
      ),
    );
  }
}

/// Angka yang menghitung naik saat pertama tampil. Tanpa animasi bila
/// pengguna mematikan animasi.
class CountUp extends StatelessWidget {
  const CountUp(this.value, {super.key, required this.style});

  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 600),
    curve: Curves.easeOutCubic,
    builder: (context, current, child) =>
        Text('${current.round()}', style: style),
  );
}

/// Baris panel: judul, keterangan, dan panah bila dapat diketuk.
class PanelRow extends StatelessWidget {
  const PanelRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    minTileHeight: 56,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    leading: icon == null
        ? null
        : LeadingIcon(icon!, size: 36, color: iconColor),
    title: Text(
      title,
      style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w600),
    ),
    subtitle: subtitle == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(subtitle!, style: AppText.meta),
          ),
    trailing:
        trailing ??
        (onTap == null
            ? null
            : Icon(Icons.chevron_right_rounded, color: muted, size: 22)),
  );
}

/// Pil berwarna lembut seperti pil keterangan Affirm. Selalu berisi teks agar
/// tidak bergantung warna saja.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, required this.color, required this.tint});

  final String text;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: tint, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(text, style: AppText.chip.copyWith(color: color)),
    ),
  );
}

/// Kartu dengan potongan bawah setinggi [stub]: squircle bertepi terang dan
/// garis pemisah halus.
class SlipShape extends ShapeBorder {
  const SlipShape({required this.stub, this.outline});

  final double stub;

  /// Tepi berwarna pengganti tepi terang kartu biasa.
  final BorderSide? outline;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      panelShape(cut: AppRadius.card).getOuterPath(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    panelShape(
      cut: AppRadius.card,
      side: outline ?? rimSide,
    ).paint(canvas, rect);
    final y = rect.bottom - stub;
    canvas.drawLine(
      Offset(rect.left + 16, y),
      Offset(rect.right - 16, y),
      Paint()
        ..color = ruleStrong.withValues(alpha: 0.5)
        ..strokeWidth = 1,
    );
  }

  @override
  ShapeBorder scale(double t) =>
      SlipShape(stub: stub * t, outline: outline?.scale(t));
}

/// Kartu daftar yang dapat diketuk: tiket, tugas, peminjaman, barang.
///
/// Urutan isi: judul, nomor atau keterangan singkat, chip status di kanan,
/// lalu rincian. Catatan bawah ([footer]) menjadi potongan berwarna.
class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    this.cardKey,
    required this.title,
    this.subtitle,
    this.leading,
    this.status,
    this.details = const [],
    this.footer,
    this.subtitleStyle,
    this.stubColor,
    this.color,
    this.outline,
    this.onTap,
  });

  final Key? cardKey;
  final String title;
  final String? subtitle;

  /// Gaya khusus keterangan, misalnya mono untuk nomor WO.
  final TextStyle? subtitleStyle;
  final Widget? leading;
  final Widget? status;
  final List<Widget> details;
  final String? footer;
  final Color? stubColor;
  final Color? color;

  /// Menonjolkan kartu (mis. belum dibaca): tepi tegas dan lebih timbul.
  final Color? outline;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final side = outline == null ? null : BorderSide(color: outline!, width: 2);
    final stub = math.max(36.0, MediaQuery.textScalerOf(context).scale(36));
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) => Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: AppText.cardTitle),
                            if (subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                style:
                                    subtitleStyle ??
                                    AppText.caption.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (status != null) ...[
                        const SizedBox(width: 10),
                        // Chip panjang (mis. "Menunggu persetujuan") turun
                        // baris alih-alih menghimpit judul di layar sempit.
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth * 0.55,
                          ),
                          child: status!,
                        ),
                      ],
                    ],
                  ),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final detail in details)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: detail,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    return Material(
      key: cardKey,
      color: color ?? fieldFill,
      shape: footer != null
          ? SlipShape(stub: stub, outline: side)
          : side == null
          ? cardShape
          : panelShape(cut: AppRadius.card, side: side),
      elevation: side == null ? cardElevation : 8,
      shadowColor: cardShadow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: footer == null
            ? content
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  content,
                  Container(
                    height: stub,
                    color: stubColor ?? softBlue,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      footer!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: ink),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Kepala halaman detail: karcis berwarna berisi nama, status, dan potongan
/// bawah untuk nomor, sejalan dengan slip detail tiket.
class HeroSlip extends StatelessWidget {
  const HeroSlip({
    super.key,
    required this.color,
    required this.icon,
    required this.title,
    required this.status,
    required this.stubText,
    this.statusColor,
  });

  final Color color;

  /// Warna label [status] bila berbeda dari warna kartunya.
  final Color? statusColor;
  final IconData icon;
  final String title;
  final String status;
  final String stubText;

  @override
  Widget build(BuildContext context) {
    final stub = math.max(44.0, MediaQuery.textScalerOf(context).scale(44));
    return Material(
      color: deepFill(color),
      shape: SlipShape(stub: stub),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 22,
                    backgroundColor: pageSurface,
                    child: Icon(icon, color: color),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppText.intro.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Tag(
                        status,
                        color: statusColor ?? color,
                        tint: pageSurface,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: stub,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  stubText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.code.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu putih berisi beberapa informasi yang berkaitan.
class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: cardSurface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Pasangan label dan nilai: label redup di kiri, nilai tebal di kanan.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: AppText.bodySmall.copyWith(color: muted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Keterangan singkat di dalam kartu tipis, misalnya bagian yang kosong.
class InlineNotice extends StatelessWidget {
  const InlineNotice(this.message, {super.key, this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: ShapeDecoration(
      color: fieldFill,
      shape: panelShape(
        cut: AppRadius.compact,
        side: BorderSide(color: glassRim),
      ),
    ),
    child: Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: muted),
          const SizedBox(width: 10),
        ],
        Expanded(child: Text(message, style: AppText.meta)),
      ],
    ),
  );
}

/// Teks yang menandai nomor tiket atau work order ([highlight]) sebagai label
/// berwarna, agar nomornya diperiksa dulu sebelum bertindak.
class HighlightText extends StatelessWidget {
  const HighlightText(
    this.text, {
    super.key,
    this.highlight,
    this.style,
    this.onDark = false,
  });

  final String text;
  final String? highlight;
  final TextStyle? style;

  /// Untuk bidang pekat ([showMessage]): label ikut putih.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final mark = highlight;
    final start = mark == null || mark.isEmpty ? -1 : text.indexOf(mark);
    if (start < 0) return Text(text, style: style);
    final base = DefaultTextStyle.of(context).style.merge(style);
    final color = onDark ? Colors.white : accentBlue;
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, start)),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: onDark ? color.withValues(alpha: 0.18) : softBlue,
                borderRadius: BorderRadius.circular(6),
              ),
              // Nomor tetap utuh satu baris; mengecil bila tidak muat.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  mark!,
                  // WidgetSpan sudah ikut skala teks HP.
                  textScaler: TextScaler.noScaling,
                  style: AppText.code.copyWith(
                    color: color,
                    fontSize: base.fontSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          TextSpan(text: text.substring(start + mark.length)),
        ],
      ),
      semanticsLabel: text,
    );
  }
}

/// Aksi di bawah halaman, tetap terlihat saat isi digulir.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: children,
    ),
  );
}

// ---------------------------------------------------------------------------
// Formulir
// ---------------------------------------------------------------------------

/// Kelompok isian: nomor langkah, judul, satu baris bantuan, lalu isian.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    this.step,
    required this.title,
    this.helper,
    required this.children,
  });

  final int? step;
  final String title;
  final String? helper;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    decoration: cardSurface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (step != null) ...[
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 13,
                  backgroundColor: blue,
                  child: Text(
                    '$step',
                    style: AppText.action.copyWith(color: onColor(blue)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: AppText.section),
                  ),
                  if (helper != null) ...[
                    const SizedBox(height: 2),
                    Text(helper!, style: AppText.meta),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );
}

UnderlineInputBorder _fieldBorder([BorderSide side = BorderSide.none]) =>
    UnderlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field + 4),
      borderSide: side,
    );

/// Gaya isian standar, senada dengan kolom cari: isi `mist` tanpa tepi,
/// garis bawah hanya muncul saat fokus atau salah.
InputDecoration fieldStyle(String label, {String? hint, Widget? suffixIcon}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      suffixIcon: suffixIcon,
      alignLabelWithHint: true,
      counterText: '',
      errorMaxLines: 2,
      labelStyle: AppText.bodySmall.copyWith(color: muted),
      floatingLabelStyle: AppText.bodySmall.copyWith(
        color: accentBlue,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: AppText.bodySmall.copyWith(color: muted),
      errorStyle: AppText.meta.copyWith(color: danger),
      filled: true,
      fillColor: mist,
      contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      border: _fieldBorder(),
      enabledBorder: _fieldBorder(),
      focusedBorder: _fieldBorder(BorderSide(color: accentBlue, width: 2)),
      errorBorder: _fieldBorder(BorderSide(color: danger)),
      focusedErrorBorder: _fieldBorder(BorderSide(color: danger, width: 2)),
    );

/// Gaya kolom cari: ikon kaca pembesar dan petunjuk singkat.
InputDecoration searchFieldStyle(
  String hint, {
  Widget? suffixIcon,
  Color? focusColor,
}) => InputDecoration(
  hintText: hint,
  hintStyle: AppText.bodySmall.copyWith(color: muted),
  prefixIcon: Icon(Icons.search_rounded, size: 20, color: muted),
  prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 48),
  suffixIcon: suffixIcon,
  filled: true,
  fillColor: fieldFill,
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(vertical: 13),
  border: _searchBorder(BorderSide(color: glassRim)),
  enabledBorder: _searchBorder(BorderSide(color: glassRim)),
  focusedBorder: _searchBorder(
    BorderSide(color: focusColor ?? accentBlue, width: 1.5),
  ),
);

OutlineInputBorder _searchBorder(BorderSide side) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(24),
  borderSide: side,
);

/// Tombol ikon bulat di samping kolom cari (filter, ringkasan, ekspor).
/// Terisi warna aksen bila [active].
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    this.surfaceKey,
    this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
    this.accent,
  });

  /// Kunci bidang bulatnya, tempat warna aktif berada.
  final Key? surfaceKey;
  final Key? buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool active;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent ?? accentBlue;
    return Container(
      key: surfaceKey,
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: active ? accent : pageSurface,
        shape: BoxShape.circle,
        border: Border.fromBorderSide(keyEdge),
        boxShadow: softShadows,
      ),
      child: IconButton(
        key: buttonKey,
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 21),
        color: active ? onColor(accent) : accentBlue,
        disabledColor: muted.withValues(alpha: 0.5),
      ),
    );
  }
}

/// Tombol filter bulat; terisi warna aksen selama ada filter aktif.
class FilterButton extends StatelessWidget {
  const FilterButton({
    super.key,
    this.surfaceKey,
    required this.tooltip,
    required this.onPressed,
    this.activeFilters = 0,
    this.accent,
  });

  /// Kunci bidang bulatnya, tempat warna aktif berada.
  final Key? surfaceKey;
  final String tooltip;
  final VoidCallback onPressed;
  final int activeFilters;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final active = activeFilters > 0;
    return Semantics(
      value: active ? '$activeFilters filter aktif' : null,
      child: RoundIconButton(
        surfaceKey: surfaceKey,
        icon: Icons.tune_rounded,
        tooltip: tooltip,
        onPressed: onPressed,
        active: active,
        accent: accent,
      ),
    );
  }
}

/// Bilah cari dan filter bersama (pola tab Tiket dan Tugas): kolom cari
/// selebar sisa ruang, lalu tombol filter bulat di sebelahnya. Tombol terisi
/// warna aksen selama ada filter aktif.
class SearchFilterBar extends StatelessWidget {
  const SearchFilterBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onFilter,
    this.activeFilters = 0,
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
    this.accent,
    this.fieldKey,
    this.filterKey,
    this.filterTooltip = 'Filter',
    this.action,
  });

  /// Tombol bulat tambahan di kanan filter, misalnya [exportCsvButton].
  final Widget? action;

  final TextEditingController controller;
  final String hint;
  final VoidCallback onFilter;
  final int activeFilters;

  /// Pencarian lokal: dipanggil setiap ketikan.
  final ValueChanged<String>? onChanged;

  /// Pencarian ke server: dipanggil saat menekan cari di keyboard.
  final ValueChanged<String>? onSubmitted;

  /// Dipanggil setelah tombol hapus pencarian mengosongkan kolom.
  final VoidCallback? onCleared;

  final Color? accent;
  final Key? fieldKey;
  final Key? filterKey;
  final String filterTooltip;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => TextField(
              key: fieldKey,
              controller: controller,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              style: AppText.field,
              textInputAction: TextInputAction.search,
              decoration: searchFieldStyle(
                hint,
                focusColor: accent,
                suffixIcon: value.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          controller.clear();
                          onCleared?.call();
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilterButton(
          surfaceKey: filterKey,
          tooltip: filterTooltip,
          onPressed: onFilter,
          activeFilters: activeFilters,
          accent: accent,
        ),
        if (action case final action?) ...[const SizedBox(width: 8), action],
      ],
    );
  }
}

/// Satu kelompok di lembar filter: judul, lalu "Semua" dan tiap pilihan.
class FilterGroup<T> extends StatelessWidget {
  const FilterGroup({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.label,
    required this.onSelect,
    this.allLabel = 'Semua',
    this.optionKey,
  });

  final String title;
  final List<T> options;
  final T? selected;
  final String Function(T) label;
  final ValueChanged<T?> onSelect;

  /// Null bila kelompok ini wajib memilih salah satu (tanpa "Semua").
  final String? allLabel;
  final Key Function(T)? optionKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.section),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 0,
          children: [
            if (allLabel case final all?)
              FilterChoiceChip(
                label: all,
                selected: selected == null,
                onSelected: () => onSelect(null),
              ),
            for (final option in options)
              FilterChoiceChip(
                key: optionKey?.call(option),
                label: label(option),
                selected: selected == option,
                onSelected: () => onSelect(option),
              ),
          ],
        ),
      ],
    ),
  );
}

/// Tombol bawah lembar filter: Atur ulang dan Terapkan.
class FilterSheetActions extends StatelessWidget {
  const FilterSheetActions({
    super.key,
    required this.onReset,
    required this.onApply,
  });

  final VoidCallback onReset;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: onReset,
          style: secondaryButton(),
          child: const Text('Atur ulang'),
        ),
      ),
      Expanded(
        child: FilledButton(
          key: const ValueKey('filter-apply'),
          onPressed: onApply,
          style: primaryButton(),
          child: const Text('Terapkan'),
        ),
      ),
    ],
  );
}

/// Ekspor CSV di [SearchFilterBar]; mati selama tidak ada yang bisa diekspor.
Widget exportCsvButton(VoidCallback? onPressed) => RoundIconButton(
  icon: Icons.file_download_outlined,
  tooltip: 'Ekspor CSV',
  onPressed: onPressed,
);

/// Tombol bulat berlabel untuk aksi utama di atas halaman.
class RoundAction extends StatelessWidget {
  const RoundAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            // Sama dengan tombol ikon lain ([glassCircle]): putih, ikon biru.
            Material(
              color: pageSurface,
              shape: CircleBorder(side: keyEdge),
              elevation: 2,
              shadowColor: cardShadow,
              child: SizedBox.square(
                dimension: 52,
                child: Icon(icon, color: accentBlue, size: 22),
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: AppText.meta, textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}

/// Baris merah untuk hal yang perlu ditindak, dengan jumlahnya.
class AlertRow extends StatelessWidget {
  const AlertRow({
    super.key,
    required this.icon,
    required this.label,
    required this.count,
    required this.countLabel,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final String countLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: alertRed,
    borderRadius: BorderRadius.circular(AppRadius.compact),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.compact),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            spacing: 8,
            children: [
              Icon(icon, size: 18, color: Colors.white),
              Expanded(
                child: Text(
                  label,
                  style: AppText.bodySmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              CountBadge(
                count,
                label: countLabel,
                onColor: true,
                textColor: alertRed,
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Colors.white,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Menumbuhkan grafik dari nol saat pertama tampil.
class Grow extends StatelessWidget {
  const Grow({super.key, required this.builder});

  final Widget Function(double progress) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 800),
    curve: Curves.easeOutCubic,
    builder: (context, progress, _) => builder(progress),
  );
}

/// Bilah jumlah barang per kelompok (departemen, perusahaan), terbanyak di
/// atas.
class CountBars extends StatelessWidget {
  const CountBars({super.key, required this.counts});

  final Map<String, int> counts;

  static List<Color> get _palette => [blue, apricot, vivid(success), navy];

  @override
  Widget build(BuildContext context) {
    final rows = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final most = rows.first.value;
    return InfoCard(
      children: [
        for (final (index, MapEntry(key: unit, value: count)) in rows.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : 14),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          unit,
                          style: AppText.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text('$count barang', style: AppText.meta),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ExcludeSemantics(
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: mist,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      alignment: Alignment.centerLeft,
                      child: Grow(
                        builder: (progress) => FractionallySizedBox(
                          widthFactor: progress * count / most,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: _palette[index % _palette.length],
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Pilihan tarik-turun yang serupa dengan isian teks. Dipakai untuk semua
/// pilihan di dalam form; chip hanya untuk lembar filter.
class AppDropdownField<T> extends StatefulWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.items,
    required this.itemLabel,
    this.initialValue,
    this.errorText,
    this.onChanged,
    this.onSaved,
    this.validator,
  });

  final String label;
  final List<T> items;
  final String Function(T) itemLabel;

  /// Nilai yang tidak ada di [items] ditampilkan sebagai belum dipilih.
  final T? initialValue;

  /// Kesalahan dari server; kesalahan [validator] didahulukan.
  final String? errorText;
  final ValueChanged<T?>? onChanged;
  final FormFieldSetter<T>? onSaved;
  final FormFieldValidator<T>? validator;

  @override
  State<AppDropdownField<T>> createState() => _AppDropdownFieldState<T>();
}

class _AppDropdownFieldState<T> extends State<AppDropdownField<T>> {
  late T? _value = widget.initialValue;

  @override
  void didUpdateWidget(AppDropdownField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue) {
      _value = widget.initialValue;
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    // Sorotan pilihan aktif memakai biru muda aplikasi, bukan abu-abu.
    data: Theme.of(context).copyWith(focusColor: softBlue),
    // Menu selebar isiannya.
    child: ButtonTheme(alignedDropdown: true, child: _field()),
  );

  Widget _field() => DropdownButtonFormField<T>(
    initialValue: widget.items.contains(widget.initialValue)
        ? widget.initialValue
        : null,
    isExpanded: true,
    decoration: fieldStyle(widget.label)
        .copyWith(errorText: widget.errorText, alignLabelWithHint: false),
    style: AppText.field,
    dropdownColor: pageSurface,
    borderRadius: BorderRadius.circular(AppRadius.field),
    menuMaxHeight: 360,
    icon: Icon(Icons.keyboard_arrow_down_rounded, color: muted),
    selectedItemBuilder: (_) => [
      for (final item in widget.items)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            widget.itemLabel(item),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    items: [
      for (final item in widget.items)
        DropdownMenuItem(
          value: item,
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  widget.itemLabel(item),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: item == _value
                      ? AppText.field.copyWith(
                          color: accentBlue,
                          fontWeight: FontWeight.w600,
                        )
                      : null,
                ),
              ),
              if (item == _value)
                Icon(Icons.check_rounded, size: 20, color: accentBlue),
            ],
          ),
        ),
    ],
    onChanged: (value) {
      setState(() => _value = value);
      widget.onChanged?.call(value);
    },
    onSaved: widget.onSaved,
    validator: widget.validator,
  );
}

/// Seperti [AppDropdownField], tetapi boleh memilih beberapa sekaligus.
/// Menu tetap terbuka selama memilih.
class AppMultiDropdownField<T> extends StatefulWidget {
  const AppMultiDropdownField({
    super.key,
    required this.label,
    required this.items,
    required this.itemLabel,
    required this.selected,
    required this.onToggle,
  });

  final String label;
  final List<T> items;
  final String Function(T) itemLabel;
  final Set<T> selected;
  final ValueChanged<T> onToggle;

  @override
  State<AppMultiDropdownField<T>> createState() =>
      _AppMultiDropdownFieldState<T>();
}

class _AppMultiDropdownFieldState<T> extends State<AppMultiDropdownField<T>> {
  final _menu = MenuController();

  void _toggleMenu() {
    if (_menu.isOpen) {
      _menu.close();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
      _menu.open();
    }
  }

  @override
  Widget build(BuildContext context) {
    final chosen = [
      for (final item in widget.items)
        if (widget.selected.contains(item)) widget.itemLabel(item),
    ].join(', ');
    return LayoutBuilder(
      builder: (context, box) => MenuAnchor(
        controller: _menu,
        alignmentOffset: const Offset(0, 4),
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(pageSurface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.field),
            ),
          ),
        ),
        menuChildren: [
          for (final item in widget.items)
            SizedBox(
              width: box.maxWidth,
              child: CheckboxMenuButton(
                value: widget.selected.contains(item),
                closeOnActivate: false,
                onChanged: (_) => widget.onToggle(item),
                style: MenuItemButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  textStyle: AppText.field,
                  foregroundColor: ink,
                ),
                child: Text(widget.itemLabel(item)),
              ),
            ),
        ],
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: _toggleMenu,
            borderRadius: BorderRadius.circular(AppRadius.field),
            child: InputDecorator(
              isEmpty: chosen.isEmpty,
              decoration: fieldStyle(
                widget.label,
                suffixIcon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: muted,
                ),
              ),
              child: Text(chosen, style: AppText.field),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menggulir ke isian pertama yang belum benar; true bila semuanya benar.
bool validateForm(GlobalKey<FormState> form) {
  final invalid = form.currentState!.validateGranularly();
  if (invalid.isEmpty) return true;
  Scrollable.ensureVisible(
    invalid.first.context,
    alignment: 0.1,
    duration: const Duration(milliseconds: 160),
  );
  return false;
}

/// Menjalankan animasi 0 → 1 saat widget pertama kali masuk layar, bukan saat
/// halaman dibuka, agar grafik di bawah lipatan tetap terlihat tumbuh.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.builder});

  final Widget Function(BuildContext context, double progress) builder;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_check);
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_check);
    if (MediaQuery.disableAnimationsOf(context)) _animation.value = 1;
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (!mounted || !_animation.isDismissed) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < MediaQuery.sizeOf(context).height - 90) _animation.forward();
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _animation,
    builder: (context, _) => widget.builder(
      context,
      Curves.easeOutCubic.transform(_animation.value),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.slices, required this.progress});

  final List<({Color color, int value})> slices;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) =>
      paintRing(canvas, size, slices: slices, progress: progress, track: mist);

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.slices != slices;
}

/// Kartu donat: satu-satunya bentuk grafik lingkaran di Beranda dan tab
/// Pinjam. Kartu putih agar warna palet tampil tegas, cincin di kiri, legenda berangka di kanan.
class RingCard extends StatelessWidget {
  const RingCard({
    super.key,
    required this.title,
    required this.value,
    required this.caption,
    required this.slices,
    this.figures = const [],
  });

  final String title;

  /// Angka di tengah cincin, dengan [caption] di bawahnya.
  final int value;
  final String caption;
  final List<({String label, Color color, int value})> slices;

  /// Angka pendamping di bawah garis.
  final List<({String label, int value})> figures;

  Widget _ring() => Semantics(
    label: '$title: $value $caption',
    excludeSemantics: true,
    child: SizedBox.square(
      dimension: 112,
      child: Reveal(
        builder: (context, progress) => CustomPaint(
          painter: _RingPainter(
            slices: [
              for (final slice in slices)
                (color: slice.color, value: slice.value),
            ],
            progress: progress,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CountUp(
                  value,
                  style: AppText.figure.copyWith(
                    color: ink,
                    fontSize: 30,
                    height: 1.1,
                  ),
                ),
                Text(caption, style: AppText.meta.copyWith(color: ink)),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _legend() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: AppText.section.copyWith(color: ink)),
      const SizedBox(height: 6),
      for (final slice in slices)
        Padding(
          key: ValueKey('ring-${slice.label}'),
          padding: const EdgeInsets.only(top: 4),
          child: MergeSemantics(
            child: Row(
              spacing: 8,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: slice.color,
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.square(dimension: 10),
                ),
                Expanded(
                  child: Text(
                    slice.label,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.meta.copyWith(color: ink),
                  ),
                ),
                Text(
                  '${slice.value}',
                  style: AppText.action.copyWith(color: ink),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _figure(String label, int value) => Expanded(
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: AppText.figure.copyWith(color: ink, fontSize: 26),
          ),
          const SizedBox(height: 4),
          Text(label, style: AppText.meta.copyWith(color: ink)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Material(
    color: fieldFill,
    elevation: cardElevation,
    shadowColor: cardShadow,
    shape: raisedShape(AppRadius.overview),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Server bisa tidak mengirim hitungan per status.
          if (slices.isNotEmpty)
            Row(
              spacing: 16,
              children: [
                _ring(),
                Expanded(child: _legend()),
              ],
            ),
          if (figures.isNotEmpty) ...[
            if (slices.isNotEmpty) Divider(height: 28, color: ticketLine),
            Row(
              children: [
                for (final figure in figures)
                  _figure(figure.label, figure.value),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

/// Tombol plus bulat di kanan bawah: Beranda, tab Tiket, dan tab Pinjam.
class AddButton extends StatelessWidget {
  const AddButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.isOpen = false,
  });

  final String tooltip;
  final VoidCallback onPressed;

  /// Menu tombol ini sedang terbuka: tanda plus berputar menjadi silang.
  final bool isOpen;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: blue,
      foregroundColor: onColor(blue),
      side: rimSide,
      fixedSize: const Size.square(52),
      elevation: 3,
    ),
    icon: AnimatedRotation(
      turns: isOpen ? 0.125 : 0,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 320),
      child: const Icon(Icons.add_rounded, size: 28),
    ),
  );
}

/// Pilihan filter berbentuk pil: aktif terisi biru, sisanya abu muda.
class FilterChoiceChip extends StatelessWidget {
  const FilterChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    showCheckmark: false,
    avatar: icon == null
        ? null
        : Icon(icon, size: 16, color: selected ? onColor(blue) : muted),
    label: Text(label),
    selected: selected,
    onSelected: (_) => onSelected(),
    backgroundColor: fieldFill,
    selectedColor: blue,
    side: BorderSide(color: selected ? blue : ruleStrong),
    shape: const StadiumBorder(),
    labelStyle: AppText.action.copyWith(color: selected ? onColor(blue) : ink),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
  );
}

// ---------------------------------------------------------------------------
// Tombol
// ---------------------------------------------------------------------------

/// Tombol pil bertekstur: bayangan berwarna di bawah dan kilap tipis di atas
/// (kilapnya dipasang di tema, `buttonSheen`).
const _pill = StadiumBorder();

/// Kilap tipis dari atas, agar tombol terasa timbul.
Widget buttonSheen(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) => DecoratedBox(
  decoration: ShapeDecoration(
    shape: const StadiumBorder(),
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.center,
      colors: [
        Colors.white.withValues(
          alpha: states.contains(WidgetState.disabled) ? 0 : 0.14,
        ),
        Colors.white.withValues(alpha: 0),
      ],
    ),
  ),
  child: child,
);

ButtonStyle _filled(Color color, Size minimumSize, EdgeInsets? padding) =>
    FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: onColor(color),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.2),
      disabledBackgroundColor: paperSunken,
      disabledForegroundColor: muted,
      minimumSize: minimumSize,
      padding: padding,
      textStyle: AppText.action.copyWith(fontSize: 14),
      shape: _pill,
    );

ButtonStyle _outlined(Color color, Size minimumSize, EdgeInsets? padding) =>
    OutlinedButton.styleFrom(
      foregroundColor: color,
      backgroundColor: fieldFill,
      side: BorderSide(color: ruleStrong),
      minimumSize: minimumSize,
      padding: padding,
      textStyle: AppText.action.copyWith(fontSize: 14),
      shape: _pill,
    );

/// Tombol Kamera dan Galeri: bidang biru muda yang lega, bukan garis tepi.
ButtonStyle get photoButton => FilledButton.styleFrom(
  backgroundColor: softBlue,
  foregroundColor: blue,
  minimumSize: const Size(0, 64),
  shape: panelShape(cut: AppRadius.compact),
  textStyle: AppText.action,
  // Tanpa kilap tema: bentuknya bukan pil.
  backgroundBuilder: (context, states, child) => child!,
);

/// Aksi utama selebar wadah.
ButtonStyle primaryButton([Color? color]) =>
    _filled(color ?? accentBlue, const Size.fromHeight(48), null);

/// Aksi pendamping.
ButtonStyle secondaryButton([Color? color]) =>
    _outlined(color ?? accentBlue, const Size.fromHeight(48), null);

/// Tombol selebar teksnya, untuk bilah aksi.
ButtonStyle compactButton([Color? color]) => _filled(
  color ?? accentBlue,
  const Size(0, 46),
  const EdgeInsets.symmetric(horizontal: 14),
);

ButtonStyle compactOutlinedButton([Color? color]) => _outlined(
  color ?? accentBlue,
  const Size(0, 46),
  const EdgeInsets.symmetric(horizontal: 12),
);

/// Tombol ikon pendamping (misalnya chat), bulat seperti tombol pil.
ButtonStyle iconKeyButton([Color? color]) =>
    glassCircle(size: 46, color: color);

// ---------------------------------------------------------------------------
// Dialog konfirmasi
// ---------------------------------------------------------------------------

/// Kartu konfirmasi di tengah layar untuk aksi yang tidak boleh terjadi karena
/// salah pencet. True hanya bila tombol [action] ditekan.
Future<bool> confirmDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String action,
}) async {
  final still = MediaQuery.disableAnimationsOf(context);
  final confirmed = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Batal',
    // Di tema gelap, lapisan slate justru membuat halaman tampak abu-abu.
    barrierColor: palette.brightness == Brightness.dark
        ? softShadow
        : processingScrim,
    transitionDuration: still
        ? Duration.zero
        : const Duration(milliseconds: 200),
    pageBuilder: (context, _, _) => _ConfirmCard(
      icon: icon,
      title: title,
      message: message,
      action: action,
    ),
    transitionBuilder: (context, animation, _, child) {
      final eased = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: eased,
        child: ScaleTransition(
          scale: Tween(begin: 0.94, end: 1.0).animate(eased),
          child: child,
        ),
      );
    },
  );
  return confirmed ?? false;
}

class _ConfirmCard extends StatelessWidget {
  const _ConfirmCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final String action;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(pageInset),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: title,
            child: Material(
              key: const ValueKey('confirm-dialog'),
              color: Color.alphaBlend(fieldFill, pageSurface),
              shape: panelShape().copyWith(side: BorderSide(color: glassRim)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: dangerTint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 28, color: vivid(danger)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppText.intro,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: AppText.meta,
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context, false),
                            style: secondaryButton().copyWith(
                              padding: const WidgetStatePropertyAll(
                                EdgeInsets.symmetric(horizontal: 8),
                              ),
                            ),
                            child: const Text('Batal'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: primaryButton(danger).copyWith(
                              // Berjejer di layar sempit: teksnya tetap satu baris.
                              padding: const WidgetStatePropertyAll(
                                EdgeInsets.symmetric(horizontal: 8),
                              ),
                            ),
                            child: Text(action, textAlign: TextAlign.center),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Lembar bawah
// ---------------------------------------------------------------------------

/// Bingkai lembar bawah: sama untuk semua isian.
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.title,
    this.subtitle,
    this.highlight,
    this.surfaceKey,
    this.footer,
    required this.children,
  });

  /// Aksi yang tetap terlihat di bawah saat isi lembar digulir.
  final Widget? footer;

  final String title;
  final String? subtitle;

  /// Nomor tiket atau work order yang ditandai di judul dan subjudul.
  final String? highlight;
  final Key? surfaceKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: ClipRSuperellipse(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
      // Pekat: bila tembus pandang, lapisan gelap di belakangnya membuat
      // lembar tampak abu-abu.
      child: ColoredBox(
        key: surfaceKey,
        color: pageSurface,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.88,
              maxWidth: pageMaxWidth,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 10, 12, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: ruleStrong,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Semantics(
                                      header: true,
                                      child: HighlightText(
                                        title,
                                        highlight: highlight,
                                        style: AppText.intro,
                                      ),
                                    ),
                                    if (subtitle != null) ...[
                                      const SizedBox(height: 4),
                                      HighlightText(
                                        subtitle!,
                                        highlight: highlight,
                                        style: AppText.meta,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tutup',
                              onPressed: () => Navigator.pop(context),
                              style: glassCircle(size: 40),
                              icon: const Icon(Icons.close_rounded, size: 20),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: children,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (footer case final footer?)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: ticketLine)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: footer,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<T?> showSheet<T>(BuildContext context, Widget sheet) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    );

// ---------------------------------------------------------------------------
// Keadaan kosong dan pesan
// ---------------------------------------------------------------------------

/// [EmptyCard] untuk satu halaman penuh: di atas, dengan jarak tepi halaman.
/// Di dalam daftar atau seksi yang sudah berjarak, pakai [EmptyCard].
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.card});

  final EmptyCard card;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: pagePadding.copyWith(top: 12),
    child: card,
  );
}

/// Satu-satunya tampilan "tidak ada informasi": data kosong, hasil pencarian
/// kosong, dan gagal dimuat (dengan aksi).
class EmptyCard extends StatelessWidget {
  const EmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(16, 20, 16, actionLabel == null ? 20 : 8),
    decoration: cardSurface,
    child: Column(
      children: [
        // Lingkaran berlapis memberi titik fokus tanpa ilustrasi.
        ExcludeSemantics(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: blue.withValues(alpha: 0.08),
            ),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: softBlue,
              ),
              child: Icon(icon, size: 26, color: blue),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppText.cardTitle.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(message, textAlign: TextAlign.center, style: AppText.meta),
        if (actionLabel case final label?) ...[
          const SizedBox(height: 4),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: accentBlue,
              minimumSize: const Size(0, 44),
              textStyle: AppText.action,
            ),
            child: Text(label),
          ),
        ],
      ],
    ),
  );
}

/// Pop-up singkat yang turun dari atas layar: biru untuk hasil yang berhasil
/// atau kabar biasa. Kegagalan memakai [showError].
void showMessage(BuildContext context, String message, {String? highlight}) =>
    _showTopMessage(context, message, highlight: highlight);

/// Seperti [showMessage], berwarna merah, untuk aksi yang gagal.
void showError(BuildContext context, String message) =>
    _showTopMessage(context, message, failed: true);

/// Hanya satu pop-up yang tampil; yang baru menggantikan yang lama.
OverlayEntry? _topMessage;

void _showTopMessage(
  BuildContext context,
  String message, {
  String? highlight,
  bool failed = false,
}) {
  // Overlay teratas, agar tetap tampil saat halaman di bawahnya ditutup.
  final overlay = Overlay.of(context, rootOverlay: true);
  if (_topMessage case final shown? when shown.mounted) shown.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _TopMessage(
      message: message,
      highlight: highlight,
      failed: failed,
      onClosed: () {
        if (entry.mounted) entry.remove();
        if (_topMessage == entry) _topMessage = null;
      },
    ),
  );
  _topMessage = entry;
  overlay.insert(entry);
}

class _TopMessage extends StatefulWidget {
  const _TopMessage({
    required this.message,
    required this.highlight,
    required this.failed,
    required this.onClosed,
  });

  final String message;
  final String? highlight;
  final bool failed;
  final VoidCallback onClosed;

  @override
  State<_TopMessage> createState() => _TopMessageState();
}

class _TopMessageState extends State<_TopMessage>
    with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer != null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _slide.value = 1;
    } else {
      _slide.forward();
    }
    _timer = Timer(const Duration(seconds: 4), _close);
  }

  Future<void> _close() async {
    _timer?.cancel();
    if (!MediaQuery.disableAnimationsOf(context)) await _slide.reverse();
    if (mounted) widget.onClosed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    top: MediaQuery.paddingOf(context).top + 8,
    left: 16,
    right: 16,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, -2),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: _slide, curve: Curves.easeOutCubic)),
      child: Dismissible(
        key: const ValueKey('top-message'),
        direction: DismissDirection.up,
        onDismissed: (_) => widget.onClosed(),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Material(
            color: widget.failed ? alertRed : AppPalette.light.blue,
            elevation: 4,
            shadowColor: cardShadow,
            borderRadius: BorderRadius.circular(AppRadius.card),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _close,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        widget.failed
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    Expanded(
                      child: HighlightText(
                        widget.message,
                        highlight: widget.highlight,
                        onDark: true,
                        style: AppText.meta.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Lembar bawah untuk meminta satu isian teks; null bila dibatalkan.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  required String action,
  Color? actionColor,
  String? number,
}) => showSheet<String>(
  context,
  _TextSheet(
    title: title,
    label: label,
    action: action,
    actionColor: actionColor,
    number: number,
  ),
);

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.label,
    required this.action,
    required this.actionColor,
    this.number,
  });

  final String title;
  final String label;
  final String action;
  final Color? actionColor;

  /// Nomor tiket yang sedang ditindak.
  final String? number;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = 'Bagian ini wajib diisi.');
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: widget.title,
    subtitle: widget.number == null ? null : 'Nomor ${widget.number}',
    highlight: widget.number,
    children: [
      TextField(
        controller: _controller,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        style: AppText.field,
        textCapitalization: TextCapitalization.sentences,
        decoration: fieldStyle(widget.label).copyWith(errorText: _error),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _save,
        style: primaryButton(widget.actionColor),
        child: Text(widget.action),
      ),
    ],
  );
}

/// Skeleton daftar tiket: denyut halus, diam bila animasi dimatikan.
class ListSkeleton extends StatefulWidget {
  const ListSkeleton({super.key});

  @override
  State<ListSkeleton> createState() => _ListSkeletonState();
}

class _ListSkeletonState extends State<ListSkeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 1;
    } else {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _bar(double width) => Container(
    width: width,
    height: 10,
    margin: const EdgeInsets.symmetric(vertical: 5),
    decoration: BoxDecoration(
      color: ticketLine,
      borderRadius: BorderRadius.circular(5),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat daftar',
    child: FadeTransition(
      opacity: _pulse.drive(Tween(begin: 0.5, end: 1)),
      child: Panel(
        children: [
          for (var row = 0; row < 4; row++)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_bar(180), _bar(260), _bar(90)],
              ),
            ),
        ],
      ),
    ),
  );
}

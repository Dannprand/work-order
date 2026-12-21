import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';

/// Status yang dipakai server selalu tampil; yang lain hanya bila ada.
const _alwaysShown = [
  TicketStatus.open,
  TicketStatus.active,
  TicketStatus.done,
];

/// Tombol bulat kecil di samping filter. Saat diketuk, ringkasan jumlah per
/// status meletup dari tombolnya. Yang dihitung seluruh daftar, bukan hasil
/// filter.
class RequestCountButton extends StatelessWidget {
  const RequestCountButton({
    super.key,
    required this.tickets,
    required this.noun,
    required this.accent,
  });

  final List<HelpdeskTicket> tickets;

  /// "tiket" atau "tugas".
  final String noun;
  final Color accent;

  void _show(BuildContext context) {
    final box = context.findRenderObject()! as RenderBox;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    final still = MediaQuery.disableAnimationsOf(context);
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup ringkasan',
      barrierColor: const Color(0x1f2f353c),
      transitionDuration: Duration(milliseconds: still ? 0 : 220),
      pageBuilder: (context, _, _) {
        final screen = MediaQuery.sizeOf(context);
        return Stack(
          children: [
            Positioned(
              top: anchor.bottom + 8,
              right: screen.width - anchor.right,
              bottom: 16,
              width: 240,
              child: Align(
                alignment: Alignment.topRight,
                child: _CountCard(tickets: tickets, noun: noun),
              ),
            ),
          ],
        );
      },
      transitionBuilder: (context, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          // Kira-kira posisi tombol, agar kartu terasa keluar dari sana.
          alignment: Alignment(
            anchor.center.dx / MediaQuery.sizeOf(context).width * 2 - 1,
            anchor.bottom / MediaQuery.sizeOf(context).height * 2 - 1,
          ),
          scale: Tween(begin: 0.6, end: 1.0).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutBack,
              reverseCurve: Curves.easeInCubic,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      color: mist,
      shape: BoxShape.circle,
      border: Border.all(color: glassRim),
      boxShadow: softShadows,
    ),
    child: IconButton(
      key: const ValueKey('request-count-button'),
      tooltip: 'Ringkasan jumlah $noun',
      onPressed: () => _show(context),
      icon: const Icon(Icons.bar_chart_rounded, size: 22),
      color: accent,
    ),
  );
}

/// Kartu ringkasan: donat mini berisi total, lalu satu baris per status
/// dengan batang proporsi terhadap total.
class _CountCard extends StatelessWidget {
  const _CountCard({required this.tickets, required this.noun});

  final List<HelpdeskTicket> tickets;
  final String noun;

  @override
  Widget build(BuildContext context) {
    int count(TicketStatus status) =>
        tickets.where((ticket) => ticket.status == status).length;
    final shown = [
      for (final status in TicketStatus.values)
        if (_alwaysShown.contains(status) || count(status) > 0) status,
    ];
    final total = tickets.length;
    return Material(
      key: const ValueKey('request-count-card'),
      color: pageSurface,
      elevation: 6,
      shadowColor: cardShadow,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Row(
                spacing: 14,
                children: [
                  ExcludeSemantics(
                    child: CustomPaint(
                      size: const Size.square(64),
                      painter: _DonutPainter(
                        slices: [
                          for (final status in shown)
                            (count(status), status.color),
                        ],
                        track: ruleStrong,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$total', style: AppText.figure),
                        Text('Total $noun', style: AppText.meta),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            cardDivider,
            for (final status in shown)
              _CountRow(
                label: status.label,
                icon: status.icon,
                color: status.color,
                count: count(status),
                share: total == 0 ? 0 : count(status) / total,
              ),
          ],
        ),
      ),
    );
  }
}

/// Cincin tipis terbagi per status; kosong digambar sebagai cincin polos.
class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.slices, required this.track});

  final List<(int, Color)> slices;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.$1);
    if (total == 0) return;
    // Celah kecil antar irisan, kecuali bila hanya ada satu irisan.
    final used = slices.where((slice) => slice.$1 > 0).length;
    final gap = used > 1 ? 0.07 : 0.0;
    var start = -math.pi / 2;
    for (final (count, color) in slices) {
      if (count == 0) continue;
      final sweep = math.pi * 2 * count / total;
      canvas.drawArc(
        rect,
        start + gap / 2,
        math.max(0.01, sweep - gap),
        false,
        paint..color = color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.track != track ||
      old.slices.length != slices.length ||
      Iterable.generate(slices.length)
          .any((index) => old.slices[index] != slices[index]);
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.share,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color color;

  /// Bagian dari total, 0 sampai 1.
  final double share;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        children: [
          Row(
            spacing: 8,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 16, color: color)),
              Expanded(child: Text(label, style: AppText.bodySmall)),
              CountBadge(count, label: label),
            ],
          ),
          const SizedBox(height: 5),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Stack(
                children: [
                  Container(height: 5, color: ruleStrong),
                  FractionallySizedBox(
                    widthFactor: share.clamp(0.0, 1.0),
                    child: Container(height: 5, color: color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

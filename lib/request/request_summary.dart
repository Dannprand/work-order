import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';

/// Kartu angka yang digeser ke samping, seperti kartu saldo Wise: total,
/// lalu tiga status yang membuka daftar tersaring saat diketuk (Beranda).
class RequestSummary extends StatelessWidget {
  const RequestSummary({
    super.key,
    required this.heading,
    required this.total,
    required this.counts,
    required this.onStatus,
    this.personal = false,
  });

  /// Keterangan di kartu total.
  final Widget heading;
  final int total;
  final Map<TicketStatus, int> counts;
  final ValueChanged<TicketStatus> onStatus;

  /// Beranda pemohon: susunan sama dengan milik staf, tetapi kartu statusnya
  /// terang dan kartu total memuat bilah sebaran, sebagai pembeda.
  final bool personal;

  /// Bagian tiap status dari total, dalam satu garis.
  Widget _shareBar() => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppCorner.corner),
        child: ColoredBox(
          color: Colors.white.withValues(alpha: 0.16),
          child: SizedBox(
            height: 8,
            child: Row(
              spacing: 2,
              children: [
                for (final (status, color) in [
                  (TicketStatus.open, apricot),
                  (TicketStatus.active, slateSignal),
                  (TicketStatus.done, slateSuccess),
                ])
                  if ((counts[status] ?? 0) > 0)
                    Expanded(
                      flex: counts[status]!,
                      child: ColoredBox(
                        color: color,
                        child: const SizedBox.expand(),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(pageInset, 2, pageInset, 8),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          _FigureCard(
            width: 176,
            color: deepFill(blue),
            top: DefaultTextStyle.merge(
              style: AppText.meta.copyWith(color: Colors.white),
              child: heading,
            ),
            bottom: [
              CountUp(
                total,
                style: AppText.figure.copyWith(
                  color: Colors.white,
                  fontSize: 40,
                ),
              ),
              if (personal) _shareBar(),
            ],
          ),
          for (final status in const [
            TicketStatus.open,
            TicketStatus.active,
            TicketStatus.done,
          ])
            Semantics(
              button: true,
              label: '${counts[status]} ${status.label.toLowerCase()}',
              excludeSemantics: true,
              child: _FigureCard(
                key: ValueKey('home-status-${status.name}'),
                width: 118,
                color: personal ? pageSurface : status.tint,
                onTap: () => onStatus(status),
                top: Align(
                  alignment: Alignment.centerLeft,
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: personal ? status.tint : pageSurface,
                    child: Icon(status.icon, size: 18, color: status.color),
                  ),
                ),
                bottom: [
                  Text(
                    status.label,
                    style: AppText.meta.copyWith(
                      color: status.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${counts[status]}',
                    style: personal
                        ? AppText.figure.copyWith(color: status.color)
                        : AppText.figure,
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _FigureCard extends StatelessWidget {
  const _FigureCard({
    super.key,
    required this.width,
    required this.color,
    required this.top,
    required this.bottom,
    this.onTap,
  });

  final double width;
  final Color color;
  final Widget top;
  final List<Widget> bottom;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Material(
      color: color,
      elevation: cardElevation,
      shadowColor: cardShadow,
      shape: raisedShape(AppRadius.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              top,
              // Jarak tetap agar angka selalu di dasar kartu.
              const SizedBox(height: 16),
              const Spacer(),
              ...bottom,
            ],
          ),
        ),
      ),
    ),
  );
}

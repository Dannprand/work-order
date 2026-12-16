import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';

/// Kartu angka yang digeser ke samping, seperti kartu saldo Wise: total,
/// lalu tiga status yang menyaring atau membuka daftar saat diketuk.
class RequestSummary extends StatelessWidget {
  const RequestSummary({
    super.key,
    required this.heading,
    required this.total,
    required this.counts,
    required this.onStatus,
    this.selected,
  });

  /// Keterangan di kartu total.
  final Widget heading;
  final int total;
  final Map<TicketStatus, int> counts;
  final ValueChanged<TicketStatus> onStatus;

  /// Status yang sedang menyaring daftar.
  final TicketStatus? selected;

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
            color: blue,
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
            ],
          ),
          for (final status in const [
            TicketStatus.open,
            TicketStatus.active,
            TicketStatus.done,
          ])
            Semantics(
              button: true,
              selected: selected == status,
              label: '${counts[status]} ${status.label.toLowerCase()}',
              excludeSemantics: true,
              child: _FigureCard(
                key: ValueKey('home-status-${status.name}'),
                width: 118,
                color: status.tint,
                outline: selected == status ? status.color : null,
                onTap: () => onStatus(status),
                top: Align(
                  alignment: Alignment.centerLeft,
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: pageSurface,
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
                  Text('${counts[status]}', style: AppText.figure),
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
    this.outline,
    this.onTap,
  });

  final double width;
  final Color color;
  final Color? outline;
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
      // Sudut kanan atas lebih besar, seperti tajuk fasad.
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(AppRadius.card),
          topRight: Radius.circular(34),
          bottomLeft: Radius.circular(AppRadius.card),
          bottomRight: Radius.circular(AppRadius.card),
        ),
        side: outline == null
            ? BorderSide.none
            : BorderSide(color: outline!, width: 2),
      ),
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

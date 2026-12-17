import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';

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

class _CountCard extends StatelessWidget {
  const _CountCard({required this.tickets, required this.noun});

  final List<HelpdeskTicket> tickets;
  final String noun;

  /// Status yang dipakai server selalu tampil; yang lain hanya bila ada.
  static const _always = [
    TicketStatus.open,
    TicketStatus.active,
    TicketStatus.done,
  ];

  @override
  Widget build(BuildContext context) {
    int count(TicketStatus status) =>
        tickets.where((ticket) => ticket.status == status).length;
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
          children: [
            _CountRow(label: 'Total $noun', count: tickets.length),
            cardDivider,
            for (final status in TicketStatus.values)
              if (_always.contains(status) || count(status) > 0)
                _CountRow(
                  label: status.label,
                  icon: status.icon,
                  color: status.color,
                  count: count(status),
                ),
          ],
        ),
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.label,
    required this.count,
    this.icon,
    this.color,
  });

  final String label;
  final int count;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        spacing: 8,
        children: [
          if (icon != null)
            ExcludeSemantics(child: Icon(icon, size: 16, color: color)),
          Expanded(
            child: Text(
              label,
              style: icon == null ? AppText.section : AppText.bodySmall,
            ),
          ),
          CountBadge(count, label: label),
        ],
      ),
    ),
  );
}

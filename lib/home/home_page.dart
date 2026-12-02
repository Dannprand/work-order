import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/branding.dart';
import '../request/request_model.dart';
import '../request/request_page.dart';
import '../request/request_widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.onNavigate,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;

  Future<void> _createTicket(BuildContext context) async {
    final request = await showCreateRequestDialog(context);
    if (!context.mounted || request == null) return;
    controller.addRequest(request);
    onNavigate(1);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) {
      final counts = controller.requestCounts;
      return HelpdeskPageFrame(
        title: 'Beranda',
        selectedTab: 0,
        controller: controller,
        onNavigate: onNavigate,
        onCreateTicket: () => _createTicket(context),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 16),
          children: [
            _Overview(
              total: controller.requests.length,
              completed: counts[TicketStatus.done]!,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final status in [
                  TicketStatus.open,
                  TicketStatus.active,
                ]) ...[
                  if (status == TicketStatus.active) const SizedBox(width: 10),
                  Expanded(
                    child: _StatusTile(
                      status: status,
                      count: counts[status]!,
                      onTap: () => onNavigate(1, filter: status),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Tiket terbaru',
                    style: TextStyle(
                      color: ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => onNavigate(1),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                  iconAlignment: IconAlignment.end,
                  label: const Text(
                    'Lihat semua',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
            DecoratedBox(
              decoration: ticketSurface,
              child: Column(
                children: [
                  for (final (index, ticket)
                      in controller.requests.take(3).indexed) ...[
                    if (index > 0)
                      const Divider(
                        height: 1,
                        indent: 55,
                        endIndent: 12,
                        color: ticketLine,
                      ),
                    RequestRow(ticket: ticket, grouped: true),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _Overview extends StatelessWidget {
  const _Overview({required this.total, required this.completed});

  final int total;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : completed / total;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      decoration: ticketSurface.copyWith(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.confirmation_number_outlined,
                      size: 15,
                      color: blue,
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Tiket aktif',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  '${total - completed}',
                  style: const TextStyle(
                    fontSize: 32,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'dari $total tiket',
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Column(
              children: [
                SizedBox.square(
                  dimension: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        backgroundColor: const Color(0xffdce9fb),
                        color: blue,
                        semanticsLabel: 'Tiket selesai',
                      ),
                      Center(
                        child: Text(
                          '${(progress * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Selesai',
                  style: TextStyle(fontSize: 10, color: muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.status,
    required this.count,
    required this.onTap,
  });

  final TicketStatus status;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(18)),
      side: BorderSide(color: ticketLine),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RequestStatusIcon(status: status),
                const Icon(Icons.chevron_right_rounded, size: 17, color: muted),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 22,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              status.label,
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          ],
        ),
      ),
    ),
  );
}

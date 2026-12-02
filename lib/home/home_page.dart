import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/branding.dart';
import '../shared/processing_loading.dart';
import '../request/request_create_page.dart';
import '../request/request_model.dart';
import '../request/request_widgets.dart';

const _latestAssignmentLimit = 6;

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.onNavigate,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;

  Future<void> _createTicket(BuildContext context) async {
    final request = await Navigator.of(context).push<TicketRequest>(
      MaterialPageRoute(builder: (_) => const RequestCreatePage()),
    );
    if (!context.mounted || request == null) return;
    await ProcessingActions.run(context, () {
      controller.addRequest(request);
      onNavigate(1);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) {
      final counts = controller.assignedCounts;
      final latestAssignments = controller.assignedTickets.take(
        _latestAssignmentLimit,
      );
      final hasMoreAssignments =
          controller.assignedTickets.length > _latestAssignmentLimit;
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
              total: controller.assignedTickets.length,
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
                      onTap: () => onNavigate(2, filter: status),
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
                    'Tugas terbaru',
                    style: TextStyle(
                      color: ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (hasMoreAssignments)
                  TextButton.icon(
                    onPressed: () => onNavigate(2),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 14),
                    iconAlignment: IconAlignment.end,
                    label: const Text(
                      'Lihat semua',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Column(
              key: const ValueKey('latest-assignment-list'),
              children: [
                for (final ticket in latestAssignments)
                  _LatestAssignmentCard(ticket: ticket),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class _LatestAssignmentCard extends StatelessWidget {
  const _LatestAssignmentCard({required this.ticket});

  final HelpdeskTicket ticket;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(14),
    decoration: ticketSurface.copyWith(borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ticketCategory(ticket),
                    style: const TextStyle(
                      color: ink,
                      fontSize: 15,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'WO-${ticket.id.toString().padLeft(4, '0')}',
                    style: const TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: ticket.status.tint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                child: Text(
                  ticket.status.label,
                  style: TextStyle(
                    color: ticket.status.color,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Pengadu: ${ticket.requestedBy}',
          style: const TextStyle(
            color: ink,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Departemen: ${ticket.department}',
          style: const TextStyle(color: muted, fontSize: 11),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            formatTicketDate(ticket.createdAt),
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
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
      key: const ValueKey('assigned-task-overview'),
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
                    Icon(Icons.assignment_outlined, size: 15, color: blue),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Tugas masuk hari ini',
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
                  '$total',
                  style: const TextStyle(
                    fontSize: 32,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${total - completed} belum selesai',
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
                        semanticsLabel: 'Tugas selesai',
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
    key: ValueKey('home-status-${status.name}'),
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

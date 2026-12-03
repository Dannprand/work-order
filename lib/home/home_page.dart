import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/processing_loading.dart';
import '../request/request_create_page.dart';
import '../request/request_model.dart';
import '../request/request_widgets.dart';

const _latestAssignmentLimit = 6;

String _todayDateLabel() {
  const weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final today = DateTime.now();
  return '${weekdays[today.weekday - 1]}, ${today.day} ${months[today.month - 1]}';
}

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
          padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 72),
          children: [
            _Overview(
              total: controller.assignedTickets.length,
              open: counts[TicketStatus.open]!,
              active: counts[TicketStatus.active]!,
              completed: counts[TicketStatus.done]!,
            ),
            const SizedBox(height: 14),
            const _SectionLabel(label: 'Status tugas'),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final status in [
                  TicketStatus.open,
                  TicketStatus.active,
                  TicketStatus.done,
                ]) ...[
                  if (status != TicketStatus.open) const SizedBox(width: 8),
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
            const SizedBox(height: 18),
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
            const SizedBox(height: 6),
            DecoratedBox(
              decoration: ticketSurface.copyWith(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                key: const ValueKey('latest-assignment-list'),
                children: [
                  for (final (index, ticket) in latestAssignments.indexed) ...[
                    if (index > 0)
                      const Divider(
                        height: 1,
                        indent: 20,
                        endIndent: 14,
                        color: ticketLine,
                      ),
                    _LatestAssignmentCard(ticket: ticket, grouped: true),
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

class _LatestAssignmentCard extends StatelessWidget {
  const _LatestAssignmentCard({required this.ticket, this.grouped = false});

  final HelpdeskTicket ticket;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(12, 13, 14, 13),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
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

    if (grouped) return content;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: ticketSurface.copyWith(
        borderRadius: BorderRadius.circular(16),
      ),
      child: content,
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.total,
    required this.open,
    required this.active,
    required this.completed,
  });

  final int total;
  final int open;
  final int active;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final statusTotal = open + active + completed;
    int percentageFor(int count) =>
        statusTotal == 0 ? 0 : (count * 100 / statusTotal).round();

    return Container(
      key: const ValueKey('assigned-task-overview'),
      padding: const EdgeInsets.all(18),
      decoration: ticketSurface.copyWith(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      key: const ValueKey('assigned-task-date-heading'),
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Tugas masuk '),
                          TextSpan(
                            text: _todayDateLabel(),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$total',
                      style: const TextStyle(
                        fontSize: 38,
                        height: 0.95,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _OverviewPieChart(
                open: open,
                active: active,
                completed: completed,
                onStatusTap: (status) {
                  final count = switch (status) {
                    TicketStatus.open => open,
                    TicketStatus.active => active,
                    TicketStatus.done => completed,
                  };
                  showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(status.label),
                      content: Text(
                        '${percentageFor(count)}% dari seluruh tugas',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Tutup'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _OverviewChartLegend(
                  label: 'Terbuka',
                  color: _openChartColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _OverviewChartLegend(
                  label: 'Diproses',
                  color: _activeChartColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _OverviewChartLegend(
                  label: 'Selesai',
                  color: _completedChartColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

const _openChartColor = Color(0xff6aa6f7);
const _activeChartColor = Color(0xffffc66d);
const _completedChartColor = Color(0xff68c6a8);

class _OverviewChartLegend extends StatelessWidget {
  const _OverviewChartLegend({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Expanded(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: muted,
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

class _OverviewPieChart extends StatefulWidget {
  const _OverviewPieChart({
    required this.open,
    required this.active,
    required this.completed,
    required this.onStatusTap,
  });

  final int open;
  final int active;
  final int completed;
  final ValueChanged<TicketStatus> onStatusTap;

  @override
  State<_OverviewPieChart> createState() => _OverviewPieChartState();
}

class _OverviewPieChartState extends State<_OverviewPieChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotationController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..forward();
  late final Animation<double> _turns = CurvedAnimation(
    parent: _rotationController,
    curve: Curves.easeOutCubic,
  );

  void _handleTap(TapUpDetails details) {
    final total = widget.open + widget.active + widget.completed;
    if (total == 0) return;

    const dimension = 88.0;
    final center = const Offset(dimension / 2, dimension / 2);
    final offset = details.localPosition - center;
    if (offset.distance > dimension / 2) return;

    var angle =
        math.atan2(offset.dy, offset.dx) +
        math.pi / 2 -
        _turns.value * 2 * math.pi;
    angle = (angle % (2 * math.pi) + 2 * math.pi) % (2 * math.pi);

    final slices = [
      (TicketStatus.open, widget.open),
      (TicketStatus.active, widget.active),
      (TicketStatus.done, widget.completed),
    ];
    var sliceStart = 0.0;
    for (final (status, count) in slices) {
      if (count == 0) continue;

      final sweep = 2 * math.pi * count / total;
      if (angle >= sliceStart && angle < sliceStart + sweep) {
        widget.onStatusTap(status);
        return;
      }
      sliceStart += sweep;
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    key: const ValueKey('overview-pie-chart'),
    dimension: 88,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: _handleTap,
      child: Semantics(
        button: true,
        label: 'Grafik status tugas interaktif',
        child: RotationTransition(
          turns: _turns,
          child: CustomPaint(
            size: const Size.square(88),
            painter: _OverviewPieChartPainter(
              open: widget.open,
              active: widget.active,
              completed: widget.completed,
            ),
          ),
        ),
      ),
    ),
  );
}

class _OverviewPieChartPainter extends CustomPainter {
  const _OverviewPieChartPainter({
    required this.open,
    required this.active,
    required this.completed,
  });

  final int open;
  final int active;
  final int completed;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final total = open + active + completed;
    final bounds = Rect.fromCircle(center: center, radius: radius);

    if (total == 0) {
      canvas.drawCircle(center, radius, Paint()..color = ticketLine);
      return;
    }

    final values = [open, active, completed];
    const colors = [_openChartColor, _activeChartColor, _completedChartColor];
    var startAngle = -math.pi / 2;
    for (var index = 0; index < values.length; index++) {
      final value = values[index];
      if (value == 0) continue;

      final sweepAngle = 2 * math.pi * value / total;
      canvas.drawArc(
        bounds,
        startAngle,
        sweepAngle,
        true,
        Paint()..color = colors[index],
      );
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(_OverviewPieChartPainter oldDelegate) =>
      open != oldDelegate.open ||
      active != oldDelegate.active ||
      completed != oldDelegate.completed;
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
        padding: const EdgeInsets.fromLTRB(11, 11, 10, 10),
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
            const SizedBox(height: 12),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 24,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 2),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      color: ink,
      fontSize: 13,
      fontWeight: FontWeight.w800,
    ),
  );
}

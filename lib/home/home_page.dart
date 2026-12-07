import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../loan/loan_model.dart';
import '../loan/loan_pages.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import '../request/request_widgets.dart';
import '../services/service_model.dart';
import '../services/service_pages.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';

const _latestAssignmentLimit = 6;
const _myTicketLimit = 3;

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

  Future<void> _createTicket(BuildContext context, [ServiceUnit? unit]) =>
      startNewTicket(
        context,
        controller,
        unit: unit,
        onCreated: () => onNavigate(1),
      );

  void _openTicket(BuildContext context, HelpdeskTicket ticket, bool task) =>
      pushPage(
        context,
        RequestDetailPage(
          controller: controller,
          ticket: ticket,
          isAssignedTask: task,
        ),
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) {
      final counts = controller.assignedCounts;
      // Yang menunggu konfirmasi saya didahulukan.
      final running = controller.requests.where((t) => t.isRunning);
      final myRunning = [
        ...running.where((t) => t.status == TicketStatus.waitingConfirm),
        ...running.where((t) => t.status != TicketStatus.waitingConfirm),
      ];
      final latestAssignments = controller.assignedTickets.take(
        _latestAssignmentLimit,
      );
      final hasMoreAssignments =
          controller.assignedTickets.length > _latestAssignmentLimit;
      final myLoans = controller.myLoans
          .where(
            (loan) =>
                loan.status != LoanStatus.returned &&
                loan.status != LoanStatus.rejected,
          )
          .toList();
      return HelpdeskPageFrame(
        title: 'Beranda',
        selectedTab: 0,
        controller: controller,
        onNavigate: onNavigate,
        onCreateTicket: () => _createTicket(context),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(pageInset, 4, pageInset, 84),
          children: [
            // 1. Aksi utama: membuat tiket ke unit tujuan.
            const SectionHeader(
              title: 'Butuh bantuan dari unit mana?',
              subtitle: 'Pilih unit untuk membuat tiket baru',
            ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, unit) in serviceUnits.indexed) ...[
                    if (index > 0) const SizedBox(width: 10),
                    Expanded(
                      child: _UnitTile(
                        unit: unit,
                        onTap: () => _createTicket(context, unit),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // 2. Pekerjaan yang harus saya kerjakan.
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Tugas saya',
              subtitle: 'Pekerjaan yang harus Anda kerjakan',
              actionLabel: hasMoreAssignments ? 'Lihat semua' : null,
              onAction: () => onNavigate(2),
            ),
            _Overview(
              total: controller.assignedTickets.length,
              open: counts[TicketStatus.open]!,
              active: counts[TicketStatus.active]!,
              completed: counts[TicketStatus.done]!,
              onStatus: (status) => onNavigate(2, filter: status),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Tugas terbaru',
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (latestAssignments.isEmpty)
              const InlineNotice('Belum ada tugas untuk Anda.')
            else
              Column(
                key: const ValueKey('latest-assignment-list'),
                children: [
                  for (final (index, ticket) in latestAssignments.indexed) ...[
                    if (index > 0) const SizedBox(height: 8),
                    TicketCard(
                      ticket: ticket,
                      assignedView: true,
                      useCategoryTitle: true,
                      onTap: () => _openTicket(context, ticket, true),
                    ),
                  ],
                ],
              ),

            // 3. Tiket yang saya ajukan.
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Tiket saya',
              subtitle: '${myRunning.length} pengajuan masih berjalan',
              actionLabel: 'Semua tiket',
              onAction: () => onNavigate(1),
            ),
            if (myRunning.isEmpty)
              const InlineNotice(
                'Tidak ada tiket yang berjalan.',
                icon: Icons.inbox_outlined,
              ),
            for (final (index, ticket)
                in myRunning.take(_myTicketLimit).indexed) ...[
              if (index > 0) const SizedBox(height: 8),
              TicketCard(
                ticket: ticket,
                assignedView: false,
                onTap: () => _openTicket(context, ticket, false),
              ),
            ],

            // 4. Barang yang sedang saya pinjam.
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Peminjaman barang',
              subtitle: '${myLoans.length} peminjaman berlangsung',
              actionLabel: 'Pinjam barang',
              onAction: () =>
                  pushPage(context, LoanCatalogPage(controller: controller)),
            ),
            if (myLoans.isEmpty)
              const InlineNotice(
                'Belum ada barang yang Anda pinjam.',
                icon: Icons.inventory_2_outlined,
              ),
            for (final (index, loan) in myLoans.take(_myTicketLimit).indexed) ...[
              if (index > 0) const SizedBox(height: 8),
              LoanCard(controller: controller, loan: loan),
            ],
          ],
        ),
      );
    },
  );
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.total,
    required this.open,
    required this.active,
    required this.completed,
    required this.onStatus,
  });

  final ValueChanged<TicketStatus> onStatus;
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
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.overview),
        border: Border.all(color: ticketLine),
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
                          const TextSpan(text: 'Total tugas, '),
                          TextSpan(
                            text: _todayDateLabel(),
                            style: const TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      style: AppText.meta,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$total',
                      style: const TextStyle(
                        fontSize: 38,
                        height: 1,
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
                    _ => 0,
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
          const Divider(height: 1, color: ticketLine),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final (status, count, color) in [
                (TicketStatus.open, open, _openChartColor),
                (TicketStatus.active, active, _activeChartColor),
                (TicketStatus.done, completed, _completedChartColor),
              ])
                Expanded(
                  child: _StatusCount(
                    status: status,
                    count: count,
                    color: color,
                    onTap: () => onStatus(status),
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
        label:
            'Grafik status tugas: ${widget.open} terbuka, '
            '${widget.active} diproses, ${widget.completed} selesai',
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
    // Garis putih tipis memisahkan potongan agar mudah dibedakan.
    if (values.where((value) => value > 0).length > 1) {
      final separator = Paint()
        ..color = Colors.white
        ..strokeWidth = 2;
      var angle = -math.pi / 2;
      for (final value in values) {
        if (value == 0) continue;
        canvas.drawLine(
          center,
          center + Offset(math.cos(angle), math.sin(angle)) * radius,
          separator,
        );
        angle += 2 * math.pi * value / total;
      }
    }
  }

  @override
  bool shouldRepaint(_OverviewPieChartPainter oldDelegate) =>
      open != oldDelegate.open ||
      active != oldDelegate.active ||
      completed != oldDelegate.completed;
}

class _StatusCount extends StatelessWidget {
  const _StatusCount({
    required this.status,
    required this.count,
    required this.color,
    required this.onTap,
  });

  final TicketStatus status;
  final int count;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$count tugas ${status.label.toLowerCase()}, lihat daftar',
    excludeSemantics: true,
    child: InkWell(
      key: ValueKey('home-status-${status.name}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count',
                style: const TextStyle(
                  color: ink,
                  fontSize: 18,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      status.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.meta,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _UnitTile extends StatelessWidget {
  const _UnitTile({required this.unit, required this.onTap});

  final ServiceUnit unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    key: ValueKey('home-unit-${unit.name}'),
    color: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.compact)),
      side: BorderSide(color: ticketLine),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            LeadingIcon(unit.icon, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                unit.name,
                maxLines: 2,
                style: const TextStyle(
                  color: ink,
                  fontSize: 13,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

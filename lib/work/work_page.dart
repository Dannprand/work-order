import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../ticket/ticket_model.dart';
import '../ticket/ticket_summary.dart';
import '../ticket/ticket_widgets.dart';

class WorkPage extends StatefulWidget {
  const WorkPage({
    super.key,
    required this.controller,
    required this.onNavigate,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;

  @override
  State<WorkPage> createState() => _WorkPageState();
}

class _WorkPageState extends State<WorkPage> {
  TicketStatus? _filter;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, child) {
      final tickets = widget.controller.assignedTickets;
      final counts = widget.controller.assignedCounts;
      final visible = tickets.where(
        (ticket) => _filter == null || ticket.status == _filter,
      );

      return HelpdeskPageFrame(
        title: 'Tugas untuk Saya',
        selectedTab: 2,
        controller: widget.controller,
        onNavigate: widget.onNavigate,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 16),
          children: [
            const _WorkBanner(),
            const SizedBox(height: 10),
            TicketSummary(
              total: tickets.length,
              counts: counts,
              label: 'Total tugas',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final status in [null, ...TicketStatus.values])
                  ChoiceChip(
                    showCheckmark: false,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (status != null) ...[
                          Icon(Icons.circle, size: 6, color: status.color),
                          const SizedBox(width: 4),
                        ],
                        Flexible(child: Text(status?.label ?? 'Semua')),
                      ],
                    ),
                    selected: _filter == status,
                    onSelected: (_) => setState(() => _filter = status),
                    backgroundColor: Colors.white,
                    selectedColor: const Color(0xffd5e8ff),
                    side: BorderSide(
                      color: _filter == status
                          ? const Color(0xff8eb8ea)
                          : ticketLine,
                    ),
                    shape: const StadiumBorder(),
                    labelStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (final ticket in visible)
              TicketRow(ticket: ticket, showDetails: true, assignedView: true),
            if (visible.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Belum ada tugas untuk Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _WorkBanner extends StatelessWidget {
  const _WorkBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xff103469),
      borderRadius: BorderRadius.circular(16),
    ),
    child: const Row(
      children: [
        Icon(Icons.assignment_turned_in_rounded, color: Colors.white, size: 21),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TUGAS UNTUK SAYA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
              Text(
                'Tiket dari departemen lain yang perlu saya kerjakan',
                style: TextStyle(color: Colors.white, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

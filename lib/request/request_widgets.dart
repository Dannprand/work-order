import 'package:flutter/material.dart';

import '../shared/branding.dart';
import '../shared/helpdesk_page_frame.dart';
import 'request_model.dart';

const ticketLine = Color(0xffdeebf8);

/// Warna pembeda perspektif: tugas untuk saya vs tiket saya.
Color perspectiveColor(bool isAssignedTask) =>
    isAssignedTask ? navy : const Color(0xff2f70b6);

class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 19,
        backgroundColor: color.withValues(alpha: 0.12),
        child: Text(
          initials,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

const ticketSurface = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: ticketLine)),
);

String formatTicketDate(DateTime date) {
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
  final localDate = date.toLocal();
  final day = localDate.day.toString().padLeft(2, '0');
  final month = months[localDate.month - 1];
  final hour = localDate.hour.toString().padLeft(2, '0');
  final minute = localDate.minute.toString().padLeft(2, '0');
  return '$day $month ${localDate.year}, $hour:$minute';
}

class RequestStatusIcon extends StatelessWidget {
  const RequestStatusIcon({super.key, required this.status});

  final TicketStatus status;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 32,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: status.tint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(status.icon, size: 17, color: status.color),
    ),
  );
}

class RequestRow extends StatelessWidget {
  const RequestRow({
    super.key,
    required this.ticket,
    this.grouped = false,
    this.showDetails = false,
    this.assignedView = false,
    this.onTap,
  });

  final HelpdeskTicket ticket;
  final bool grouped;
  final bool showDetails;
  final bool assignedView;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Column(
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
                    ticket.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'WO-${ticket.id.toString().padLeft(4, '0')}',
                    style: const TextStyle(fontSize: 11, color: muted),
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
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                child: Text(
                  ticket.status.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: ticket.status.color,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (showDetails) ...[
          const SizedBox(height: 7),
          Text(
            assignedView
                ? 'Diminta oleh ${ticket.requestedBy}'
                : 'Petugas: ${ticket.assignee}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: assignedView
                  ? const Color(0xff174f95)
                  : const Color(0xff135dca),
            ),
          ),
          Text(
            'Departemen: ${ticket.department}',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            formatTicketDate(ticket.createdAt),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: muted,
            ),
          ),
        ),
      ],
    );

    if (grouped) {
      return Padding(padding: const EdgeInsets.all(12), child: content);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      child: Material(
        key: ValueKey('request-card-${ticket.id}'),
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xffe4e7ec)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(10), child: content),
        ),
      ),
    );
  }
}

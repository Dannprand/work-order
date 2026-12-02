import 'package:flutter/material.dart';

import '../shared/helpdesk_page_frame.dart';
import 'request_model.dart';

const ticketLine = Color(0xffdeebf8);
const ticketSurface = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: ticketLine)),
);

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
    final content = Row(
      children: [
        RequestStatusIcon(status: ticket.status),
        const SizedBox(width: 9),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ticket.title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              Text(
                'WO-${ticket.id.toString().padLeft(4, '0')}',
                style: const TextStyle(fontSize: 10, color: muted),
              ),
              if (showDetails) ...[
                const SizedBox(height: 5),
                Text(
                  assignedView
                      ? 'Diminta oleh ${ticket.requestedBy}'
                      : 'Petugas: ${ticket.assignee}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: assignedView
                        ? const Color(0xff174f95)
                        : const Color(0xff135dca),
                  ),
                ),
                Text(
                  'Departemen: ${ticket.department}',
                  style: const TextStyle(fontSize: 10, color: muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ticket.status.tint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                ticket.status.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: ticket.status.color,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    if (grouped) {
      return Padding(padding: const EdgeInsets.all(12), child: content);
    }

    final borderColor = showDetails
        ? assignedView
              ? const Color(0xff9bc5f5)
              : const Color(0xff5793d1)
        : ticketLine;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor),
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

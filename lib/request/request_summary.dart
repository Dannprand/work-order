import 'package:flutter/material.dart';

import '../shared/helpdesk_page_frame.dart';
import 'request_model.dart';
import 'request_widgets.dart';

class RequestSummary extends StatelessWidget {
  const RequestSummary({
    super.key,
    required this.total,
    required this.counts,
    required this.label,
  });

  final int total;
  final Map<TicketStatus, int> counts;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    decoration: ticketSurface,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
            Text(
              '$total',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          label: [
            for (final status in TicketStatus.values)
              if (counts[status]! > 0)
                '${counts[status]} tiket ${status.label.toLowerCase()}',
          ].join(', '),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 3,
                children: [
                  for (final status in TicketStatus.values)
                    if (counts[status]! > 0)
                      Expanded(
                        flex: counts[status]!,
                        child: ColoredBox(color: status.color),
                      ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

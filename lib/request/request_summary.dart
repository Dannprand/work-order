import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';

/// Ikhtisar halaman daftar: perspektif (tiket saya atau tugas untuk saya),
/// total, dan sebaran status dengan legenda bertulisan.
class RequestSummary extends StatelessWidget {
  const RequestSummary({
    super.key,
    required this.isAssigned,
    required this.total,
    required this.counts,
  });

  final bool isAssigned;
  final int total;
  final Map<TicketStatus, int> counts;

  @override
  Widget build(BuildContext context) {
    final accent = isAssigned ? navy : accentBlue;
    final present = [
      for (final status in TicketStatus.values)
        if (counts[status]! > 0) status,
    ];
    return Container(
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(AppRadius.overview),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
            child: Row(
              children: [
                Icon(
                  isAssigned
                      ? Icons.assignment_turned_in_rounded
                      : Icons.outbox_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAssigned ? 'TUGAS UNTUK SAYA' : 'TIKET SAYA',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isAssigned
                            ? 'Tiket dari departemen lain yang perlu saya kerjakan'
                            : 'Tiket yang saya ajukan ke petugas lain',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  label: isAssigned ? 'Total tugas $total' : 'Total tiket $total',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$total',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isAssigned ? 'Total tugas' : 'Total tiket',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.compact),
            ),
            child: present.isEmpty
                ? Text(
                    isAssigned ? 'Belum ada tugas.' : 'Belum ada tiket.',
                    style: AppText.meta,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ExcludeSemantics(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SizedBox(
                            height: 6,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 3,
                              children: [
                                for (final status in present)
                                  Expanded(
                                    flex: counts[status]!,
                                    child: ColoredBox(color: status.color),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        children: [
                          for (final status in present)
                            _LegendItem(
                              status: status,
                              count: counts[status]!,
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.status, required this.count});

  final TicketStatus status;
  final int count;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: status.color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(status.label, style: AppText.meta),
        const SizedBox(width: 4),
        Text(
          '$count',
          style: AppText.meta.copyWith(color: ink, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

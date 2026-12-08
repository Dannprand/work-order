import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';

/// Ikhtisar halaman daftar: perspektif (tiket saya atau tugas untuk saya),
/// total sebagai angka fokus, dan sebaran status dengan legenda bertulisan.
///
/// Panel kertas bergaris tipis, bukan blok berwarna: Cobalt memakai warna
/// penuh hanya sebagai sinyal, dan sebaran tetap terbaca lewat teks.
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
    final present = [
      for (final status in TicketStatus.values)
        if (counts[status]! > 0) status,
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: cardSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Judul halaman sudah menyebut "Tiket saya" atau "Tugas saya",
              // jadi panel ini cukup menjelaskan perspektifnya.
              Expanded(
                child: Text(
                  isAssigned
                      ? 'Tiket dari departemen lain yang perlu saya kerjakan'
                      : 'Tiket yang saya ajukan ke petugas lain',
                  style: AppText.bodySmall,
                ),
              ),
              const SizedBox(width: 12),
              Semantics(
                label: isAssigned ? 'Total tugas $total' : 'Total tiket $total',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$total', style: AppText.figure),
                    const SizedBox(height: 4),
                    Text(
                      isAssigned ? 'Total tugas' : 'Total tiket',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (present.isEmpty)
            Text(
              isAssigned ? 'Belum ada tugas.' : 'Belum ada tiket.',
              style: AppText.meta,
            )
          else ...[
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppCut.corner),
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
              runSpacing: 8,
              children: [
                for (final status in present)
                  _LegendItem(status: status, count: counts[status]!),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Legenda bilah sebaran: ikon status (bukan titik warna), label, jumlah.
class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.status, required this.count});

  final TicketStatus status;
  final int count;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Icon(status.icon, size: 14, color: status.color),
        ),
        const SizedBox(width: 4),
        Text(status.label, style: AppText.meta),
        const SizedBox(width: 4),
        Text(
          '$count',
          style: AppText.meta.copyWith(color: ink, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

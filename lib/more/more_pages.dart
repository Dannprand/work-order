import 'package:flutter/material.dart';

import '../request/request_page_shell.dart';
import '../shared/ui.dart';

class FaqPage extends StatelessWidget {
  const FaqPage({super.key});

  static const _guides = [
    (
      'Printer tidak bisa mencetak',
      '1. Pastikan printer menyala dan kabel terpasang.\n2. Periksa kertas dan tinta.\n3. Nyalakan ulang printer, lalu coba lagi.',
    ),
    (
      'Internet tidak tersambung',
      '1. Periksa kabel jaringan atau Wi-Fi.\n2. Nyalakan ulang komputer.\n3. Tanyakan apakah rekan di ruangan yang sama juga terganggu.',
    ),
    (
      'AC tidak dingin',
      '1. Pastikan mode pendingin aktif.\n2. Tutup pintu dan jendela.\n3. Bila tetap panas, buat tiket Building & Facility.',
    ),
  ];

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Panduan',
    body: ListView(
      padding: pagePadding,
      children: [
        const Text(
          'Langkah cepat sebelum membuat tiket. Bila masalah berlanjut, '
          'buat tiket ke unit terkait.',
          style: AppText.meta,
        ),
        const SizedBox(height: 12),
        Panel(
          children: [
            for (final (question, answer) in _guides)
              ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                minTileHeight: 56,
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                leading: const LeadingIcon(
                  Icons.help_outline_rounded,
                  size: 36,
                ),
                iconColor: accentBlue,
                collapsedIconColor: muted,
                title: Text(
                  question,
                  style: AppText.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(64, 0, 16, 16),
                expandedAlignment: Alignment.centerLeft,
                children: [
                  Text(answer, style: AppText.bodySmall.copyWith(height: 1.65)),
                ],
              ),
          ],
        ),
      ],
    ),
  );
}

class AboutHelpdeskPage extends StatelessWidget {
  const AboutHelpdeskPage({super.key});

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Tentang aplikasi',
    body: ListView(
      padding: pagePadding,
      children: const [
        InfoCard(
          children: [
            Text('Ciputra Hospital Helpdesk', style: AppText.cardTitle),
            SizedBox(height: 4),
            Text(
              'Pusat bantuan untuk unit IT dan Building & Facility.',
              style: AppText.meta,
            ),
            cardDivider,
            InfoRow('Versi', '1.0.0'),
          ],
        ),
      ],
    ),
  );
}

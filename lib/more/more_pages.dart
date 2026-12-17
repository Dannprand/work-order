import 'package:flutter/material.dart';

import '../request/request_page_shell.dart';
import '../shared/ui.dart';

class FaqPage extends StatelessWidget {
  const FaqPage({super.key});

  static List<(IconData, Color, String, String)> get _guides => [
    (
      Icons.print_outlined,
      blue,
      'Printer tidak bisa mencetak',
      '1. Pastikan printer menyala dan kabel terpasang.\n2. Periksa kertas dan tinta.\n3. Nyalakan ulang printer, lalu coba lagi.',
    ),
    (
      Icons.wifi_off_rounded,
      apricotInk,
      'Internet tidak tersambung',
      '1. Periksa kabel jaringan atau Wi-Fi.\n2. Nyalakan ulang komputer.\n3. Tanyakan apakah rekan di ruangan yang sama juga terganggu.',
    ),
    (
      Icons.ac_unit_rounded,
      success,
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
        for (final (icon, color, question, answer) in _guides) ...[
          Panel(
            children: [
              ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                minTileHeight: 64,
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                leading: LeadingIcon(icon, color: color),
                iconColor: accentBlue,
                collapsedIconColor: muted,
                title: Text(
                  question,
                  style: AppText.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(68, 0, 16, 16),
                expandedAlignment: Alignment.centerLeft,
                children: [
                  Text(answer, style: AppText.bodySmall.copyWith(height: 1.65)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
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
      children: [
        HeroSlip(
          color: blue,
          icon: Icons.local_hospital_outlined,
          title: 'Ciputra Hospital Helpdesk',
          status: 'Pusat bantuan untuk unit ICT dan Building & Facility.',
          stubText: 'Versi 1.0.0',
        ),
      ],
    ),
  );
}

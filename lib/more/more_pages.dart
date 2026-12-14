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

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  final _values = {
    'Perubahan status tiket': true,
    'Pesan chat baru': true,
    'Pengingat pengembalian barang': true,
  };

  static const _descriptions = {
    'Perubahan status tiket':
        'Saat tiket atau tugas diterima, diproses, atau selesai',
    'Pesan chat baru': 'Saat ada balasan di chat tiket',
    'Pengingat pengembalian barang': 'Sehari sebelum batas waktu peminjaman',
  };

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Pengaturan notifikasi',
    body: ListView(
      padding: pagePadding,
      children: [
        Panel(
          children: [
            for (final label in _values.keys)
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                activeThumbColor: Colors.white,
                activeTrackColor: accentBlue,
                title: Text(
                  label,
                  style: AppText.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(_descriptions[label]!, style: AppText.meta),
                ),
                value: _values[label]!,
                onChanged: (value) => setState(() => _values[label] = value),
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
      children: [
        const InfoCard(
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
        // Alat bantu prototipe, bukan fitur untuk staf; diberi label jelas.
        const SectionTitle('Khusus pengembang'),
        Panel(
          children: [
            PanelRow(
              icon: Icons.preview_outlined,
              title: 'Pratinjau tampilan kondisi',
              subtitle: 'Memuat, offline dan gagal memuat',
              onTap: () => pushPage(context, const StatePreviewPage()),
            ),
          ],
        ),
      ],
    ),
  );
}

class StatePreviewPage extends StatefulWidget {
  const StatePreviewPage({super.key});

  @override
  State<StatePreviewPage> createState() => _StatePreviewPageState();
}

class _StatePreviewPageState extends State<StatePreviewPage> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Pratinjau kondisi',
    body: ListView(
      padding: pagePadding,
      children: [
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 0, label: Text('Memuat')),
            ButtonSegment(value: 1, label: Text('Offline')),
            ButtonSegment(value: 2, label: Text('Gagal')),
          ],
          selected: {_selected},
          onSelectionChanged: (value) =>
              setState(() => _selected = value.first),
        ),
        const SizedBox(height: 14),
        switch (_selected) {
          0 => const ListSkeleton(),
          1 => EmptyState(
            icon: Icons.wifi_off_rounded,
            title: 'Anda sedang offline',
            message: 'Periksa koneksi, lalu muat ulang.',
            actionLabel: 'Muat ulang',
            onAction: () => setState(() => _selected = 0),
          ),
          _ => EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Data gagal dimuat',
            message: 'Server belum merespons. Coba lagi sebentar lagi.',
            actionLabel: 'Coba lagi',
            onAction: () => setState(() => _selected = 0),
          ),
        },
      ],
    ),
  );
}

/// Skeleton daftar tiket: denyut halus, diam bila animasi dimatikan.
class ListSkeleton extends StatefulWidget {
  const ListSkeleton({super.key});

  @override
  State<ListSkeleton> createState() => _ListSkeletonState();
}

class _ListSkeletonState extends State<ListSkeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 1;
    } else {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _bar(double width) => Container(
    width: width,
    height: 10,
    margin: const EdgeInsets.symmetric(vertical: 5),
    decoration: BoxDecoration(
      color: ticketLine,
      borderRadius: BorderRadius.circular(5),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat daftar',
    child: FadeTransition(
      opacity: _pulse.drive(Tween(begin: 0.5, end: 1)),
      child: Panel(
        children: [
          for (var row = 0; row < 4; row++)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_bar(180), _bar(260), _bar(90)],
              ),
            ),
        ],
      ),
    ),
  );
}

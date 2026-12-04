import 'package:flutter/material.dart';

import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../services/service_model.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';

/// Ringkasan antrean untuk kepala unit.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  // Sementara: tiket dianggap lewat target setelah dua hari.
  static const _target = Duration(days: 2);

  String _unit = serviceUnits.first.name;

  bool _isRunning(HelpdeskTicket ticket) => !const {
    TicketStatus.done,
    TicketStatus.rejected,
    TicketStatus.cancelled,
  }.contains(ticket.status);

  Widget _count(String label, int value, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: requestDetailSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(label, style: const TextStyle(color: muted, fontSize: 11)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, _) {
      final running = widget.controller.requests
          .where((ticket) => ticket.department == _unit && _isRunning(ticket))
          .toList();
      final waiting = running.where((t) => t.assignee == unassigned).length;
      final late = running
          .where((t) => DateTime.now().difference(t.createdAt) > _target)
          .length;
      final load = <String, int>{};
      for (final ticket in running.where((t) => t.assignee != unassigned)) {
        load.update(ticket.assignee, (n) => n + 1, ifAbsent: () => 1);
      }
      return RequestPageShell(
        title: 'Dashboard unit',
        body: ListView(
          padding: pagePadding,
          children: [
            SegmentedButton<String>(
              segments: [
                for (final unit in serviceUnits)
                  ButtonSegment(value: unit.name, label: Text(unit.name)),
              ],
              selected: {_unit},
              onSelectionChanged: (value) =>
                  setState(() => _unit = value.first),
            ),
            const SizedBox(height: 14),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _count('Berjalan', running.length, ink),
                  const SizedBox(width: 8),
                  _count('Belum ditunjuk', waiting, accentBlue),
                  const SizedBox(width: 8),
                  _count('Lewat target', late, danger),
                ],
              ),
            ),
            const SectionTitle('Antrean'),
            Panel(
              children: [
                if (running.isEmpty) const PanelRow(title: 'Antrean kosong.'),
                for (final ticket in running)
                  PanelRow(
                    title: ticket.title,
                    subtitle:
                        '${ticket.status.label}, petugas: ${ticket.assignee}',
                    onTap: () => pushPage(
                      context,
                      RequestDetailPage(
                        controller: widget.controller,
                        ticket: ticket,
                        isAssignedTask: false,
                        asSupervisor: true,
                      ),
                    ),
                  ),
              ],
            ),
            const SectionTitle('Beban petugas'),
            Panel(
              children: [
                if (load.isEmpty)
                  const PanelRow(title: 'Belum ada petugas yang ditunjuk.'),
                for (final entry in load.entries)
                  PanelRow(
                    icon: Icons.person_outline_rounded,
                    title: entry.key,
                    subtitle: '${entry.value} tiket berjalan',
                  ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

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
        Panel(
          children: [
            for (final (question, answer) in _guides)
              ExpansionTile(
                shape: const Border(),
                title: Text(
                  question,
                  style: const TextStyle(color: ink, fontSize: 13),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedAlignment: Alignment.centerLeft,
                children: [
                  Text(
                    answer,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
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
                title: Text(
                  label,
                  style: const TextStyle(color: ink, fontSize: 13),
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
        const Panel(
          children: [
            PanelRow(
              title: 'Ciputra Hospital Helpdesk',
              subtitle: 'Pusat bantuan untuk unit IT dan Building & Facility.',
            ),
            PanelRow(title: 'Versi', subtitle: '1.0.0'),
          ],
        ),
        const SizedBox(height: 14),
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
      color: line,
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

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  bool _sent = false;

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Lupa kata sandi',
    body: Form(
      key: _form,
      child: ListView(
        padding: pagePadding,
        children: [
          if (_sent)
            const EmptyState(
              icon: Icons.mark_email_read_outlined,
              title: 'Periksa email Anda',
              message: 'Tautan atur ulang kata sandi sudah dikirim.',
            )
          else ...[
            const Text(
              'Masukkan email kerja untuk menerima tautan atur ulang.',
              style: TextStyle(color: muted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            TextFormField(
              keyboardType: TextInputType.emailAddress,
              decoration: fieldStyle('Email'),
              validator: (value) => (value ?? '').contains('@')
                  ? null
                  : 'Masukkan alamat email yang valid.',
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                if (_form.currentState!.validate()) {
                  setState(() => _sent = true);
                }
              },
              style: primaryButton(),
              child: const Text('Kirim tautan'),
            ),
          ],
        ],
      ),
    ),
  );
}

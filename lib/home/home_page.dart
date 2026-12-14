import 'package:flutter/material.dart';

import 'dashboard_section.dart';
import '../loan/loan_pages.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import '../request/request_widgets.dart';
import '../services/service_model.dart';
import '../services/service_pages.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';

const _latestAssignmentLimit = 6;
const _myTicketLimit = 3;

String _todayDateLabel() {
  const weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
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
  final today = DateTime.now();
  return '${weekdays[today.weekday - 1]}, ${today.day} ${months[today.month - 1]}';
}

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.onNavigate,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;

  Future<void> _createTicket(BuildContext context, [ServiceUnit? unit]) =>
      startNewTicket(
        context,
        controller,
        unit: unit,
        onCreated: () => onNavigate(1),
      );

  Future<void> _refresh(BuildContext context) async {
    final (error, _) = await (
      controller.refresh(),
      controller.loadDashboard(),
    ).wait;
    if (error != null && context.mounted) showMessage(context, error);
  }

  void _openTicket(BuildContext context, HelpdeskTicket ticket, bool task) =>
      pushPage(
        context,
        RequestDetailPage(
          controller: controller,
          ticket: ticket,
          isAssignedTask: task,
        ),
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) {
      final counts = controller.assignedCounts;
      // Yang menunggu konfirmasi saya didahulukan.
      final running = controller.requests.where((t) => t.isRunning);
      final myRunning = [
        ...running.where((t) => t.status == TicketStatus.waitingConfirm),
        ...running.where((t) => t.status != TicketStatus.waitingConfirm),
      ];
      final latestAssignments = controller.assignedTickets.take(
        _latestAssignmentLimit,
      );
      final hasMoreAssignments =
          controller.assignedTickets.length > _latestAssignmentLimit;
      final myLoans = controller.myLoans
          .where((loan) => loan.status.isOpen)
          .toList();
      final units = controller.serviceUnits;
      return HelpdeskPageFrame(
        title: 'Beranda',
        selectedTab: 0,
        controller: controller,
        onNavigate: onNavigate,
        body: controller.state == LoadState.failed
            ? EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Data gagal dimuat',
                message: controller.loadError ?? 'Coba lagi sebentar lagi.',
                actionLabel: 'Coba lagi',
                onAction: () => _refresh(context),
              )
            : RefreshIndicator(
                onRefresh: () => _refresh(context),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    pageInset,
                    4,
                    pageInset,
                    24,
                  ),
                  children: [
                    // 0. Ringkasan tugas: angka besar langsung di latar, seperti
                    // nilai total pada Binance, lalu hitungan status di kartu putih.
                    // Pemohon tidak menerima tugas, jadi ringkasannya disembunyikan.
                    if (controller.isStaff) ...[
                      _Overview(
                        counts: counts,
                        total: controller.assignedTickets.length,
                        open: counts[TicketStatus.open]!,
                        active: counts[TicketStatus.active]!,
                        completed: counts[TicketStatus.done]!,
                        onStatus: (status) => onNavigate(2, filter: status),
                      ),
                      const SizedBox(height: 28),
                    ],
                    // 1. Aksi utama: membuat tiket ke unit tujuan, dua per baris.
                    const SectionHeader(
                      title: 'Butuh bantuan dari unit mana?',
                      subtitle: 'Pilih unit untuk membuat tiket baru',
                    ),
                    if (units.isEmpty)
                      const InlineNotice(
                        'Belum ada unit yang menerima tiket.',
                        icon: Icons.info_outline_rounded,
                      ),
                    for (var start = 0; start < units.length; start += 2) ...[
                      if (start > 0) const SizedBox(height: 10),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (index, unit)
                                in units.skip(start).take(2).indexed) ...[
                              if (index > 0) const SizedBox(width: 10),
                              Expanded(
                                child: _UnitTile(
                                  unit: unit,
                                  onTap: () => _createTicket(context, unit),
                                ),
                              ),
                            ],
                            // Unit ganjil tetap selebar setengah baris.
                            if (units.length - start == 1) ...[
                              const SizedBox(width: 10),
                              const Expanded(child: SizedBox()),
                            ],
                          ],
                        ),
                      ),
                    ],

                    // 2. Pekerjaan yang harus saya kerjakan.
                    if (controller.isStaff) ...[
                      const SizedBox(height: 28),
                      SectionHeader(
                        title: 'Tugas saya',
                        actionLabel: hasMoreAssignments ? 'Semua tugas' : null,
                        onAction: () => onNavigate(2),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text('Tugas terbaru', style: AppText.label),
                      ),
                      if (latestAssignments.isEmpty)
                        const InlineNotice('Belum ada tugas untuk Anda.')
                      else
                        Column(
                          key: const ValueKey('latest-assignment-list'),
                          children: [
                            for (final (index, ticket)
                                in latestAssignments.indexed) ...[
                              if (index > 0) const SizedBox(height: 8),
                              TicketCard(
                                ticket: ticket,
                                assignedView: true,
                                useCategoryTitle: true,
                                onTap: () => _openTicket(context, ticket, true),
                              ),
                            ],
                          ],
                        ),
                    ],

                    // 3. Statistik unit dari server (staf dan Super Admin).
                    if (controller.isStaff) ...[
                      const SizedBox(height: 28),
                      DashboardSection(controller: controller),
                    ],

                    // 4. Tiket yang saya ajukan.
                    const SizedBox(height: 26),
                    SectionHeader(
                      title: 'Tiket saya',
                      subtitle: '${myRunning.length} pengajuan masih berjalan',
                      actionLabel: 'Semua tiket',
                      onAction: () => onNavigate(1),
                    ),
                    if (myRunning.isEmpty)
                      const InlineNotice(
                        'Tidak ada tiket yang berjalan.',
                        icon: Icons.inbox_outlined,
                      ),
                    for (final (index, ticket)
                        in myRunning.take(_myTicketLimit).indexed) ...[
                      if (index > 0) const SizedBox(height: 8),
                      TicketCard(
                        ticket: ticket,
                        assignedView: false,
                        onTap: () => _openTicket(context, ticket, false),
                      ),
                    ],

                    // 5. Barang yang sedang saya pinjam.
                    const SizedBox(height: 26),
                    SectionHeader(
                      title: 'Peminjaman barang',
                      subtitle: '${myLoans.length} peminjaman berlangsung',
                      actionLabel: 'Pinjam barang',
                      onAction: () => pushPage(
                        context,
                        LoanCatalogPage(controller: controller),
                      ),
                    ),
                    if (myLoans.isEmpty)
                      const InlineNotice(
                        'Belum ada barang yang Anda pinjam.',
                        icon: Icons.inventory_2_outlined,
                      ),
                    for (final (index, loan)
                        in myLoans.take(_myTicketLimit).indexed) ...[
                      if (index > 0) const SizedBox(height: 8),
                      LoanCard(controller: controller, loan: loan),
                    ],
                  ],
                ),
              ),
      );
    },
  );
}

/// Ringkasan tugas: total sebagai angka fokus di atas latar (tanpa panel),
/// lalu tiga status yang dapat diketuk untuk membuka daftar tersaring.
class _Overview extends StatelessWidget {
  const _Overview({
    required this.counts,
    required this.total,
    required this.open,
    required this.active,
    required this.completed,
    required this.onStatus,
  });

  final ValueChanged<TicketStatus> onStatus;
  final Map<TicketStatus, int> counts;
  final int total;
  final int open;
  final int active;
  final int completed;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('assigned-task-overview'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text.rich(
        key: const ValueKey('assigned-task-date-heading'),
        TextSpan(
          children: [
            const TextSpan(text: 'Total tugas, '),
            TextSpan(
              text: _todayDateLabel(),
              style: const TextStyle(color: ink, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        style: AppText.meta,
      ),
      const SizedBox(height: 6),
      CountUp(total, style: AppText.figure.copyWith(fontSize: 48)),
      const SizedBox(height: 14),
      // Sebaran semua status tugas; angkanya ada di kartu di bawahnya.
      StatusSpread(counts: counts),
      const SizedBox(height: 14),
      DecoratedBox(
        decoration: cardSurface,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            children: [
              for (final (index, (status, count)) in [
                (TicketStatus.open, open),
                (TicketStatus.active, active),
                (TicketStatus.done, completed),
              ].indexed) ...[
                if (index > 0)
                  const SizedBox(
                    height: 36,
                    child: VerticalDivider(width: 1, color: ticketLine),
                  ),
                Expanded(
                  child: _StatusCount(
                    status: status,
                    count: count,
                    onTap: () => onStatus(status),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );
}

class _StatusCount extends StatelessWidget {
  const _StatusCount({
    required this.status,
    required this.count,
    required this.onTap,
  });

  final TicketStatus status;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$count tugas ${status.label.toLowerCase()}, lihat daftar',
    excludeSemantics: true,
    child: InkWell(
      key: ValueKey('home-status-${status.name}'),
      onTap: onTap,
      customBorder: panelShape(cut: AppCorner.small),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$count', style: AppText.count),
              const SizedBox(height: 2),
              // Ikon status, bukan titik warna, selalu bersama labelnya.
              Row(
                children: [
                  Icon(status.icon, size: 14, color: status.color),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      status.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.meta,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _UnitTile extends StatelessWidget {
  const _UnitTile({required this.unit, required this.onTap});

  final ServiceUnit unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    key: ValueKey('home-unit-${unit.name}'),
    color: Colors.white,
    shape: cardShape,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      // Kartu dua kolom seperti Binance: ikon berwarna di atas, nama unit,
      // lalu ajakan singkat. Warna membedakan unit sekilas.
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LeadingIcon(unit.icon, color: unitColor(unit)),
            const SizedBox(height: 12),
            Text(
              unit.name,
              maxLines: 2,
              style: AppText.bodySmall.copyWith(
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Flexible(
                  child: Text(
                    'Buat tiket',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.meta.copyWith(color: unitColor(unit)),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: unitColor(unit),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

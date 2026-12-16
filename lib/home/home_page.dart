import 'package:flutter/material.dart';

import 'dashboard_section.dart';
import '../loan/loan_pages.dart';
import '../profile/profile_attribute.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import '../request/request_summary.dart';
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

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.onNavigate,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _statistics = GlobalKey();

  HelpdeskController get controller => widget.controller;
  void Function(int, {TicketStatus? filter}) get onNavigate =>
      widget.onNavigate;

  void _showStatistics() => Scrollable.ensureVisible(
    _statistics.currentContext!,
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
  );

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
        title:
            'Halo, ${controller.profile[ProfileAttribute.name]!.trim().split(' ').first}',
        selectedTab: 0,
        controller: controller,
        onNavigate: onNavigate,
        titleAction: controller.isStaff
            ? IconButton.filled(
                tooltip: 'Lihat statistik',
                onPressed: _showStatistics,
                style: IconButton.styleFrom(
                  backgroundColor: mist,
                  foregroundColor: blue,
                ),
                icon: const Icon(Icons.bar_chart_rounded, size: 20),
              )
            : null,
        overlay: controller.state == LoadState.failed
            ? null
            : _CreateMenu(
                units: units,
                onUnit: (unit) => _createTicket(context, unit),
                onLoan: () =>
                    pushPage(context, LoanCatalogPage(controller: controller)),
              ),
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
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 88),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Pemohon tidak menerima tugas.
                      if (controller.isStaff) ...[
                        const SizedBox(height: 16),
                        RequestSummary(
                          key: const ValueKey('assigned-task-overview'),
                          heading: Text.rich(
                            key: const ValueKey('assigned-task-date-heading'),
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Total tugas, '),
                                TextSpan(
                                  text: _todayDateLabel(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          total: controller.assignedTickets.length,
                          counts: counts,
                          onStatus: (status) => onNavigate(2, filter: status),
                        ),
                        const SizedBox(height: 28),
                        _inset(
                          SectionHeader(
                            title: 'Tugas saya',
                            actionLabel: hasMoreAssignments
                                ? 'Semua tugas'
                                : null,
                            onAction: () => onNavigate(2),
                          ),
                        ),
                        _inset(
                          const Text('Tugas terbaru', style: AppText.label),
                        ),
                        const SizedBox(height: 4),
                        if (latestAssignments.isEmpty)
                          _inset(const _Empty('Belum ada tugas untuk Anda.'))
                        else
                          Column(
                            key: const ValueKey('latest-assignment-list'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final ticket in latestAssignments)
                                _inset(
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: TicketCard(
                                      ticket: ticket,
                                      assignedView: true,
                                      useCategoryTitle: true,
                                      onTap: () =>
                                          _openTicket(context, ticket, true),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],

                      const SizedBox(height: 24),
                      _inset(
                        SectionHeader(
                          title: 'Tiket saya',
                          subtitle:
                              '${myRunning.length} pengajuan masih berjalan',
                          actionLabel: 'Semua tiket',
                          onAction: () => onNavigate(1),
                        ),
                      ),
                      if (myRunning.isEmpty)
                        _inset(const _Empty('Tidak ada tiket yang berjalan.')),
                      for (final ticket in myRunning.take(_myTicketLimit))
                        _inset(
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: TicketCard(
                              ticket: ticket,
                              assignedView: false,
                              onTap: () => _openTicket(context, ticket, false),
                            ),
                          ),
                        ),

                      const SizedBox(height: 24),
                      _inset(
                        SectionHeader(
                          title: 'Peminjaman barang',
                          subtitle: '${myLoans.length} peminjaman berlangsung',
                        ),
                      ),
                      if (myLoans.isEmpty)
                        _inset(
                          const _Empty('Belum ada barang yang Anda pinjam.'),
                        ),
                      for (final loan in myLoans.take(_myTicketLimit))
                        _inset(
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: LoanCard(controller: controller, loan: loan),
                          ),
                        ),

                      // Statistik unit dari server (staf dan Super Admin).
                      if (controller.isStaff) ...[
                        const SizedBox(height: 24),
                        _inset(
                          DashboardSection(
                            key: _statistics,
                            controller: controller,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      );
    },
  );

  Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: pageInset),
    child: child,
  );
}

/// Tombol plus bulat di kanan bawah. Saat diketuk muncul pilihan tujuan tiket
/// per unit dan pinjam barang.
class _CreateMenu extends StatefulWidget {
  const _CreateMenu({
    required this.units,
    required this.onUnit,
    required this.onLoan,
  });

  final List<ServiceUnit> units;
  final ValueChanged<ServiceUnit> onUnit;
  final VoidCallback onLoan;

  @override
  State<_CreateMenu> createState() => _CreateMenuState();
}

class _CreateMenuState extends State<_CreateMenu> {
  bool _open = false;

  void _toggle() => setState(() => _open = !_open);

  void _pick(VoidCallback action) {
    setState(() => _open = false);
    action();
  }

  Widget _option({
    Key? key,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) => FilledButton.icon(
    key: key,
    onPressed: () => _pick(onTap),
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: color == stone ? ink : Colors.white,
      minimumSize: const Size(0, 48),
      elevation: 3,
      textStyle: AppText.action,
    ),
    icon: Icon(icon, size: 18),
    label: Text(label),
  );

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    // Tombol kembali menutup menu lebih dulu.
    return PopScope(
      canPop: !_open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _toggle();
      },
      child: Stack(
        children: [
          if (_open)
            Positioned.fill(
              child: Semantics(
                button: true,
                label: 'Tutup menu',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggle,
                  child: ColoredBox(color: pageSurface.withValues(alpha: 0.85)),
                ),
              ),
            ),
          Positioned(
            right: pageInset,
            bottom: 12,
            left: pageInset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 10,
              children: [
                AnimatedSwitcher(
                  duration: duration,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.15),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: !_open
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 10,
                          children: [
                            for (final unit in widget.units)
                              _option(
                                key: ValueKey('home-unit-${unit.name}'),
                                label: 'Tiket ke ${unit.name}',
                                icon: unit.icon,
                                color: unitColor(unit),
                                onTap: () => widget.onUnit(unit),
                              ),
                            if (widget.units.isEmpty)
                              const Text(
                                'Belum ada unit yang menerima tiket.',
                                style: AppText.meta,
                              ),
                            _option(
                              label: 'Pinjam barang',
                              icon: Icons.inventory_2_outlined,
                              color: stone,
                              onTap: widget.onLoan,
                            ),
                          ],
                        ),
                ),
                IconButton.filled(
                  key: const ValueKey('home-create'),
                  tooltip: _open ? 'Tutup menu' : 'Buat tiket atau pinjam',
                  onPressed: _toggle,
                  style: IconButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                    fixedSize: const Size.square(52),
                    elevation: 3,
                  ),
                  icon: AnimatedRotation(
                    turns: _open ? 0.125 : 0,
                    duration: duration,
                    child: const Icon(Icons.add_rounded, size: 28),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(message, style: AppText.meta),
  );
}

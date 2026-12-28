import 'package:flutter/material.dart';

import 'dashboard_section.dart';
import '../loan/loan_pages.dart';
import '../profile/profile_attribute.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import '../request/request_summary.dart';
import '../request/request_widgets.dart';
import '../services/create_ticket_menu.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';

const _latestAssignmentLimit = 5;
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
      return HelpdeskPageFrame(
        title:
            'Halo, ${controller.profile[ProfileAttribute.name]!.trim().split(' ').first}',
        selectedTab: 0,
        controller: controller,
        onNavigate: onNavigate,
        titleAction: IconButton.filled(
          tooltip: 'Lihat statistik',
          onPressed: _showStatistics,
          style: IconButton.styleFrom(
            backgroundColor: mist,
            foregroundColor: blue,
          ),
          icon: const Icon(Icons.bar_chart_rounded, size: 20),
        ),
        overlay: controller.state == LoadState.failed
            ? null
            : CreateTicketMenu(
                controller: controller,
                onCreated: () => onNavigate(1),
              ),
        body: controller.state == LoadState.failed
            ? EmptyState(
                card: EmptyCard(
                  icon: Icons.error_outline_rounded,
                  title: 'Data gagal dimuat',
                  message: controller.loadError ?? 'Coba lagi sebentar lagi.',
                  actionLabel: 'Coba lagi',
                  onAction: () => _refresh(context),
                ),
              )
            : RefreshIndicator(
                onRefresh: () => _refresh(context),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(
                    bottom: 88 + floatingNavSpace(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!controller.isStaff) ...[
                        const SizedBox(height: 16),
                        RequestSummary(
                          key: const ValueKey('my-ticket-overview'),
                          personal: true,
                          heading: _dateHeading('Tiket saya'),
                          total: controller.requests.length,
                          counts: controller.requestCounts,
                          onStatus: (status) => onNavigate(1, filter: status),
                        ),
                      ],
                      // Pemohon tidak menerima tugas.
                      if (controller.isStaff) ...[
                        const SizedBox(height: 16),
                        RequestSummary(
                          key: const ValueKey('assigned-task-overview'),
                          heading: _dateHeading(
                            'Total tugas',
                            key: const ValueKey('assigned-task-date-heading'),
                          ),
                          total: controller.assignedTickets.length,
                          counts: counts,
                          onStatus: (status) => onNavigate(2, filter: status),
                        ),
                        const SizedBox(height: 28),
                        _inset(
                          SectionHeader(
                            title: controller.taskLabel,
                            // Subjudul jumlah, sama seperti Tiket saya dan
                            // Peminjaman barang.
                            // Saat kosong, kartu di bawah yang menjelaskan.
                            subtitle: latestAssignments.isEmpty
                                ? null
                                : hasMoreAssignments
                                ? '$_latestAssignmentLimit terbaru dari '
                                      '${controller.assignedTickets.length} tugas'
                                : '${controller.assignedTickets.length} tugas, '
                                      '${controller.assignedTickets.where(controller.isMyTask).length} '
                                      'diambil Anda',
                            actionLabel: hasMoreAssignments
                                ? 'Semua tugas'
                                : null,
                            onAction: () => onNavigate(2),
                          ),
                        ),
                        if (latestAssignments.isEmpty)
                          _inset(
                            const EmptyCard(
                              icon: Icons.task_alt_rounded,
                              title: 'Belum ada tugas untuk Anda',
                              message: 'Tugas baru untuk unit Anda akan muncul di sini.',
                            ),
                          )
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
                          subtitle: myRunning.isEmpty
                              ? null
                              : '${myRunning.length} pengajuan masih berjalan',
                          actionLabel: 'Semua tiket',
                          onAction: () => onNavigate(1),
                        ),
                      ),
                      if (myRunning.isEmpty)
                        _inset(
                          const EmptyCard(
                            icon: Icons.confirmation_number_outlined,
                            title: 'Belum ada tiket berjalan',
                            message: 'Ada kendala? Tekan tombol + untuk membuat tiket.',
                          ),
                        ),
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
                          subtitle: myLoans.isEmpty
                              ? null
                              : '${myLoans.length} peminjaman berlangsung',
                          actionLabel: controller.isItStaff
                              ? 'Kelola'
                              : 'Lihat semua',
                          onAction: () => onNavigate(4),
                        ),
                      ),
                      if (myLoans.isEmpty)
                        _inset(
                          const EmptyCard(
                            icon: Icons.inventory_2_outlined,
                            title: 'Belum ada barang yang Anda pinjam',
                            message: 'Butuh alat? Tekan tombol +, lalu Pinjam barang.',
                          ),
                        ),
                      for (final loan in myLoans.take(_myTicketLimit))
                        _inset(
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: LoanCard(controller: controller, loan: loan),
                          ),
                        ),

                      // Staf dan Super Admin: statistik unit dari server.
                      // Pemohon: dari tiket dan pinjamannya sendiri.
                      const SizedBox(height: 24),
                      _inset(
                        KeyedSubtree(
                          key: _statistics,
                          child: controller.isStaff
                              ? DashboardSection(controller: controller)
                              : MyStatistics(controller: controller),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      );
    },
  );

  Widget _dateHeading(String label, {Key? key}) => Text.rich(
    key: key,
    TextSpan(
      children: [
        TextSpan(text: '$label, '),
        TextSpan(
          text: _todayDateLabel(),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );

  Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: pageInset),
    child: child,
  );
}

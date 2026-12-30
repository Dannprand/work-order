import 'package:flutter/material.dart';

import '../services/create_ticket_menu.dart';
import '../shared/branding.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';
import 'all_tickets_page.dart';
import 'request_count_button.dart';
import 'request_detail_page.dart';
import 'request_filter.dart';
import 'request_model.dart';
import 'request_widgets.dart';

enum RequestPageMode { created, assigned }

class RequestPage extends StatelessWidget {
  const RequestPage({
    super.key,
    required this.controller,
    required this.onNavigate,
    required this.mode,
    this.initialFilter,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;
  final RequestPageMode mode;
  final TicketStatus? initialFilter;

  @override
  Widget build(BuildContext context) => _RequestListPage(
    controller: controller,
    onNavigate: onNavigate,
    mode: mode,
    initialFilter: initialFilter,
  );
}

class _RequestListPage extends StatefulWidget {
  const _RequestListPage({
    required this.controller,
    required this.onNavigate,
    required this.mode,
    this.initialFilter,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;
  final RequestPageMode mode;
  final TicketStatus? initialFilter;

  @override
  State<_RequestListPage> createState() => _RequestListPageState();
}

class _RequestListPageState extends State<_RequestListPage> {
  late RequestFilter _filter = RequestFilter(status: widget.initialFilter);
  final _searchController = TextEditingController();
  String _searchQuery = '';

  bool get _isAssigned => widget.mode == RequestPageMode.assigned;
  Color get _pageAccent => perspectiveColor(_isAssigned);

  List<HelpdeskTicket> get _tickets => _isAssigned
      ? widget.controller.assignedTickets
      : widget.controller.requests;

  /// Daftar menurut kata pencarian, sebelum disaring.
  List<HelpdeskTicket> get _found {
    final query = _searchQuery.trim().toLowerCase();
    return _tickets.where((ticket) {
      final person = _isAssigned ? ticket.requestedBy : ticket.assignee;
      return '$person ${ticket.title} ${ticket.number}'.toLowerCase().contains(
        query,
      );
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _filter = RequestFilter();
      _searchQuery = '';
    });
  }

  Future<void> _openFilters() async {
    final filter = await showSheet<RequestFilter>(
      context,
      RequestFilterSheet(
        controller: widget.controller,
        tickets: _found,
        initial: _filter,
        isAssigned: _isAssigned,
      ),
    );
    if (mounted && filter != null) setState(() => _filter = filter);
  }

  Future<void> _refresh() async {
    final error = await widget.controller.refresh();
    if (error != null && mounted) showError(context, error);
  }

  void _openTicket(HelpdeskTicket ticket) => pushPage(
    context,
    RequestDetailPage(
      controller: widget.controller,
      ticket: ticket,
      isAssignedTask: _isAssigned,
    ),
  );

  Widget _searchFilterBar() => SearchFilterBar(
    controller: _searchController,
    hint: _isAssigned ? 'Cari judul atau pengirim' : 'Cari judul atau petugas',
    fieldKey: const ValueKey('request-search-field'),
    filterKey: const ValueKey('request-filter-button'),
    filterTooltip: _isAssigned ? 'Filter tugas' : 'Filter status dan kategori',
    accent: _pageAccent,
    activeFilters: _filter.labels.length,
    onChanged: (value) => setState(() => _searchQuery = value),
    onCleared: () => setState(() => _searchQuery = ''),
    onFilter: _openFilters,
    action: RequestCountButton(
      tickets: _tickets,
      noun: _isAssigned ? 'tugas' : 'tiket',
      accent: _pageAccent,
    ),
  );

  /// Keterangan filter aktif, agar daftar yang tersaring tidak membingungkan.
  Widget _activeFilters() => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            'Filter: ${_filter.labels.join(', ')}',
            style: AppText.meta,
          ),
        ),
        TextButton(
          onPressed: _resetFilters,
          style: TextButton.styleFrom(
            foregroundColor: _pageAccent,
            minimumSize: const Size(0, 44),
            textStyle: AppText.action,
          ),
          child: const Text('Hapus filter'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, child) {
      final visibleTickets = [
        for (final ticket in _found)
          if (_filter.matches(ticket, widget.controller)) ticket,
      ];
      // Bawaan terbaru di atas; daftar dari server tidak dijamin berurutan
      // karena "Tugas saya" menggabungkan beberapa sumber.
      visibleTickets.sort(
        (a, b) => _filter.oldestFirst
            ? a.createdAt.compareTo(b.createdAt)
            : b.createdAt.compareTo(a.createdAt),
      );
      return HelpdeskPageFrame(
        title: _isAssigned ? widget.controller.taskLabel : 'Tiket saya',
        selectedTab: _isAssigned ? 2 : 1,
        controller: widget.controller,
        onNavigate: widget.onNavigate,
        overlay: _isAssigned
            ? null
            : CreateTicketMenu(
                controller: widget.controller,
                onCreated: () {
                  if (mounted) _resetFilters();
                },
              ),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _SearchFilterHeaderDelegate(
                  child: _searchFilterBar(),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  pageInset,
                  4,
                  pageInset,
                  (_isAssigned ? 20 : 88) + floatingNavSpace(context),
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (_isAssigned && widget.controller.handlesTickets)
                      _AllTicketsLink(controller: widget.controller),
                    if (_filter.labels.isNotEmpty && visibleTickets.isNotEmpty)
                      _activeFilters(),
                    if (widget.controller.state == LoadState.failed)
                      EmptyCard(
                        icon: Icons.error_outline_rounded,
                        title: 'Data gagal dimuat',
                        message:
                            widget.controller.loadError ??
                            'Coba lagi sebentar lagi.',
                        actionLabel: 'Coba lagi',
                        onAction: _refresh,
                      )
                    else if (visibleTickets.isEmpty && _tickets.isNotEmpty)
                      EmptyCard(
                        icon: Icons.search_off_rounded,
                        title: 'Tidak ada yang cocok',
                        message: 'Ubah kata pencarian atau filter.',
                        actionLabel: 'Hapus filter',
                        onAction: _resetFilters,
                      )
                    else if (visibleTickets.isEmpty && _isAssigned)
                      const EmptyCard(
                        icon: Icons.task_alt_rounded,
                        title: 'Belum ada tugas',
                        message:
                            'Tugas baru untuk unit Anda akan muncul di sini.',
                      )
                    else if (visibleTickets.isEmpty)
                      const EmptyCard(
                        icon: Icons.confirmation_number_outlined,
                        title: 'Belum ada tiket',
                        message:
                            'Ada kendala? Tekan tombol + untuk membuat tiket.',
                      ),
                    for (final (index, ticket) in visibleTickets.indexed) ...[
                      if (index > 0) const SizedBox(height: 10),
                      TicketCard(
                        ticket: ticket,
                        assignedView: _isAssigned,
                        showHandler: true,
                        onTap: () => _openTicket(ticket),
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Jalan ke daftar lengkap unit, termasuk yang sudah diselesaikan rekan.
/// Daftar tugas di bawahnya tidak memuat yang itu.
class _AllTicketsLink extends StatelessWidget {
  const _AllTicketsLink({required this.controller});

  final HelpdeskController controller;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 4),
      // Pil kecil; area sentuhnya tetap 48 lewat tapTargetSize.
      child: TextButton.icon(
        onPressed: () =>
            pushPage(context, AllTicketsPage(controller: controller)),
        style: TextButton.styleFrom(
          foregroundColor: perspectiveColor(true),
          backgroundColor: fieldFill,
          minimumSize: const Size(0, 32),
          padding: const EdgeInsets.fromLTRB(14, 0, 8, 0),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: const StadiumBorder(),
          textStyle: AppText.caption.copyWith(fontWeight: FontWeight.w600),
        ),
        iconAlignment: IconAlignment.end,
        icon: const Icon(Icons.chevron_right_rounded, size: 18),
        label: const Text('Riwayat tiket'),
      ),
    ),
  );
}

class _SearchFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _SearchFilterHeaderDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 68;

  @override
  double get maxExtent => 68;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => BackgroundSlice(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: pageInset, vertical: 10),
      child: child,
    ),
  );

  @override
  bool shouldRebuild(_SearchFilterHeaderDelegate oldDelegate) =>
      child != oldDelegate.child;
}

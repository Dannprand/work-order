import 'package:flutter/material.dart';

import '../services/service_pages.dart';
import '../shared/branding.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';
import 'request_detail_page.dart';
import 'request_model.dart';
import 'request_summary.dart';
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
  late TicketStatus? _filter = widget.initialFilter;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _categoryFilter;

  bool get _isAssigned => widget.mode == RequestPageMode.assigned;
  Color get _pageAccent => perspectiveColor(_isAssigned);
  bool get _hasFilter => _filter != null || _categoryFilter != null;

  List<HelpdeskTicket> get _tickets => _isAssigned
      ? widget.controller.assignedTickets
      : widget.controller.requests;

  Map<TicketStatus, int> get _counts => _isAssigned
      ? widget.controller.assignedCounts
      : widget.controller.requestCounts;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createRequest() => startNewTicket(
    context,
    widget.controller,
    onCreated: () {
      if (!mounted) return;
      _resetFilters();
    },
  );

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _filter = null;
      _categoryFilter = null;
      _searchQuery = '';
    });
  }

  Future<void> _openFilters() async {
    final categories = _tickets.map(ticketCategory).toSet().toList()..sort();
    final statuses = TicketStatus.values
        .where((status) => _tickets.any((ticket) => ticket.status == status))
        .toList();
    var selectedStatus = _filter;
    var selectedCategory = _categoryFilter;

    Widget group<T>(
      String title,
      List<T> options,
      T? selected,
      String Function(T) label,
      void Function(T?) onSelect,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.section),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterChoiceChip(
              label: 'Semua',
              selected: selected == null,
              accentColor: _pageAccent,
              onSelected: () => onSelect(null),
            ),
            for (final option in options)
              _FilterChoiceChip(
                label: label(option),
                selected: selected == option,
                accentColor: _pageAccent,
                onSelected: () => onSelect(option),
              ),
          ],
        ),
      ],
    );

    final selection =
        await showSheet<({TicketStatus? status, String? category})>(
          context,
          StatefulBuilder(
            builder: (sheetContext, setSheetState) => SheetFrame(
              title: _isAssigned ? 'Filter tugas' : 'Filter tiket',
              subtitle: 'Saring daftar berdasarkan status dan kategori.',
              children: [
                group<TicketStatus>(
                  'Status',
                  statuses,
                  selectedStatus,
                  (status) => status.label,
                  (value) => setSheetState(() => selectedStatus = value),
                ),
                const SizedBox(height: 18),
                group<String>(
                  'Kategori komplain',
                  categories,
                  selectedCategory,
                  (category) => category,
                  (value) => setSheetState(() => selectedCategory = value),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setSheetState(() {
                          selectedStatus = null;
                          selectedCategory = null;
                        }),
                        style: secondaryButton(_pageAccent),
                        child: const Text('Atur ulang'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheetContext, (
                          status: selectedStatus,
                          category: selectedCategory,
                        )),
                        style: primaryButton(_pageAccent),
                        child: const Text('Terapkan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
    if (!mounted || selection == null) return;
    setState(() {
      _filter = selection.status;
      _categoryFilter = selection.category;
    });
  }

  Future<void> _refresh() async {
    final error = await widget.controller.refresh();
    if (error != null && mounted) showMessage(context, error);
  }

  void _openTicket(HelpdeskTicket ticket) => pushPage(
    context,
    RequestDetailPage(
      controller: widget.controller,
      ticket: ticket,
      isAssignedTask: _isAssigned,
    ),
  );

  Widget _searchFilterBar() => Row(
    children: [
      Expanded(
        child: TextField(
          key: const ValueKey('request-search-field'),
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          style: AppText.field,
          textInputAction: TextInputAction.search,
          decoration: searchFieldStyle(
            _isAssigned
                ? 'Cari judul, nomor WO atau pengirim'
                : 'Cari judul, nomor WO atau petugas',
            focusColor: _pageAccent,
            suffixIcon: _searchQuery.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Container(
        key: const ValueKey('request-filter-button'),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: _hasFilter ? _pageAccent : Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.field),
          border: Border.all(color: _hasFilter ? _pageAccent : ticketLine),
        ),
        child: Semantics(
          value: _hasFilter ? 'Filter aktif' : null,
          child: IconButton(
            tooltip: 'Filter status dan kategori',
            onPressed: _openFilters,
            icon: const Icon(Icons.tune_rounded, size: 21),
            color: _hasFilter ? Colors.white : _pageAccent,
          ),
        ),
      ),
    ],
  );

  /// Keterangan filter aktif, agar daftar yang tersaring tidak membingungkan.
  Widget _activeFilters(int shown) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            [
              '$shown dari ${_tickets.length} ditampilkan.',
              if (_filter != null || _categoryFilter != null)
                'Filter: ${[?_filter?.label, ?_categoryFilter].join(', ')}',
            ].join(' '),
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
      final query = _searchQuery.trim().toLowerCase();
      final visibleTickets = _tickets.where((ticket) {
        final matchesStatus = _filter == null || ticket.status == _filter;
        final matchesCategory =
            _categoryFilter == null ||
            ticketCategory(ticket) == _categoryFilter;
        final person = _isAssigned ? ticket.requestedBy : ticket.assignee;
        final matchesName = '$person ${ticket.title} ${ticket.number}'
            .toLowerCase()
            .contains(query);
        return matchesStatus && matchesCategory && matchesName;
      }).toList();
      final narrowed = _hasFilter || query.isNotEmpty;
      return HelpdeskPageFrame(
        title: _isAssigned ? 'Tugas saya' : 'Tiket saya',
        selectedTab: _isAssigned ? 2 : 1,
        controller: widget.controller,
        onNavigate: widget.onNavigate,
        onCreateTicket: _isAssigned ? null : _createRequest,
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(pageInset, 4, pageInset, 4),
                sliver: SliverToBoxAdapter(
                  child: RequestSummary(
                    isAssigned: _isAssigned,
                    total: _tickets.length,
                    counts: _counts,
                  ),
                ),
              ),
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
                  _isAssigned ? 20 : 84,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (narrowed && visibleTickets.isNotEmpty)
                      _activeFilters(visibleTickets.length),
                    if (widget.controller.state == LoadState.failed)
                      EmptyState(
                        icon: Icons.error_outline_rounded,
                        title: 'Data gagal dimuat',
                        message:
                            widget.controller.loadError ??
                            'Coba lagi sebentar lagi.',
                        actionLabel: 'Coba lagi',
                        onAction: _refresh,
                      )
                    else if (visibleTickets.isEmpty)
                      EmptyState(
                        icon: _tickets.isNotEmpty
                            ? Icons.search_off_rounded
                            : Icons.inbox_outlined,
                        title: _tickets.isNotEmpty
                            ? 'Tidak ada yang cocok'
                            : _isAssigned
                            ? 'Belum ada tugas untuk Anda.'
                            : 'Belum ada tiket.',
                        message: _tickets.isNotEmpty
                            ? 'Ubah kata pencarian atau filter.'
                            : 'Daftar akan terisi saat ada tiket.',
                        actionLabel: _tickets.isNotEmpty
                            ? 'Hapus filter'
                            : null,
                        onAction: _tickets.isNotEmpty ? _resetFilters : null,
                      ),
                    for (final (index, ticket) in visibleTickets.indexed) ...[
                      if (index > 0) const SizedBox(height: 8),
                      TicketCard(
                        ticket: ticket,
                        assignedView: _isAssigned,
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

class _FilterChoiceChip extends StatelessWidget {
  const _FilterChoiceChip({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    showCheckmark: false,
    label: Text(label),
    selected: selected,
    onSelected: (_) => onSelected(),
    // Gaya baki: pilihan aktif kartu terang bertepi aksen, sisanya abu-abu.
    backgroundColor: paperRaised,
    selectedColor: fieldFill,
    side: selected ? BorderSide(color: accentColor) : BorderSide.none,
    shape: panelShape(cut: AppCorner.small),
    labelStyle: AppText.action.copyWith(color: selected ? accentColor : muted),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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

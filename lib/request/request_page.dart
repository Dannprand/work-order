import 'package:flutter/material.dart';

import '../shared/branding.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../services/service_pages.dart';
import '../shared/ui.dart' show EmptyState;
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
  Color get _pageAccent => _isAssigned ? navy : const Color(0xff2f70b6);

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
    var selectedStatus = _filter;
    var selectedCategory = _categoryFilter;
    final selection =
        await showModalBottomSheet<({TicketStatus? status, String? category})>(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (sheetContext) => StatefulBuilder(
            builder: (context, setSheetState) => ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.75,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _isAssigned ? 'Filter tugas' : 'Filter tiket',
                                style: const TextStyle(
                                  color: ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tutup filter',
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Status',
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    _FilterChoiceChip(
                                      label: 'Semua',
                                      selected: selectedStatus == null,
                                      accentColor: _pageAccent,
                                      onSelected: () => setSheetState(
                                        () => selectedStatus = null,
                                      ),
                                    ),
                                    for (final status
                                        in TicketStatus.values.where(
                                          (status) => _tickets.any(
                                            (ticket) => ticket.status == status,
                                          ),
                                        ))
                                      _FilterChoiceChip(
                                        label: status.label,
                                        selected: selectedStatus == status,
                                        accentColor: _pageAccent,
                                        onSelected: () => setSheetState(
                                          () => selectedStatus = status,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Kategori komplain',
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    _FilterChoiceChip(
                                      label: 'Semua',
                                      selected: selectedCategory == null,
                                      accentColor: _pageAccent,
                                      onSelected: () => setSheetState(
                                        () => selectedCategory = null,
                                      ),
                                    ),
                                    for (final category in categories)
                                      _FilterChoiceChip(
                                        label: category,
                                        selected: selectedCategory == category,
                                        accentColor: _pageAccent,
                                        onSelected: () => setSheetState(
                                          () => selectedCategory = category,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: () => setSheetState(() {
                                  selectedStatus = null;
                                  selectedCategory = null;
                                }),
                                child: const Text('Atur ulang'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: () => Navigator.pop(sheetContext, (
                                  status: selectedStatus,
                                  category: selectedCategory,
                                )),
                                style: FilledButton.styleFrom(
                                  backgroundColor: _pageAccent,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Terapkan'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
    if (!mounted || selection == null) return;
    setState(() {
      _filter = selection.status;
      _categoryFilter = selection.category;
    });
  }

  void _openTicket(HelpdeskTicket ticket) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RequestDetailPage(
          controller: widget.controller,
          ticket: ticket,
          isAssignedTask: _isAssigned,
        ),
      ),
    );
  }

  Widget _searchFilterBar() => Row(
    children: [
      Expanded(
        child: TextField(
          key: const ValueKey('request-search-field'),
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          style: const TextStyle(fontSize: 12, color: ink),
          decoration: InputDecoration(
            hintText: _isAssigned
                ? 'Cari judul, nomor WO atau peminta'
                : 'Cari judul, nomor WO atau petugas',
            hintStyle: const TextStyle(fontSize: 11, color: muted),
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 19,
              color: muted,
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 42,
              minHeight: 44,
            ),
            suffixIcon: _searchQuery.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    icon: const Icon(Icons.close_rounded, size: 17),
                  ),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: ticketLine),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: _pageAccent),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Container(
        key: const ValueKey('request-filter-button'),
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: _filter != null || _categoryFilter != null
              ? _pageAccent
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _filter != null || _categoryFilter != null
                ? _pageAccent
                : ticketLine,
          ),
        ),
        child: IconButton(
          tooltip: 'Filter status dan kategori',
          onPressed: _openFilters,
          icon: const Icon(Icons.filter_list_rounded, size: 20),
          color: _filter != null || _categoryFilter != null
              ? Colors.white
              : _pageAccent,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, child) {
      final visibleTickets = _tickets.where((ticket) {
        final matchesStatus = _filter == null || ticket.status == _filter;
        final matchesCategory =
            _categoryFilter == null ||
            ticketCategory(ticket) == _categoryFilter;
        final person = _isAssigned ? ticket.requestedBy : ticket.assignee;
        final number = 'WO-${ticket.id.toString().padLeft(4, '0')}';
        final matchesName = '$person ${ticket.title} $number'
            .toLowerCase()
            .contains(_searchQuery.trim().toLowerCase());
        return matchesStatus && matchesCategory && matchesName;
      }).toList();
      return HelpdeskPageFrame(
        title: _isAssigned ? 'Tugas Saya' : 'Tiket Saya',
        selectedTab: _isAssigned ? 2 : 1,
        controller: widget.controller,
        onNavigate: widget.onNavigate,
        onCreateTicket: _isAssigned ? null : _createRequest,
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 8),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _RequestBanner(isAssigned: _isAssigned),
                  const SizedBox(height: 10),
                  RequestSummary(
                    total: _tickets.length,
                    counts: _counts,
                    label: _isAssigned ? 'Total tugas' : 'Total tiket',
                  ),
                ]),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SearchFilterHeaderDelegate(
                child: _searchFilterBar(),
                backgroundColor: const Color(0xfff5faff),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                pageInset,
                8,
                pageInset,
                _isAssigned ? 16 : 72,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (visibleTickets.isEmpty) {
                      final filtered = _tickets.isNotEmpty;
                      return EmptyState(
                        icon: filtered
                            ? Icons.search_off_rounded
                            : Icons.inbox_outlined,
                        title: filtered
                            ? 'Tidak ada yang cocok'
                            : _isAssigned
                            ? 'Belum ada tugas untuk Anda.'
                            : 'Belum ada tiket.',
                        message: filtered
                            ? 'Ubah kata pencarian atau filter.'
                            : 'Daftar akan terisi saat ada tiket.',
                        actionLabel: filtered ? 'Hapus filter' : null,
                        onAction: filtered ? _resetFilters : null,
                      );
                    }
                    final ticket = visibleTickets[index];
                    return RequestRow(
                      ticket: ticket,
                      showDetails: true,
                      assignedView: _isAssigned,
                      onTap: () => _openTicket(ticket),
                    );
                  },
                  childCount: visibleTickets.isEmpty
                      ? 1
                      : visibleTickets.length,
                ),
              ),
            ),
          ],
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
    backgroundColor: const Color(0xfff3f6fa),
    selectedColor: accentColor,
    side: BorderSide(color: selected ? accentColor : ticketLine),
    shape: const StadiumBorder(),
    labelStyle: TextStyle(
      color: selected ? Colors.white : ink,
      fontSize: 11,
      fontWeight: FontWeight.w700,
    ),
    visualDensity: VisualDensity.compact,
    padding: const EdgeInsets.symmetric(horizontal: 6),
  );
}

class _SearchFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _SearchFilterHeaderDelegate({
    required this.child,
    required this.backgroundColor,
  });

  final Widget child;
  final Color backgroundColor;

  @override
  double get minExtent => 62;

  @override
  double get maxExtent => 62;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: backgroundColor,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: pageInset, vertical: 8),
      child: child,
    ),
  );

  @override
  bool shouldRebuild(_SearchFilterHeaderDelegate oldDelegate) =>
      child != oldDelegate.child ||
      backgroundColor != oldDelegate.backgroundColor;
}

class _RequestBanner extends StatelessWidget {
  const _RequestBanner({required this.isAssigned});

  final bool isAssigned;

  @override
  Widget build(BuildContext context) {
    final background = isAssigned
        ? const Color(0xff103469)
        : const Color(0xff2f70b6);
    final heading = isAssigned ? 'TUGAS UNTUK SAYA' : 'TIKET SAYA';
    final description = isAssigned
        ? 'Tiket dari departemen lain yang perlu saya kerjakan'
        : 'Tiket yang saya ajukan ke petugas lain';
    final icon = isAssigned
        ? Icons.assignment_turned_in_rounded
        : Icons.outbox_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  heading,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  description,
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

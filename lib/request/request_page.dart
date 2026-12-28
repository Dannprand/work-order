import 'package:flutter/material.dart';

import '../services/create_ticket_menu.dart';
import '../shared/branding.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';
import 'request_count_button.dart';
import 'request_detail_page.dart';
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
  late TicketStatus? _filter = widget.initialFilter;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _categoryFilter;

  /// Pilihan di atas daftar tugas: true = yang saya ambil, false = antrean
  /// yang belum diambil. Bukan filter, jadi "Hapus filter" tidak mengubahnya.
  bool? _taken;

  /// Hanya daftar tugas: nama unit tujuan, bila menangani lebih dari satu.
  String? _unitFilter;

  /// Urutan tanggal dibuat; bawaan terbaru di atas.
  bool _oldestFirst = false;

  /// Rentang tanggal dibuat (hari lokal, inklusif); null = semua waktu.
  DateTimeRange? _dateRange;

  bool get _isAssigned => widget.mode == RequestPageMode.assigned;
  Color get _pageAccent => perspectiveColor(_isAssigned);

  /// Keterangan tiap filter yang aktif.
  List<String> get _filterLabels => [
    ?_unitFilter,
    ?_filter?.label,
    ?_categoryFilter,
    if (_dateRange case final range?) formatDayRange(range),
  ];

  List<HelpdeskTicket> get _tickets => _isAssigned
      ? widget.controller.assignedTickets
      : widget.controller.requests;

  /// Isi pilihan yang sedang dibuka; pencarian dan filter bekerja di sini.
  List<HelpdeskTicket> get _scoped => _taken == null
      ? _tickets
      : [
          for (final ticket in _tickets)
            if (widget.controller.isMyTask(ticket) == _taken) ticket,
        ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _filter = null;
      _categoryFilter = null;
      _unitFilter = null;
      _dateRange = null;
      _oldestFirst = false;
      _searchQuery = '';
    });
  }

  Future<void> _openFilters() async {
    final tickets = _scoped;
    final categories = tickets.map(ticketCategory).toSet().toList()..sort();
    final statuses = TicketStatus.values
        .where((status) => tickets.any((ticket) => ticket.status == status))
        .toList();
    final units = _isAssigned
        ? (tickets.map(widget.controller.taskUnitName).toSet().toList()..sort())
        : const <String>[];
    var selectedUnit = _unitFilter;
    var selectedStatus = _filter;
    var selectedCategory = _categoryFilter;
    var oldestFirst = _oldestFirst;
    var range = _dateRange;
    final today = DateUtils.dateOnly(DateTime.now());
    final presets = {
      'Hari ini': DateTimeRange(start: today, end: today),
      '7 hari terakhir': DateTimeRange(
        start: today.subtract(const Duration(days: 6)),
        end: today,
      ),
      '30 hari terakhir': DateTimeRange(
        start: today.subtract(const Duration(days: 29)),
        end: today,
      ),
    };

    Widget chip(String label, bool selected, VoidCallback onSelected) =>
        _FilterChoiceChip(
          label: label,
          selected: selected,
          accentColor: _pageAccent,
          onSelected: onSelected,
        );

    Widget section(String title, List<Widget> chips) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.section),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: chips),
        const SizedBox(height: 18),
      ],
    );

    Widget group<T>(
      String title,
      List<T> options,
      T? selected,
      String Function(T) label,
      void Function(T?) onSelect,
    ) => section(title, [
      chip('Semua', selected == null, () => onSelect(null)),
      for (final option in options)
        chip(label(option), selected == option, () => onSelect(option)),
    ]);

    final selection =
        await showSheet<
          ({
            TicketStatus? status,
            String? category,
            String? unit,
            bool oldestFirst,
            DateTimeRange? range,
          })
        >(
          context,
          StatefulBuilder(
            builder: (sheetContext, setSheetState) {
              final isPreset = presets.containsValue(range);
              Future<void> pickRange() async {
                final picked = await showDateRangePicker(
                  context: sheetContext,
                  firstDate: DateTime(today.year - 3),
                  lastDate: today,
                  initialDateRange: range,
                  helpText: 'Pilih rentang tanggal dibuat',
                  saveText: 'Pilih',
                );
                if (picked != null) setSheetState(() => range = picked);
              }

              return SheetFrame(
                title: _isAssigned ? 'Filter tugas' : 'Filter tiket',
                children: [
                  // Tetap tampil bila sedang dipilih, agar bisa dilepas.
                  if (units.length > 1 || selectedUnit != null)
                    group<String>(
                      'Departemen tujuan',
                      units,
                      selectedUnit,
                      (unit) =>
                          '$unit (${tickets.where((ticket) => widget.controller.taskUnitName(ticket) == unit).length})',
                      (value) => setSheetState(() => selectedUnit = value),
                    ),
                  section('Urutkan', [
                    chip(
                      'Terbaru',
                      !oldestFirst,
                      () => setSheetState(() => oldestFirst = false),
                    ),
                    chip(
                      'Terlama',
                      oldestFirst,
                      () => setSheetState(() => oldestFirst = true),
                    ),
                  ]),
                  section('Tanggal dibuat', [
                    chip(
                      'Semua waktu',
                      range == null,
                      () => setSheetState(() => range = null),
                    ),
                    for (final MapEntry(key: label, value: preset)
                        in presets.entries)
                      chip(
                        label,
                        range == preset,
                        () => setSheetState(() => range = preset),
                      ),
                    chip(
                      range != null && !isPreset
                          ? formatDayRange(range!)
                          : 'Pilih tanggal',
                      range != null && !isPreset,
                      pickRange,
                    ),
                  ]),
                  group<TicketStatus>(
                    'Status',
                    statuses,
                    selectedStatus,
                    (status) =>
                        '${status.label} (${tickets.where((ticket) => ticket.status == status).length})',
                    (value) => setSheetState(() => selectedStatus = value),
                  ),
                  group<String>(
                    'Kategori komplain',
                    categories,
                    selectedCategory,
                    (category) => category,
                    (value) => setSheetState(() => selectedCategory = value),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setSheetState(() {
                            selectedStatus = null;
                            selectedCategory = null;
                            selectedUnit = null;
                            oldestFirst = false;
                            range = null;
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
                            unit: selectedUnit,
                            oldestFirst: oldestFirst,
                            range: range,
                          )),
                          style: primaryButton(_pageAccent),
                          child: const Text('Terapkan'),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
    if (!mounted || selection == null) return;
    setState(() {
      _filter = selection.status;
      _categoryFilter = selection.category;
      _unitFilter = selection.unit;
      _oldestFirst = selection.oldestFirst;
      _dateRange = selection.range;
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
    spacing: 8,
    children: [
      Expanded(
        child: SearchFilterBar(
          controller: _searchController,
          hint: _isAssigned
              ? 'Cari judul atau pengirim'
              : 'Cari judul atau petugas',
          fieldKey: const ValueKey('request-search-field'),
          filterKey: const ValueKey('request-filter-button'),
          filterTooltip: _isAssigned
              ? 'Filter tugas'
              : 'Filter status dan kategori',
          accent: _pageAccent,
          activeFilters: _filterLabels.length,
          onChanged: (value) => setState(() => _searchQuery = value),
          onCleared: () => setState(() => _searchQuery = ''),
          onFilter: _openFilters,
        ),
      ),
      RequestCountButton(
        tickets: _tickets,
        noun: _isAssigned ? 'tugas' : 'tiket',
        accent: _pageAccent,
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
              '$shown dari ${_scoped.length} ditampilkan.',
              if (_filterLabels.isNotEmpty)
                'Filter: ${_filterLabels.join(', ')}',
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
      final scoped = _scoped;
      final visibleTickets = scoped.where((ticket) {
        final matchesStatus = _filter == null || ticket.status == _filter;
        final matchesCategory =
            _categoryFilter == null ||
            ticketCategory(ticket) == _categoryFilter;
        final matchesUnit =
            _unitFilter == null ||
            widget.controller.taskUnitName(ticket) == _unitFilter;
        final person = _isAssigned ? ticket.requestedBy : ticket.assignee;
        final matchesName = '$person ${ticket.title} ${ticket.number}'
            .toLowerCase()
            .contains(query);
        final range = _dateRange;
        final day = DateUtils.dateOnly(ticket.createdAt.toLocal());
        final matchesDate =
            range == null ||
            (!day.isBefore(range.start) && !day.isAfter(range.end));
        return matchesUnit &&
            matchesStatus &&
            matchesCategory &&
            matchesName &&
            matchesDate;
      }).toList();
      // Bawaan terbaru di atas; daftar dari server tidak dijamin berurutan
      // karena "Tugas saya" menggabungkan beberapa sumber.
      visibleTickets.sort(
        (a, b) => _oldestFirst
            ? a.createdAt.compareTo(b.createdAt)
            : b.createdAt.compareTo(a.createdAt),
      );
      final narrowed = _filterLabels.isNotEmpty || query.isNotEmpty;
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
                    if (_isAssigned && _tickets.isNotEmpty) ...[
                      _TakenSwitch(
                        total: _tickets.length,
                        mine: _tickets.where(widget.controller.isMyTask).length,
                        selected: _taken,
                        onSelected: (value) => setState(() => _taken = value),
                      ),
                      const SizedBox(height: 12),
                    ],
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
                    else if (visibleTickets.isEmpty && scoped.isNotEmpty)
                      EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'Tidak ada yang cocok',
                        message: 'Ubah kata pencarian atau filter.',
                        actionLabel: 'Hapus filter',
                        onAction: _resetFilters,
                      )
                    else if (visibleTickets.isEmpty && _isAssigned)
                      switch (_taken) {
                        true when _tickets.isNotEmpty => const EmptyCard(
                          icon: Icons.task_alt_rounded,
                          title: 'Belum ada tugas yang Anda ambil',
                          message: 'Buka Antrean untuk mengambil tugas.',
                        ),
                        false when _tickets.isNotEmpty => const EmptyCard(
                          icon: Icons.task_alt_rounded,
                          title: 'Antrean kosong',
                          message: 'Semua tugas sudah diambil.',
                        ),
                        _ => const EmptyCard(
                          icon: Icons.task_alt_rounded,
                          title: 'Belum ada tugas untuk Anda',
                          message:
                              'Tugas baru untuk unit Anda akan muncul di sini.',
                        ),
                      }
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

/// Semua / Saya / Antrean dengan jumlahnya, dalam satu kapsul.
class _TakenSwitch extends StatelessWidget {
  const _TakenSwitch({
    required this.total,
    required this.mine,
    required this.selected,
    required this.onSelected,
  });

  final int total;
  final int mine;
  final bool? selected;
  final ValueChanged<bool?> onSelected;

  Widget _option(bool? value, String label, String spoken, int count) {
    final active = selected == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        inMutuallyExclusiveGroup: true,
        label: '$spoken, $count tugas',
        excludeSemantics: true,
        onTap: () => onSelected(value),
        child: Material(
          // Tetap biru tua di tema gelap, agar teks dan lencana putih terbaca.
          color: active ? deepFill(blue) : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('task-scope-${label.toLowerCase()}'),
            onTap: () => onSelected(value),
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    spacing: 6,
                    children: [
                      Text(
                        label,
                        style: AppText.action.copyWith(
                          color: active ? Colors.white : muted,
                        ),
                      ),
                      CountBadge(count, label: 'tugas', onColor: active),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: fieldFill,
      shape: StadiumBorder(side: rimSide),
      shadows: softShadows,
    ),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _option(null, 'Semua', 'Semua', total),
          _option(true, 'Saya', 'Diambil saya', mine),
          _option(false, 'Antrean', 'Belum diambil', total - mine),
        ],
      ),
    ),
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

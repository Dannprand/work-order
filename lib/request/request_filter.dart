import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/ui.dart';
import 'request_model.dart';
import 'request_widgets.dart';

/// Pilihan di lembar filter "Tiket saya" dan daftar tugas. Null = semua.
class RequestFilter {
  RequestFilter({this.status});

  /// Hanya daftar tugas: true = yang saya ambil, false = antrean yang belum
  /// diambil.
  bool? mine;

  /// Hanya daftar tugas: nama unit tujuan, bila menangani lebih dari satu.
  String? unit;
  TicketStatus? status;
  String? category;

  /// Rentang tanggal dibuat (hari lokal, inklusif).
  DateTimeRange? range;

  /// Urutan tanggal dibuat; bawaan terbaru di atas. Tidak dihitung sebagai
  /// filter.
  bool oldestFirst = false;

  RequestFilter copy() => RequestFilter(status: status)
    ..mine = mine
    ..unit = unit
    ..category = category
    ..range = range
    ..oldestFirst = oldestFirst;

  /// Keterangan tiap filter yang aktif.
  List<String> get labels => [
    if (mine case final mine?) mine ? 'Saya' : 'Antrean',
    ?unit,
    ?status?.label,
    ?category,
    if (range case final range?) formatDayRange(range),
  ];

  bool matches(HelpdeskTicket ticket, HelpdeskController controller) {
    final day = DateUtils.dateOnly(ticket.createdAt.toLocal());
    return (mine == null || controller.isMyTask(ticket) == mine) &&
        (unit == null || controller.taskUnitName(ticket) == unit) &&
        (status == null || ticket.status == status) &&
        (category == null || ticketCategory(ticket) == category) &&
        (range == null ||
            (!day.isBefore(range!.start) && !day.isAfter(range!.end)));
  }
}

/// Lembar filter; mengembalikan [RequestFilter] baru saat diterapkan.
///
/// Pilihan aktif selalu terisi [blue], sama dengan [FilterChoiceChip], sehingga
/// yang terpilih terbaca tanpa membaca tiap label.
class RequestFilterSheet extends StatefulWidget {
  const RequestFilterSheet({
    super.key,
    required this.controller,
    required this.tickets,
    required this.initial,
    required this.isAssigned,
  });

  final HelpdeskController controller;

  /// Isi daftar yang akan disaring (sudah menurut kata pencarian).
  final List<HelpdeskTicket> tickets;
  final RequestFilter initial;
  final bool isAssigned;

  @override
  State<RequestFilterSheet> createState() => _RequestFilterSheetState();
}

class _RequestFilterSheetState extends State<RequestFilterSheet> {
  late RequestFilter _draft = widget.initial.copy();

  void _change(void Function(RequestFilter draft) change) =>
      setState(() => change(_draft));

  /// Jumlah hasil bila satu pilihan diganti dan pilihan lainnya tetap, jadi
  /// angkanya sama dengan yang tampil setelah diketuk.
  int _countWith(void Function(RequestFilter filter) change) {
    final filter = _draft.copy();
    change(filter);
    return widget.tickets
        .where((ticket) => filter.matches(ticket, widget.controller))
        .length;
  }

  Future<void> _pickRange(DateTime today) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 3),
      lastDate: today,
      initialDateRange: _draft.range,
      helpText: 'Pilih rentang tanggal dibuat',
      saveText: 'Pilih',
    );
    if (picked != null && mounted) _change((draft) => draft.range = picked);
  }

  Widget _section(String title, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: AppText.section)),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );

  /// Dua kolom sama lebar, agar ikon, label, dan jumlah mudah dipindai.
  Widget _statusTiles(List<TicketStatus> statuses) {
    Widget tile(TicketStatus? status) => Expanded(
      child: _ChoiceBox(
        key: ValueKey('filter-status-${status?.name ?? 'all'}'),
        label: status?.label ?? 'Semua',
        icon: status?.icon ?? Icons.all_inbox_outlined,
        iconColor: status?.color,
        count: _countWith((filter) => filter.status = status),
        selected: _draft.status == status,
        onTap: () => _change((draft) => draft.status = status),
      ),
    );
    final options = [null, ...statuses];
    return Column(
      spacing: 8,
      children: [
        for (var i = 0; i < options.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                tile(options[i]),
                if (i + 1 < options.length)
                  tile(options[i + 1])
                else
                  const Spacer(),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final tickets = widget.tickets;
    final draft = _draft;
    // Pilihan yang sedang aktif tetap tampil, agar bisa dilepas.
    final statuses = [
      for (final status in TicketStatus.values)
        if (status == draft.status || tickets.any((t) => t.status == status))
          status,
    ];
    final categories = {
      ...tickets.map(ticketCategory),
      ?draft.category,
    }.toList()..sort();
    final units = widget.isAssigned
        ? ({...tickets.map(controller.taskUnitName), ?draft.unit}.toList()
            ..sort())
        : const <String>[];
    final today = DateUtils.dateOnly(DateTime.now());
    DateTimeRange lastDays(int days) => DateTimeRange(
      start: DateTime(today.year, today.month, today.day - days + 1),
      end: today,
    );
    final presets = {
      'Hari ini': lastDays(1),
      '7 hari': lastDays(7),
      '30 hari': lastDays(30),
    };
    final customRange = presets.containsValue(draft.range) ? null : draft.range;
    final noun = widget.isAssigned ? 'tugas' : 'tiket';

    return SheetFrame(
      title: 'Filter $noun',
      footer: FilterSheetActions(
        applyLabel: 'Lihat ${_countWith((_) {})} $noun',
        onReset: () => setState(() => _draft = RequestFilter()),
        onApply: () => Navigator.pop(context, _draft),
      ),
      children: [
        if (widget.isAssigned)
          _section(
            'Tampilkan',
            Row(
              spacing: 8,
              children: [
                for (final (value, label, name) in const [
                  (null, 'Semua', 'all'),
                  (true, 'Saya', 'mine'),
                  (false, 'Antrean', 'queue'),
                ])
                  Expanded(
                    child: _ChoiceBox(
                      key: ValueKey('filter-scope-$name'),
                      label: label,
                      count: _countWith((filter) => filter.mine = value),
                      stacked: true,
                      selected: draft.mine == value,
                      onTap: () => _change((draft) => draft.mine = value),
                    ),
                  ),
              ],
            ),
          ),
        _section('Status', _statusTiles(statuses)),
        if (units.length > 1)
          FilterGroup<String>(
            title: 'Departemen tujuan',
            options: units,
            selected: draft.unit,
            label: (unit) => unit,
            onSelect: (unit) => _change((draft) => draft.unit = unit),
          ),
        FilterGroup<String>(
          title: 'Kategori komplain',
          options: categories,
          selected: draft.category,
          label: (category) => category,
          onSelect: (value) => _change((draft) => draft.category = value),
        ),
        _section(
          'Tanggal dibuat',
          Wrap(
            spacing: 8,
            children: [
              FilterChoiceChip(
                label: 'Semua waktu',
                selected: draft.range == null,
                onSelected: () => _change((draft) => draft.range = null),
              ),
              for (final MapEntry(key: label, value: preset) in presets.entries)
                FilterChoiceChip(
                  label: label,
                  selected: draft.range == preset,
                  onSelected: () => _change((draft) => draft.range = preset),
                ),
              FilterChoiceChip(
                label: customRange == null
                    ? 'Pilih tanggal'
                    : formatDayRange(customRange),
                icon: Icons.calendar_today_outlined,
                selected: customRange != null,
                onSelected: () => _pickRange(today),
              ),
            ],
          ),
        ),
        _section(
          'Urutkan',
          Row(
            spacing: 8,
            children: [
              for (final (oldest, label, icon) in const [
                (false, 'Terbaru', Icons.arrow_downward_rounded),
                (true, 'Terlama', Icons.arrow_upward_rounded),
              ])
                Expanded(
                  child: _ChoiceBox(
                    key: ValueKey(
                      'filter-order-${oldest ? 'oldest' : 'newest'}',
                    ),
                    label: label,
                    icon: icon,
                    selected: draft.oldestFirst == oldest,
                    onTap: () => _change((draft) => draft.oldestFirst = oldest),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Kotak pilihan sama lebar: ikon, label, dan jumlah. [stacked] menaruh
/// jumlah di atas label, untuk tiga kotak sebaris.
class _ChoiceBox extends StatelessWidget {
  const _ChoiceBox({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.count,
    this.stacked = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;
  final int? count;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? onColor(blue) : ink;
    final text = Text(
      label,
      maxLines: 2,
      style: AppText.action.copyWith(color: foreground),
    );
    final number = count == null
        ? null
        : Text(
            '$count',
            style: stacked
                ? AppText.intro.copyWith(color: foreground)
                : AppText.action.copyWith(color: selected ? foreground : muted),
          );
    final shape = panelShape(
      cut: AppRadius.field,
      side: BorderSide(color: selected ? blue : ruleStrong),
    );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: count == null ? label : '$label, $count',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? blue : fieldFill,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: stacked
                  ? Column(children: [?number, text])
                  : Row(
                      spacing: 8,
                      children: [
                        if (icon != null)
                          Icon(
                            icon,
                            size: 18,
                            color: selected ? foreground : iconColor ?? muted,
                          ),
                        Expanded(child: text),
                        ?number,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

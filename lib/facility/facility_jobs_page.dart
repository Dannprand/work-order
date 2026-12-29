import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../request/request_widgets.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/share_file.dart';
import '../shared/ui.dart';
import 'facility_job_model.dart';

/// Status server dan labelnya, sama seperti status tiket.
const _statuses = {
  'open': TicketStatus.open,
  'in_progress': TicketStatus.active,
  'done': TicketStatus.done,
};

/// Semua work order Building & Facility untuk staf: cari, saring per status
/// dan klasifikasi, muat per halaman, dan ekspor CSV.
class FacilityJobsPage extends StatefulWidget {
  const FacilityJobsPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  State<FacilityJobsPage> createState() => _FacilityJobsPageState();
}

class _FacilityJobsPageState extends State<FacilityJobsPage> {
  final _search = TextEditingController();
  FacilityJobFilter _filter = const FacilityJobFilter();
  List<HelpdeskTicket> _rows = const [];
  Map<String, int> _counts = const {};
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  HelpdeskController get _controller => widget.controller;

  String? get _query {
    final value = _search.text.trim();
    return value.isEmpty ? null : value;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _controller.loadFacilityJobs(
        query: _query,
        filter: _filter,
      );
      if (!mounted) return;
      setState(() {
        _rows = result.rows;
        _page = 1;
        _hasMore = result.hasMore;
        _counts = result.counts;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final result = await _controller.loadFacilityJobs(
        page: _page + 1,
        query: _query,
        filter: _filter,
      );
      if (!mounted) return;
      setState(() {
        _rows = [..._rows, ...result.rows];
        _page++;
        _hasMore = result.hasMore;
      });
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _export() =>
      exportFacilityJobs(context, _controller, query: _query, filter: _filter);

  Future<void> _openFilter() async {
    final filter = await showSheet<FacilityJobFilter>(
      context,
      _JobFilterSheet(
        filter: _filter,
        options: _controller.facilityOptions,
        counts: _counts,
      ),
    );
    if (filter == null || !mounted) return;
    _filter = filter;
    await _load();
  }

  Future<void> _open(HelpdeskTicket job) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RequestDetailPage(
          controller: _controller,
          ticket: job,
          isAssignedTask: true,
        ),
      ),
    );
    // Status bisa berubah di detail (diambil, selesai, dihapus).
    if (mounted) await _load();
  }

  List<Widget> _results() {
    if (_loading) return const [ListSkeleton()];
    if (_error != null) {
      return [
        EmptyCard(
          icon: Icons.error_outline_rounded,
          title: 'Work order gagal dimuat',
          message: _error!,
          actionLabel: 'Coba lagi',
          onAction: _load,
        ),
      ];
    }
    if (_rows.isEmpty) {
      return const [
        EmptyCard(
          icon: Icons.handyman_outlined,
          title: 'Tidak ada work order',
          message: 'Coba kata kunci, status, atau filter lain.',
        ),
      ];
    }
    return [
      for (final (index, job) in _rows.indexed) ...[
        if (index > 0) const SizedBox(height: 8),
        TicketCard(ticket: job, assignedView: true, onTap: () => _open(job)),
      ],
      if (_hasMore) ...[
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _loadingMore ? null : _loadMore,
          style: secondaryButton(),
          child: Text(_loadingMore ? 'Memuat…' : 'Muat lagi'),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final active = _filter.activeCount + (_filter.status == null ? 0 : 1);
    return RequestPageShell(
      title: 'Semua work order',
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: pagePadding,
          children: [
            SearchFilterBar(
              controller: _search,
              hint: 'Cari work order',
              onSubmitted: (_) => _load(),
              onCleared: _load,
              onFilter: _openFilter,
              filterTooltip: 'Filter work order',
              activeFilters: active,
              action: exportCsvButton(_rows.isEmpty ? null : _export),
            ),
            const SizedBox(height: 14),
            ..._results(),
          ],
        ),
      ),
    );
  }
}

class _JobFilterSheet extends StatefulWidget {
  const _JobFilterSheet({
    required this.filter,
    required this.options,
    required this.counts,
  });

  final FacilityJobFilter filter;
  final FacilityJobOptions options;

  /// Jumlah per status dari server, ditampilkan di pilihan status.
  final Map<String, int> counts;

  @override
  State<_JobFilterSheet> createState() => _JobFilterSheetState();
}

class _JobFilterSheetState extends State<_JobFilterSheet> {
  late String? _status = widget.filter.status;
  late String? _jobType = widget.filter.jobType;
  late String? _scope = widget.filter.scope;
  late FacilityScale? _scale = widget.filter.scale;
  late String? _floor = widget.filter.floor;
  late FacilityJobSort _sort = widget.filter.sort;

  Widget _group<T>(
    String title,
    List<T> options,
    T? selected,
    String Function(T) label,
    ValueChanged<T?> onSelect, {
    bool allowAll = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.section),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 0,
          children: [
            if (allowAll)
              FilterChoiceChip(
                label: 'Semua',
                selected: selected == null,
                onSelected: () => setState(() => onSelect(null)),
              ),
            for (final option in options)
              FilterChoiceChip(
                label: label(option),
                selected: selected == option,
                onSelected: () => setState(() => onSelect(option)),
              ),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Filter work order',
    children: [
      _group(
        'Status',
        _statuses.keys.toList(),
        _status,
        (value) => switch (widget.counts[value]) {
          final count? => '${_statuses[value]!.label} ($count)',
          null => _statuses[value]!.label,
        },
        (value) => _status = value,
      ),
      _group(
        'Jenis pekerjaan',
        widget.options.jobTypes,
        _jobType,
        (value) => value,
        (value) => _jobType = value,
      ),
      if (widget.options.scopes.isNotEmpty)
        _group(
          'Lingkup',
          widget.options.scopes,
          _scope,
          (value) => value,
          (value) => _scope = value,
        ),
      _group(
        'Skala',
        FacilityScale.values,
        _scale,
        (value) => value.label,
        (value) => _scale = value,
      ),
      if (widget.options.floors.isNotEmpty)
        _group(
          'Lantai',
          widget.options.floors,
          _floor,
          (value) => value,
          (value) => _floor = value,
        ),
      _group(
        'Urutkan',
        FacilityJobSort.values,
        _sort,
        (value) => value.label,
        (value) => _sort = value ?? FacilityJobSort.newest,
        allowAll: false,
      ),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () =>
                  Navigator.pop(context, const FacilityJobFilter()),
              style: secondaryButton(),
              child: const Text('Atur ulang'),
            ),
          ),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop(
                context,
                FacilityJobFilter(
                  status: _status,
                  jobType: _jobType,
                  scope: _scope,
                  scale: _scale,
                  floor: _floor,
                  sort: _sort,
                ),
              ),
              style: primaryButton(),
              child: const Text('Terapkan'),
            ),
          ),
        ],
      ),
    ],
  );
}

String _exportName(String? query, FacilityJobFilter filter) => downloadFileName(
  'Work Order Building',
  details: [
    ?_statuses[filter.status]?.label,
    if (query != null || filter.activeCount > 0) 'Tersaring',
  ],
);

/// Menjelaskan isi ekspor, lalu mengunduh CSV. Server tidak menyediakan
/// filter tanggal, jadi isinya selalu sejak work order pertama.
Future<void> exportFacilityJobs(
  BuildContext context,
  HelpdeskController controller, {
  String? query,
  FacilityJobFilter filter = const FacilityJobFilter(),
}) async {
  final chosen = await showSheet<FacilityJobFilter>(
    context,
    _ExportSheet(controller: controller, query: query, filter: filter),
  );
  if (chosen == null || !context.mounted) return;
  await downloadAndShare(
    context,
    () => controller.exportFacilityJobs(query, chosen),
    name: _exportName(query, chosen),
    mimeType: 'text/csv',
  );
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({
    required this.controller,
    required this.query,
    required this.filter,
  });

  final HelpdeskController controller;
  final String? query;
  final FacilityJobFilter filter;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  static const _all = 'all';

  late String _status = widget.filter.status ?? _all;

  /// Jumlah menurut server; null selama dimuat atau bila gagal.
  int? _total;

  FacilityJobFilter get _filter => FacilityJobFilter(
    status: _status == _all ? null : _status,
    jobType: widget.filter.jobType,
    scope: widget.filter.scope,
    scale: widget.filter.scale,
    floor: widget.filter.floor,
    sort: widget.filter.sort,
  );

  @override
  void initState() {
    super.initState();
    _count();
  }

  Future<void> _count() async {
    final status = _status;
    try {
      final result = await widget.controller.loadFacilityJobs(
        query: widget.query,
        filter: _filter,
      );
      // Status bisa sudah diganti selama menunggu.
      if (mounted && status == _status) setState(() => _total = result.total);
    } on ApiException {
      // Jumlah hanya keterangan; unduhan tetap bisa dicoba.
    }
  }

  @override
  Widget build(BuildContext context) {
    final narrowed = widget.query != null || widget.filter.activeCount > 0;
    return SheetFrame(
      title: 'Ekspor work order',
      subtitle: 'Berkas CSV, bisa dibuka di Excel.',
      children: [
        InfoCard(
          children: [
            const InfoRow('Periode', 'Semua tanggal, sejak awal'),
            InfoRow(
              'Isi',
              narrowed
                  ? 'Yang cocok dengan pencarian dan filter saat ini'
                  : 'Semua work order Building & Facility, termasuk yang '
                        'ditangani rekan',
            ),
            InfoRow('Jumlah', _total == null ? '…' : '$_total work order'),
            InfoRow('Nama berkas', _exportName(widget.query, _filter)),
          ],
        ),
        const SizedBox(height: 12),
        AppDropdownField<String>(
          label: 'Status',
          items: [_all, ..._statuses.keys],
          initialValue: _status,
          itemLabel: (value) => _statuses[value]?.label ?? 'Semua status',
          onChanged: (value) {
            setState(() {
              _status = value ?? _all;
              _total = null;
            });
            _count();
          },
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _total == 0 ? null : () => Navigator.pop(context, _filter),
          style: primaryButton(),
          icon: const Icon(Icons.file_download_outlined, size: 20),
          label: const Text('Unduh CSV'),
        ),
      ],
    );
  }
}

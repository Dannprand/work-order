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
  int _total = 0;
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
        _total = result.total;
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

  Future<void> _openFilter() async {
    final filter = await showSheet<FacilityJobFilter>(
      context,
      _JobFilterSheet(filter: _filter, options: _controller.facilityOptions),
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
        EmptyState(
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
        EmptyState(
          icon: Icons.handyman_outlined,
          title: 'Tidak ada work order',
          message: 'Coba kata kunci, status, atau filter lain.',
        ),
      ];
    }
    return [
      Text(
        'Menampilkan ${_rows.length} dari $_total work order',
        style: AppText.meta,
      ),
      const SizedBox(height: 8),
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
    final active = _filter.activeCount;
    return RequestPageShell(
      title: 'Semua work order',
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: pagePadding,
          children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              style: AppText.field,
              decoration: searchFieldStyle('Cari nomor, deskripsi, lokasi'),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChoiceChip(
                  label: 'Semua',
                  selected: _filter.status == null,
                  onSelected: () {
                    _filter = _filter.withStatus(null);
                    _load();
                  },
                ),
                for (final MapEntry(key: value, value: status)
                    in _statuses.entries)
                  FilterChoiceChip(
                    label: switch (_counts[value]) {
                      final count? => '${status.label} ($count)',
                      null => status.label,
                    },
                    selected: _filter.status == value,
                    onSelected: () {
                      _filter = _filter.withStatus(value);
                      _load();
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openFilter,
                    style: compactOutlinedButton(),
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: Text(active == 0 ? 'Filter' : 'Filter ($active)'),
                  ),
                ),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _rows.isEmpty
                        ? null
                        : () => downloadAndShare(
                            context,
                            () =>
                                _controller.exportFacilityJobs(_query, _filter),
                            fallbackName: 'work-order-building-facility.csv',
                            mimeType: 'text/csv',
                          ),
                    style: compactOutlinedButton(),
                    icon: const Icon(Icons.ios_share_rounded, size: 18),
                    label: const Text('Ekspor CSV'),
                  ),
                ),
              ],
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
  const _JobFilterSheet({required this.filter, required this.options});

  final FacilityJobFilter filter;
  final FacilityJobOptions options;

  @override
  State<_JobFilterSheet> createState() => _JobFilterSheetState();
}

class _JobFilterSheetState extends State<_JobFilterSheet> {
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
          runSpacing: 8,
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
              onPressed: () => Navigator.pop(
                context,
                FacilityJobFilter(status: widget.filter.status),
              ),
              style: secondaryButton(),
              child: const Text('Atur ulang'),
            ),
          ),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop(
                context,
                FacilityJobFilter(
                  status: widget.filter.status,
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

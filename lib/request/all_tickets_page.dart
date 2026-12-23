import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/api_mapping.dart' show TicketPage;
import '../shared/helpdesk_controller.dart';
import '../shared/ui.dart';
import 'request_detail_page.dart';
import 'request_model.dart';
import 'request_page_shell.dart';
import 'request_widgets.dart';

/// Semua tiket unit untuk staf, termasuk yang ditangani rekan dan yang sudah
/// selesai. "Tugas saya" tidak memuat keduanya, padahal server mengizinkan
/// staf unit ikut menangani dan membuka kembali tiketnya.
class AllTicketsPage extends StatefulWidget {
  const AllTicketsPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  State<AllTicketsPage> createState() => _AllTicketsPageState();
}

class _AllTicketsPageState extends State<AllTicketsPage> {
  static const _statuses = [
    TicketStatus.open,
    TicketStatus.active,
    TicketStatus.done,
  ];

  final _search = TextEditingController();
  TicketStatus? _status;
  List<HelpdeskTicket> _rows = const [];
  Map<TicketStatus, int> _counts = const {};
  int _page = 1;
  int _total = 0;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  HelpdeskController get _controller => widget.controller;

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

  Future<TicketPage> _fetch(int page) => _controller.loadTickets(
    page: page,
    query: _search.text.trim(),
    status: _status,
  );

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _fetch(1);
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
      final result = await _fetch(_page + 1);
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
    final choice = await showSheet<({TicketStatus? status})>(
      context,
      Builder(
        builder: (context) => SheetFrame(
          title: 'Filter status',
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final status in [null, ..._statuses])
                  FilterChoiceChip(
                    label: switch ((status, _counts[status])) {
                      (null, _) => 'Semua',
                      (final value?, final count?) =>
                        '${value.label} ($count)',
                      (final value?, null) => value.label,
                    },
                    selected: _status == status,
                    onSelected: () => Navigator.pop(context, (status: status)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    _status = choice.status;
    await _load();
  }

  Future<void> _open(HelpdeskTicket ticket) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RequestDetailPage(
          controller: _controller,
          ticket: ticket,
          // Server ikut mengirim permintaan saya sendiri; di situ saya
          // pengirimnya, sama seperti di "Tiket saya".
          isAssignedTask: !_controller.isMyRequest(ticket),
        ),
      ),
    );
    // Status dan petugas bisa berubah di detail.
    if (mounted) await _load();
  }

  List<Widget> _results() {
    if (_loading) return const [ListSkeleton()];
    if (_error != null) {
      return [
        EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Tiket gagal dimuat',
          message: _error!,
          actionLabel: 'Coba lagi',
          onAction: _load,
        ),
      ];
    }
    if (_rows.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.confirmation_number_outlined,
          title: 'Tidak ada tiket',
          message: 'Coba kata kunci atau status lain.',
        ),
      ];
    }
    return [
      ResultCountRow('Menampilkan ${_rows.length} dari $_total tiket'),
      for (final (index, ticket) in _rows.indexed) ...[
        if (index > 0) const SizedBox(height: 8),
        TicketCard(
          ticket: ticket,
          assignedView: !_controller.isMyRequest(ticket),
          onTap: () => _open(ticket),
        ),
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
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Semua tiket',
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: pagePadding,
        children: [
          SearchFilterBar(
            controller: _search,
            hint: 'Cari nomor, judul, pengirim',
            onSubmitted: (_) => _load(),
            onCleared: _load,
            onFilter: _openFilter,
            filterTooltip: 'Filter status tiket',
            activeFilters: _status == null ? 0 : 1,
          ),
          const SizedBox(height: 14),
          ..._results(),
        ],
      ),
    ),
  );
}

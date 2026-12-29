import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../loan/loan_pages.dart';
import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/processing_loading.dart';
import '../shared/share_file.dart';
import '../shared/ui.dart';
import 'facility_asset_model.dart';

Widget _conditionTag(FacilityCondition condition) =>
    Tag(condition.label, color: condition.color, tint: condition.tint);

/// Warna kondisi barang di atas bidang biru.
Color _onBlue(FacilityCondition condition) => switch (condition) {
  FacilityCondition.good => slateSuccess,
  FacilityCondition.damaged => slateAlert,
  FacilityCondition.disposed => Colors.white,
};

/// Inventaris Building & Facility, disusun seperti tab "Pinjam" ICT: ringkasan
/// kondisi, jumlah per perusahaan, lalu daftar barang (cari, saring, ekspor).
/// Barangnya tidak dipinjamkan, jadi tidak ada alur peminjaman. Daftar dimuat
/// per halaman dari server karena jumlahnya bisa ribuan.
class FacilityInventoryPage extends StatefulWidget {
  const FacilityInventoryPage({
    super.key,
    required this.controller,
    this.onNavigate,
  });

  final HelpdeskController controller;

  /// Diisi bila halaman ini menjadi isi tab "Pinjam" staf Building &
  /// Facility; null bila dibuka Super Admin dari tab itu.
  final void Function(int, {TicketStatus? filter})? onNavigate;

  @override
  State<FacilityInventoryPage> createState() => _FacilityInventoryPageState();
}

class _FacilityInventoryPageState extends State<FacilityInventoryPage> {
  final _search = TextEditingController();
  FacilityFilter _filter = const FacilityFilter();
  List<FacilityAsset> _rows = const [];
  Map<FacilityCondition, int> _counts = const {};

  /// Ringkasan seluruh inventaris, tidak ikut filter daftar.
  Map<FacilityCondition, int> _overall = const {};
  Map<String, int> _companies = const {};
  final _listKey = GlobalKey();
  List<String> _divisions = const [];
  List<String> _floors = const [];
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
    _loadAll();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _isFiltered => _query != null || _filter.activeCount > 0;

  Future<void> _loadAll() => Future.wait([_load(), _loadOverview()]);

  /// Jumlah dihitung server; aplikasi hanya memegang satu halaman daftar.
  Future<void> _loadOverview() async {
    try {
      final (overall, companies) = await (
        // Daftar tanpa filter sudah membawa jumlah yang sama.
        _isFiltered
            ? _controller.loadFacilityAssets()
            : Future<FacilityAssetPage?>.value(),
        Future.wait([
          for (final company in facilityCompanies)
            _controller.loadFacilityAssets(
              filter: FacilityFilter(company: company),
            ),
        ]),
      ).wait;
      if (!mounted) return;
      setState(() {
        if (overall != null) _overall = overall.counts;
        _companies = {
          for (final (index, company) in facilityCompanies.indexed)
            if (companies[index].total > 0) company: companies[index].total,
        };
      });
    } on ParallelWaitError {
      // Kegagalan memuat sudah ditampilkan oleh daftar barang.
    }
  }

  Future<void> _refresh() async {
    final error = widget.onNavigate == null
        ? null
        : await _controller.refreshLoans();
    await _loadAll();
    if (error != null && mounted) showMessage(context, error);
  }

  Future<void> _showDamaged() async {
    _search.clear();
    _filter = const FacilityFilter(condition: FacilityCondition.damaged);
    final loading = _load();
    if (_listKey.currentContext case final list?) {
      await Scrollable.ensureVisible(
        list,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
      );
    }
    await loading;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _controller.loadFacilityAssets(
        query: _query,
        filter: _filter,
      );
      if (!mounted) return;
      setState(() {
        _rows = result.rows;
        _page = 1;
        _hasMore = result.hasMore;
        _counts = result.counts;
        if (!_isFiltered) _overall = result.counts;
        // Pilihan filter tetap dari pemuatan pertama agar tidak menyusut
        // ketika daftar sedang tersaring.
        if (_divisions.isEmpty) _divisions = result.divisions;
        if (_floors.isEmpty) _floors = result.floors;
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
      final result = await _controller.loadFacilityAssets(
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
    final filter = await showSheet<FacilityFilter>(
      context,
      _FilterSheet(
        filter: _filter,
        divisions: _divisions,
        floors: _floors,
        counts: _counts,
      ),
    );
    if (filter == null || !mounted) return;
    _filter = filter;
    await _load();
  }

  Future<void> _export() => downloadAndShare(
    context,
    () => _controller.exportFacilityAssets(_query, _filter),
    name: downloadFileName(
      'Inventaris Building',
      details: [if (_isFiltered) 'Tersaring'],
    ),
    mimeType: 'text/csv',
  );

  Future<void> _openForm([FacilityAsset? asset]) async {
    final saved = await Navigator.of(context).push<FacilityAsset>(
      MaterialPageRoute(
        builder: (_) =>
            FacilityAssetFormPage(controller: _controller, asset: asset),
      ),
    );
    if (saved == null || !mounted) return;
    showMessage(context, 'Barang ditambahkan.');
    await _loadAll();
  }

  Future<void> _openDetail(FacilityAsset asset) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            FacilityAssetDetailPage(controller: _controller, asset: asset),
      ),
    );
    if (changed == true && mounted) await _loadAll();
  }

  List<Widget> _results() {
    if (_loading) return const [ListSkeleton()];
    if (_error != null) {
      return [
        EmptyCard(
          icon: Icons.error_outline_rounded,
          title: 'Inventaris gagal dimuat',
          message: _error!,
          actionLabel: 'Coba lagi',
          onAction: _load,
        ),
      ];
    }
    if (_rows.isEmpty) {
      return [
        EmptyCard(
          icon: Icons.inventory_2_outlined,
          title: _query == null && _filter.activeCount == 0
              ? 'Belum ada barang'
              : 'Tidak ditemukan',
          message: _query == null && _filter.activeCount == 0
              ? 'Barang inventaris Building & Facility akan muncul di sini.'
              : 'Coba kata kunci atau filter lain.',
        ),
      ];
    }
    return [
      for (final (index, asset) in _rows.indexed) ...[
        if (index > 0) const SizedBox(height: 8),
        RecordCard(
          cardKey: ValueKey('facility-asset-${asset.id}'),
          title: asset.name,
          subtitle: asset.inventoryNo,
          status: _conditionTag(asset.condition),
          details: [
            if (asset.brandModel != null)
              Text(
                asset.brandModel!,
                style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w600),
              ),
            if (asset.place != null) Text(asset.place!, style: AppText.meta),
          ],
          footer: [asset.company, ?asset.division].join(' · '),
          stubColor: asset.condition.tint,
          onTap: () => _openDetail(asset),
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

  List<Widget> _overview() {
    final total = _overall.values.fold(0, (a, b) => a + b);
    final damaged = _overall[FacilityCondition.damaged] ?? 0;
    return [
      if (total > 0)
        RingCard(
          key: const ValueKey('facility-stock-card'),
          title: 'Barang Building & Facility',
          value: _overall[FacilityCondition.good] ?? 0,
          caption: 'dari $total',
          slices: [
            for (final condition in FacilityCondition.values)
              (
                label: condition.label,
                color: _onBlue(condition),
                value: _overall[condition] ?? 0,
              ),
          ],
        ),
      if (damaged > 0) ...[
        const SizedBox(height: 10),
        AlertRow(
          key: const ValueKey('facility-damaged'),
          icon: Icons.build_outlined,
          label: 'Barang rusak',
          count: damaged,
          countLabel: 'barang rusak',
          onTap: _showDamaged,
        ),
      ],
      if (_companies.isNotEmpty) ...[
        const SectionTitle('Barang per perusahaan'),
        CountBars(counts: _companies),
      ],
    ];
  }

  /// Aksi dan pinjaman di atas daftar, hanya di tab "Pinjam".
  Widget _actions() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      RoundAction(
        icon: Icons.add_rounded,
        label: 'Tambah barang',
        color: success,
        onTap: _openForm,
      ),
      RoundAction(
        icon: Icons.add_shopping_cart_rounded,
        label: 'Pinjam barang ICT',
        color: blue,
        onTap: () =>
            pushPage(context, LoanCatalogPage(controller: _controller)),
      ),
      RoundAction(
        icon: Icons.history_rounded,
        label: 'Pinjaman saya',
        color: apricotInk,
        onTap: () => pushPage(context, MyLoansPage(controller: _controller)),
      ),
    ],
  );

  List<Widget> _runningLoans() {
    final loans = [
      for (final loan in _controller.myLoans)
        if (loan.status.isOpen) loan,
    ];
    if (loans.isEmpty) return const [];
    return [
      const SectionTitle('Pinjaman saya yang berjalan'),
      for (final (index, loan) in loans.indexed) ...[
        if (index > 0) const SizedBox(height: 8),
        LoanCard(controller: _controller, loan: loan),
      ],
    ];
  }

  Widget _list({required bool inTab}) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(
      padding: inTab
          ? pagePadding.copyWith(
              bottom: pagePadding.bottom + floatingNavSpace(context),
            )
          : pagePadding,
      children: [
        if (inTab) ...[_actions(), const SizedBox(height: 16)],
        ..._overview(),
        if (inTab) ..._runningLoans(),
        SectionTitle('Semua barang', key: _listKey),
        SearchFilterBar(
          controller: _search,
          hint: 'Cari nama atau nomor',
          onSubmitted: (_) => _load(),
          onCleared: _load,
          onFilter: _openFilter,
          filterKey: const ValueKey('facility-filter-button'),
          filterTooltip: 'Filter inventaris',
          activeFilters: _filter.activeCount,
          action: exportCsvButton(_rows.isEmpty ? null : _export),
        ),
        const SizedBox(height: 14),
        ..._results(),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.onNavigate case final onNavigate?) {
      return HelpdeskPageFrame(
        title: 'Pinjam',
        selectedTab: 4,
        controller: _controller,
        onNavigate: onNavigate,
        body: _list(inTab: true),
      );
    }
    return RequestPageShell(
      title: 'Inventaris Building & Facility',
      body: Column(
        children: [
          Expanded(child: _list(inTab: false)),
          BottomBar(
            children: [
              FilledButton.icon(
                onPressed: _openForm,
                style: primaryButton(),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Tambah barang'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Lembar filter. Mengembalikan filter baru saat diterapkan.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.filter,
    required this.divisions,
    required this.floors,
    required this.counts,
  });

  final FacilityFilter filter;
  final List<String> divisions;
  final List<String> floors;

  /// Jumlah per kondisi dari server, ditampilkan di pilihan kondisi.
  final Map<FacilityCondition, int> counts;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late FacilityCondition? _condition = widget.filter.condition;
  late String? _company = widget.filter.company;
  late FacilityOwnership? _ownership = widget.filter.ownership;
  late String? _division = widget.filter.division;
  late String? _floor = widget.filter.floor;
  late FacilitySort _sort = widget.filter.sort;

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
    title: 'Filter inventaris',
    children: [
      _group(
        'Kondisi',
        FacilityCondition.values,
        _condition,
        (value) => switch (widget.counts[value]) {
          final count? => '${value.label} ($count)',
          null => value.label,
        },
        (value) => _condition = value,
      ),
      _group(
        'Perusahaan',
        facilityCompanies,
        _company,
        (value) => value,
        (value) => _company = value,
      ),
      _group(
        'Kepemilikan',
        FacilityOwnership.values,
        _ownership,
        (value) => value.label,
        (value) => _ownership = value,
      ),
      if (widget.divisions.isNotEmpty)
        _group(
          'Divisi',
          widget.divisions,
          _division,
          (value) => value,
          (value) => _division = value,
        ),
      if (widget.floors.isNotEmpty)
        _group(
          'Lantai',
          widget.floors,
          _floor,
          (value) => value,
          (value) => _floor = value,
        ),
      _group(
        'Urutkan',
        FacilitySort.values,
        _sort,
        (value) => value.label,
        (value) => _sort = value ?? FacilitySort.inventoryNo,
        allowAll: false,
      ),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context, const FacilityFilter()),
              style: secondaryButton(),
              child: const Text('Atur ulang'),
            ),
          ),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop(
                context,
                FacilityFilter(
                  condition: _condition,
                  company: _company,
                  ownership: _ownership,
                  division: _division,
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

/// Detail satu barang. Mengembalikan true bila barang diubah atau dihapus.
class FacilityAssetDetailPage extends StatefulWidget {
  const FacilityAssetDetailPage({
    super.key,
    required this.controller,
    required this.asset,
  });

  final HelpdeskController controller;
  final FacilityAsset asset;

  @override
  State<FacilityAssetDetailPage> createState() =>
      _FacilityAssetDetailPageState();
}

class _FacilityAssetDetailPageState extends State<FacilityAssetDetailPage> {
  late FacilityAsset _asset = widget.asset;
  bool _changed = false;

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<FacilityAsset>(
      MaterialPageRoute(
        builder: (_) =>
            FacilityAssetFormPage(controller: widget.controller, asset: _asset),
      ),
    );
    if (saved == null || !mounted) return;
    setState(() {
      _asset = saved;
      _changed = true;
    });
    showMessage(context, 'Perubahan disimpan.');
  }

  Future<void> _delete() async {
    final confirmed = await showSheet<bool>(
      context,
      SheetFrame(
        title: 'Hapus ${_asset.name}?',
        subtitle:
            '${_asset.inventoryNo} akan dihapus dari inventaris dan tidak '
            'dapat dikembalikan. Untuk barang yang sudah tidak dipakai, '
            'ubah kondisinya menjadi Dihapuskan.',
        children: [
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: primaryButton(danger),
            child: const Text('Hapus barang'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    String? error;
    await ProcessingActions.run(
      context,
      () async => error = await widget.controller.deleteFacilityAsset(_asset),
    );
    if (!mounted) return;
    if (error != null) {
      showMessage(context, error!);
      return;
    }
    showMessage(context, 'Barang dihapus.');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final asset = _asset;
    String text(String? value) => value ?? '-';
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: RequestPageShell(
        title: 'Detail barang',
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: pagePadding,
                children: [
                  HeroSlip(
                    color: asset.condition.color,
                    icon: Icons.inventory_2_outlined,
                    title: asset.name,
                    status: asset.condition.label,
                    stubText: asset.inventoryNo,
                  ),
                  const SizedBox(height: 12),
                  InfoCard(
                    children: [
                      InfoRow('Merek', text(asset.brand)),
                      InfoRow('Model', text(asset.model)),
                      InfoRow('Nomor seri', text(asset.serialNumber)),
                      InfoRow(
                        'Tahun pengadaan',
                        text(asset.procurementYear?.toString()),
                      ),
                      InfoRow('Kepemilikan', asset.ownership.label),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InfoCard(
                    children: [
                      InfoRow('Perusahaan', asset.company),
                      InfoRow('Divisi', text(asset.division)),
                      InfoRow('No. barang divisi', text(asset.divisionItemNo)),
                      InfoRow('Lokasi', text(asset.location)),
                      InfoRow('Lantai', text(asset.floor)),
                    ],
                  ),
                  if (asset.notes != null) ...[
                    const SizedBox(height: 12),
                    InfoCard(children: [InfoRow('Catatan', asset.notes!)]),
                  ],
                ],
              ),
            ),
            BottomBar(
              children: [
                FilledButton(
                  onPressed: _edit,
                  style: primaryButton(),
                  child: const Text('Ubah data'),
                ),
                OutlinedButton(
                  onPressed: _delete,
                  style: secondaryButton(danger),
                  child: const Text('Hapus barang'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Formulir tambah ([asset] null) atau ubah barang. Server mengosongkan
/// field yang tidak dikirim, jadi semua isian selalu dikirim.
class FacilityAssetFormPage extends StatefulWidget {
  const FacilityAssetFormPage({
    super.key,
    required this.controller,
    this.asset,
  });

  final HelpdeskController controller;
  final FacilityAsset? asset;

  @override
  State<FacilityAssetFormPage> createState() => _FacilityAssetFormPageState();
}

class _FacilityAssetFormPageState extends State<FacilityAssetFormPage> {
  final _form = GlobalKey<FormState>();
  late final _fields = {
    for (final (key, value) in [
      ('inventory_no', widget.asset?.inventoryNo),
      ('name', widget.asset?.name),
      ('brand', widget.asset?.brand),
      ('model', widget.asset?.model),
      ('serial_number', widget.asset?.serialNumber),
      ('division', widget.asset?.division),
      ('location', widget.asset?.location),
      ('floor', widget.asset?.floor),
      ('procurement_year', widget.asset?.procurementYear?.toString()),
      ('division_item_no', widget.asset?.divisionItemNo),
      ('notes', widget.asset?.notes),
    ])
      key: TextEditingController(text: value),
  };
  late String _company = widget.asset?.company ?? facilityCompanies.first;
  late FacilityOwnership _ownership =
      widget.asset?.ownership ?? FacilityOwnership.hospital;
  late FacilityCondition _condition =
      widget.asset?.condition ?? FacilityCondition.good;
  ApiException? _error;

  bool get _isNew => widget.asset == null;

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  String? _value(String key) {
    final value = _fields[key]!.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    final draft = FacilityAsset(
      id: widget.asset?.id,
      inventoryNo: _value('inventory_no')!,
      name: _value('name')!,
      brand: _value('brand'),
      model: _value('model'),
      serialNumber: _value('serial_number'),
      company: _company,
      division: _value('division'),
      location: _value('location'),
      floor: _value('floor'),
      procurementYear: int.tryParse(_value('procurement_year') ?? ''),
      divisionItemNo: _value('division_item_no'),
      ownership: _ownership,
      condition: _condition,
      notes: _value('notes'),
    );
    FacilityAsset? saved;
    await ProcessingActions.run(context, () async {
      try {
        saved = await widget.controller.saveFacilityAsset(draft);
      } on ApiException catch (e) {
        _error = e;
      }
    });
    if (!mounted) return;
    if (saved != null) {
      Navigator.pop(context, saved);
      return;
    }
    // Validasi ulang agar kesalahan server juga tampil di pilihan tarik-turun.
    setState(() => _form.currentState?.validate());
    // kesalahan validasi sudah tampil di isiannya; snackbar hanya untuk kesalahan
    // lain agar tidak menutupi tombol simpan.
    if (_error case final error? when !error.isValidation) {
      showMessage(context, error.message);
    }
  }

  Widget _text(
    String key,
    String label, {
    bool required = false,
    TextInputType? keyboard,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: _fields[key],
      style: AppText.field,
      keyboardType: keyboard,
      maxLines: maxLines,
      minLines: 1,
      inputFormatters: keyboard == TextInputType.number
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      decoration: fieldStyle(required ? label : '$label (opsional)')
          .copyWith(errorText: _error?.firstError(key)),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (required && text.isEmpty) return 'Bagian ini wajib diisi.';
        if (key == 'procurement_year' && text.isNotEmpty) {
          final year = int.tryParse(text);
          if (year == null || year < 1950 || year > DateTime.now().year) {
            return 'Isi tahun yang valid.';
          }
        }
        return null;
      },
    ),
  );

  Widget _dropdown<T>(
    String key,
    String label,
    List<T> items,
    T value,
    String Function(T) itemLabel,
    ValueChanged<T> onChanged,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppDropdownField<T>(
      label: label,
      items: items,
      initialValue: value,
      itemLabel: itemLabel,
      onChanged: (value) {
        if (value != null) setState(() => onChanged(value));
      },
      validator: (_) => _error?.firstError(key),
    ),
  );

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: _isNew ? 'Tambah barang' : 'Ubah barang',
    body: Column(
      children: [
        Expanded(
          child: Form(
            key: _form,
            child: ListView(
              padding: pagePadding,
              children: [
                FormSection(
                  step: 1,
                  title: 'Identitas barang',
                  children: [
                    _text('inventory_no', 'No. inventaris', required: true),
                    _text('name', 'Nama barang', required: true),
                    _text('brand', 'Merek'),
                    _text('model', 'Model'),
                    _text('serial_number', 'Nomor seri'),
                    _text(
                      'procurement_year',
                      'Tahun pengadaan',
                      keyboard: TextInputType.number,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FormSection(
                  step: 2,
                  title: 'Pencatatan',
                  children: [
                    _dropdown(
                      'company',
                      'Perusahaan',
                      facilityCompanies,
                      _company,
                      (value) => value,
                      (value) => _company = value,
                    ),
                    _text('division', 'Divisi'),
                    _text('division_item_no', 'No. barang divisi'),
                    _dropdown(
                      'ownership',
                      'Kepemilikan',
                      FacilityOwnership.values,
                      _ownership,
                      (value) => value.label,
                      (value) => _ownership = value,
                    ),
                    _dropdown(
                      'condition',
                      'Kondisi',
                      FacilityCondition.values,
                      _condition,
                      (value) => value.label,
                      (value) => _condition = value,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FormSection(
                  step: 3,
                  title: 'Lokasi',
                  children: [
                    _text('location', 'Lokasi'),
                    _text('floor', 'Lantai'),
                    _text('notes', 'Catatan', maxLines: 4),
                  ],
                ),
              ],
            ),
          ),
        ),
        BottomBar(
          children: [
            FilledButton(
              onPressed: _save,
              style: primaryButton(),
              child: Text(_isNew ? 'Simpan barang' : 'Simpan perubahan'),
            ),
          ],
        ),
      ],
    ),
  );
}

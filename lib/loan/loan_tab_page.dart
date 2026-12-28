import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../request/request_model.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';
import 'loan_model.dart';
import 'loan_pages.dart';

/// Warna status barang di atas bidang biru.
Color _onBlue(AssetStatus status) => switch (status) {
  AssetStatus.available => slateSuccess,
  AssetStatus.reserved => Colors.white,
  AssetStatus.borrowed => apricot,
  AssetStatus.maintenance => slateAlert,
};

/// Tab "Pinjam" untuk semua pengguna. Staf IT (pengelola peminjaman) melihat
/// grafik stok dan semua peminjaman; pengguna lain hanya melihat pinjamannya
/// sendiri dan barang yang siap dipinjam.
class LoanTabPage extends StatefulWidget {
  const LoanTabPage({
    super.key,
    required this.controller,
    required this.onNavigate,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;

  @override
  State<LoanTabPage> createState() => _LoanTabPageState();
}

class _LoanTabPageState extends State<LoanTabPage> {
  List<LoanAsset> _assets = const [];
  bool _loading = true;
  String? _error;
  LoanStatus? _filter;

  /// Daftar peminjaman saat stok terakhir dimuat. Controller menggantinya
  /// setiap memuat ulang, dan status barang bisa ikut berubah.
  List<Loan>? _seenLoans;

  HelpdeskController get _controller => widget.controller;
  bool get _manages => _controller.isItStaff;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);
    _loadAssets();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (!identical(_controller.loans, _seenLoans)) _loadAssets();
  }

  Future<void> _loadAssets() async {
    _seenLoans = _controller.loans;
    try {
      // Peminjam hanya perlu (dan hanya boleh melihat) barang tersedia.
      final assets = await _controller.loadAssets(
        status: _manages ? null : 'available',
      );
      if (!mounted) return;
      setState(() {
        _assets = assets;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refresh() async {
    final error = await _controller.refreshLoans();
    await _loadAssets();
    if (error != null && mounted) showMessage(context, error);
  }

  /// Halaman lain bisa mengajukan, menambah barang, atau mengubah status.
  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => page));
    if (mounted) await _loadAssets();
  }

  void _openCatalog() => _open(LoanCatalogPage(controller: _controller));

  int _loanCount(LoanStatus status) =>
      _controller.loans.where((loan) => loan.status == status).length;

  Future<void> _openFilter() async {
    var selected = _filter;
    final applied = await showSheet<bool>(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) => SheetFrame(
          title: 'Filter peminjaman',
          children: [
            FilterGroup<LoanStatus>(
              title: 'Status',
              options: [
                for (final status in LoanStatus.values)
                  if (_loanCount(status) > 0) status,
              ],
              selected: selected,
              allLabel: 'Semua (${_controller.loans.length})',
              label: (status) => '${status.label} (${_loanCount(status)})',
              onSelect: (value) => setSheetState(() => selected = value),
            ),
            FilterSheetActions(
              onReset: () => setSheetState(() => selected = null),
              onApply: () => Navigator.pop(sheetContext, true),
            ),
          ],
        ),
      ),
    );
    if (applied == true && mounted) setState(() => _filter = selected);
  }

  /// Pengganti isi stok saat memuat atau gagal; null bila data siap.
  Widget? _stockPlaceholder() {
    if (_loading) return const ListSkeleton();
    if (_error != null) {
      return EmptyCard(
        icon: Icons.error_outline_rounded,
        title: 'Stok barang gagal dimuat',
        message: _error!,
        actionLabel: 'Coba lagi',
        onAction: _loadAssets,
      );
    }
    return null;
  }

  List<Widget> _managerView() {
    final loans = _controller.loans;
    final shown = [
      for (final loan in loans)
        if (_filter == null || loan.status == _filter) loan,
    ];
    final borrowing = <String, int>{};
    for (final loan in loans) {
      if (loan.status != LoanStatus.borrowed) continue;
      final unit = loan.borrowerUnit ?? 'Tanpa departemen';
      borrowing[unit] = (borrowing[unit] ?? 0) + loan.items.length;
    }
    final placeholder = _stockPlaceholder();
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Action(
            icon: Icons.add_shopping_cart_rounded,
            label: 'Pinjam barang',
            color: blue,
            onTap: _openCatalog,
          ),
          _Action(
            icon: Icons.devices_other_outlined,
            label: 'Inventaris ICT',
            color: success,
            onTap: () => _open(AssetInventoryPage(controller: _controller)),
          ),
          _Action(
            icon: Icons.history_rounded,
            label: 'Pinjaman saya',
            color: apricotInk,
            onTap: () => _open(MyLoansPage(controller: _controller)),
          ),
        ],
      ),
      const SizedBox(height: 16),
      ?placeholder,
      if (placeholder == null && _assets.isNotEmpty) ...[
        _StockHero(assets: _assets),
        const SectionTitle('Per barang'),
        _KindGrid(assets: _assets),
      ],
      const SectionTitle('Alur peminjaman'),
      _LoanFlow(loans: loans),
      if (borrowing.isNotEmpty) ...[
        const SectionTitle('Dipinjam per departemen'),
        _DepartmentBars(counts: borrowing),
      ],
      const SizedBox(height: 20),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Peminjaman semua departemen',
                    style: AppText.section,
                  ),
                ),
                Text(
                  [
                    '${shown.length} dari ${loans.length} peminjaman.',
                    if (_filter case final status?) 'Filter: ${status.label}',
                  ].join(' '),
                  style: AppText.meta,
                ),
              ],
            ),
          ),
          FilterButton(
            tooltip: 'Filter status peminjaman',
            onPressed: _openFilter,
            activeFilters: _filter == null ? 0 : 1,
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (shown.isEmpty)
        const EmptyCard(
          icon: Icons.inventory_2_outlined,
          title: 'Belum ada peminjaman',
          message: 'Peminjaman yang diajukan akan muncul di sini.',
        )
      else
        for (final (index, loan) in shown.indexed) ...[
          if (index > 0) const SizedBox(height: 8),
          LoanCard(controller: _controller, loan: loan, showBorrower: true),
        ],
    ];
  }

  List<Widget> _borrowerView() {
    // Yang masih berjalan di atas, lalu riwayat.
    final mine = [
      ..._controller.myLoans.where((loan) => loan.status.isOpen),
      ..._controller.myLoans.where((loan) => !loan.status.isOpen),
    ];
    final placeholder = _stockPlaceholder();
    return [
      _BorrowHero(loans: _controller.myLoans),
      const SectionTitle('Pinjaman saya'),
      if (mine.isEmpty)
        const EmptyCard(
          icon: Icons.inventory_2_outlined,
          title: 'Belum ada barang yang Anda pinjam',
          message: 'Barang yang Anda pinjam akan muncul di sini.',
        )
      else
        for (final (index, loan) in mine.indexed) ...[
          if (index > 0) const SizedBox(height: 8),
          LoanCard(controller: _controller, loan: loan),
        ],
      const SectionTitle('Siap dipinjam'),
      ?placeholder,
      if (placeholder == null)
        if (_assets.isEmpty)
          const EmptyCard(
            icon: Icons.devices_other_outlined,
            title: 'Belum ada barang yang siap dipinjam',
            message: 'Semua barang sedang dipinjam atau dalam perawatan.',
          )
        else
          _KindGrid(assets: _assets, onTap: _openCatalog),
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => HelpdeskPageFrame(
      title: 'Pinjam',
      selectedTab: 4,
      controller: _controller,
      onNavigate: widget.onNavigate,
      // Staf IT memakai deretan tombol aksinya sendiri di atas halaman.
      overlay: _manages
          ? null
          : Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: EdgeInsets.only(
                  right: pageInset,
                  bottom: 12 + floatingNavSpace(context),
                ),
                child: AddButton(
                  key: const ValueKey('loan-add'),
                  tooltip: 'Pinjam barang',
                  onPressed: _openCatalog,
                ),
              ),
            ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: pagePadding.copyWith(
            // Tombol plus tidak boleh menutupi isi terakhir.
            bottom:
                (_manages ? pagePadding.bottom : 88) +
                floatingNavSpace(context),
          ),
          children: _manages ? _managerView() : _borrowerView(),
        ),
      ),
    ),
  );
}

/// Barang dikelompokkan menurut nama persis dari server (`/assets`): unit
/// bernama sama dihitung bersama. Server tidak mengirim jenis barang, jadi
/// aplikasi tidak menebaknya.
Map<String, List<LoanAsset>> _byName(List<LoanAsset> assets) {
  final groups = <String, List<LoanAsset>>{};
  for (final asset in assets) {
    (groups[asset.name.trim()] ??= []).add(asset);
  }
  return groups;
}

/// Tombol bulat berlabel untuk aksi utama peminjaman.
class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.fromBorderSide(rimSide),
                boxShadow: softShadows,
              ),
              child: Icon(icon, color: onColor(color), size: 22),
            ),
            const SizedBox(height: 6),
            Text(label, style: AppText.meta, textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}

/// Menumbuhkan grafik dari nol saat pertama tampil.
class _Grow extends StatelessWidget {
  const _Grow({required this.builder});

  final Widget Function(double progress) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 800),
    curve: Curves.easeOutCubic,
    builder: (context, progress, _) => builder(progress),
  );
}

/// Bidang biru squircle, seperti kartu statistik Beranda.
ShapeBorder get _heroShape => raisedShape(AppRadius.overview);

/// Cincin sebaran: tiap irisan satu warna, celah tipis di antaranya.
class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.slices,
    required this.progress,
    required this.track,
  });

  final List<({Color color, int value})> slices;
  final double progress;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) =>
      paintRing(canvas, size, slices: slices, progress: progress, track: track);

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.slices != slices;
}

/// Stok seluruh barang: cincin sebaran status dan keterangannya.
class _StockHero extends StatelessWidget {
  const _StockHero({required this.assets});

  final List<LoanAsset> assets;

  int _count(AssetStatus status) =>
      assets.where((asset) => asset.status == status).length;

  @override
  Widget build(BuildContext context) => Material(
    key: const ValueKey('loan-stock-card'),
    color: deepFill(blue),
    elevation: cardElevation,
    shadowColor: cardShadow,
    shape: _heroShape,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Semantics(
            label:
                '${_count(AssetStatus.available)} dari ${assets.length} '
                'barang tersedia',
            excludeSemantics: true,
            child: SizedBox.square(
              dimension: 112,
              child: _Grow(
                builder: (progress) => CustomPaint(
                  painter: _RingPainter(
                    slices: [
                      for (final status in AssetStatus.values)
                        (color: _onBlue(status), value: _count(status)),
                    ],
                    progress: progress,
                    track: Colors.white.withValues(alpha: 0.16),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CountUp(
                          _count(AssetStatus.available),
                          style: AppText.figure.copyWith(
                            color: Colors.white,
                            fontSize: 30,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          'dari ${assets.length}',
                          style: AppText.meta.copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stok barang ICT',
                  style: AppText.section.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                for (final status in AssetStatus.values)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: MergeSemantics(
                      child: Row(
                        spacing: 8,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: _onBlue(status),
                              shape: BoxShape.circle,
                            ),
                            child: const SizedBox.square(dimension: 10),
                          ),
                          Expanded(
                            child: Text(
                              status.label,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.meta.copyWith(color: Colors.white),
                            ),
                          ),
                          Text(
                            '${_count(status)}',
                            style: AppText.action.copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Satu kartu per barang, dua kolom: jumlah siap dipinjam besar, jumlah
/// unit yang dimiliki kecil di bawahnya.
class _KindGrid extends StatelessWidget {
  const _KindGrid({required this.assets, this.onTap});

  final List<LoanAsset> assets;

  /// Diisi untuk peminjam: kartu membuka katalog. Peminjam hanya menerima
  /// barang tersedia dari server, jadi jumlah unit yang dimiliki tidak
  /// diketahui dan diganti kode barangnya.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final kinds = _byName(assets);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (index, MapEntry(key: kind, value: units))
                in kinds.entries.indexed)
              // Kartu ganjil terakhir melebar agar tidak ada ruang kosong.
              SizedBox(
                width: kinds.length.isOdd && index == kinds.length - 1
                    ? constraints.maxWidth
                    : width,
                child: _KindTile(kind: kind, units: units, onTap: onTap),
              ),
          ],
        );
      },
    );
  }
}

class _KindTile extends StatelessWidget {
  const _KindTile({required this.kind, required this.units, this.onTap});

  final String kind;
  final List<LoanAsset> units;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ready = units
        .where((unit) => unit.status == AssetStatus.available)
        .length;
    final color = ready > 0 ? success : muted;
    final owned = onTap == null;
    return Semantics(
      label: owned
          ? '$kind: $ready dari ${units.length} unit siap dipinjam'
          : '$kind: $ready unit siap dipinjam',
      button: !owned,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: cardSurface,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            customBorder: cardShape,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: 10,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: mist,
                        child: Icon(units.first.icon, size: 18, color: blue),
                      ),
                      Expanded(
                        child: Text(
                          kind,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 6,
                    children: [
                      CountUp(
                        ready,
                        style: AppText.figure.copyWith(
                          color: color,
                          fontSize: 30,
                          height: 1,
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            'siap dipinjam',
                            style: AppText.caption.copyWith(
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (owned) ...[
                    const SizedBox(height: 8),
                    // Bagian siap dari seluruh unit yang dimiliki.
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: mist,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      alignment: Alignment.centerLeft,
                      child: _Grow(
                        builder: (progress) => FractionallySizedBox(
                          widthFactor: progress * ready / units.length,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: success,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'dari ${units.length} unit dimiliki',
                      style: AppText.caption,
                    ),
                  ] else ...[
                    const SizedBox(height: 6),
                    Text(
                      [for (final unit in units) unit.code].join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tiga tahap peminjaman yang masih berjalan, dari kiri ke kanan.
class _LoanFlow extends StatelessWidget {
  const _LoanFlow({required this.loans});

  final List<Loan> loans;

  static const _steps = [
    LoanStatus.waiting,
    LoanStatus.approved,
    LoanStatus.borrowed,
  ];

  @override
  Widget build(BuildContext context) {
    final late = loans.where((loan) => loan.isLate).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, status) in _steps.indexed) ...[
                if (index > 0)
                  ExcludeSemantics(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ruleStrong,
                    ),
                  ),
                Expanded(
                  child: MergeSemantics(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
                      decoration: raisedBox(status.tint),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CountUp(
                            loans.where((loan) => loan.status == status).length,
                            style: AppText.figure.copyWith(
                              color: status.color,
                              fontSize: 26,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            status.label,
                            style: AppText.caption.copyWith(
                              color: status.color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (late > 0) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: dangerTint,
              borderRadius: BorderRadius.circular(AppRadius.compact),
            ),
            child: Row(
              spacing: 8,
              children: [
                Icon(Icons.schedule_rounded, size: 18, color: danger),
                Expanded(
                  child: Text(
                    'Terlambat dikembalikan',
                    style: AppText.bodySmall.copyWith(color: danger),
                  ),
                ),
                CountBadge(late, label: 'terlambat'),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Jumlah barang yang sedang dipinjam tiap departemen, terbanyak di atas.
class _DepartmentBars extends StatelessWidget {
  const _DepartmentBars({required this.counts});

  final Map<String, int> counts;

  static List<Color> get _palette => [blue, apricot, success, navy];

  @override
  Widget build(BuildContext context) {
    final rows = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final most = rows.first.value;
    return InfoCard(
      children: [
        for (final (index, MapEntry(key: unit, value: count)) in rows.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : 14),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          unit,
                          style: AppText.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text('$count barang', style: AppText.meta),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ExcludeSemantics(
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: mist,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      alignment: Alignment.centerLeft,
                      child: _Grow(
                        builder: (progress) => FractionallySizedBox(
                          widthFactor: progress * count / most,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: _palette[index % _palette.length],
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Ringkasan pinjaman milik pengguna biasa: satu angka besar dan satu garis
/// bertahap. Stok siap dipinjam sudah tampil di bawahnya, jadi tidak diulang.
/// Tombol pinjam hanya ikon kecil di sudut kanan atas.
class _BorrowHero extends StatelessWidget {
  const _BorrowHero({required this.loans});

  /// Pinjaman milik pengguna ini.
  final List<Loan> loans;

  static const _steps = [
    LoanStatus.waiting,
    LoanStatus.approved,
    LoanStatus.borrowed,
  ];

  /// Merah muda terang agar terbaca di atas bidang biru.
  static Color get dangerOnBlue => const Color(0xFFFF8A80);

  /// Warna tahap di atas bidang biru.
  static Color _tone(LoanStatus status) => switch (status) {
    LoanStatus.waiting => Colors.white,
    LoanStatus.approved => slateSuccess,
    _ => apricot,
  };

  @override
  Widget build(BuildContext context) {
    // Yang terlambat dipisah dari "Dipinjam" supaya terlihat di garis.
    final late = loans.where((loan) => loan.isLate).length;
    final counts = {
      for (final status in _steps)
        status:
            loans.where((loan) => loan.status == status).length -
            (status == LoanStatus.borrowed ? late : 0),
    };
    final open = counts.values.fold(late, (a, b) => a + b);
    return Material(
      key: const ValueKey('loan-borrow-card'),
      color: deepFill(blue),
      elevation: cardElevation,
      shadowColor: cardShadow,
      shape: _heroShape,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 12, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 10,
                children: [
                  CountUp(
                    open,
                    style: AppText.figure.copyWith(
                      color: Colors.white,
                      fontSize: 44,
                      height: 1,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'pinjaman berjalan',
                      style: AppText.meta.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Satu garis: tiap tahap sebagian dari lebarnya.
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: ColoredBox(
                        color: Colors.white.withValues(alpha: 0.16),
                        child: SizedBox(
                          height: 10,
                          child: _Grow(
                            builder: (progress) => Row(
                              children: [
                                for (final (flex, color) in [
                                  for (final status in _steps)
                                    (counts[status]!, _tone(status)),
                                  (late, dangerOnBlue),
                                ])
                                  if (flex > 0)
                                    Expanded(
                                      flex: flex,
                                      child: FractionallySizedBox(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: progress,
                                        child: ColoredBox(
                                          color: color,
                                          child: const SizedBox.expand(),
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (late > 0) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: MergeSemantics(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(
                              AppRadius.compact,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 6,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 16,
                                  color: danger,
                                ),
                                Text(
                                  '\$late terlambat dikembalikan',
                                  style: AppText.caption.copyWith(
                                    color: danger,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

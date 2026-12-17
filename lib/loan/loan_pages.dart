import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api/api_client.dart';
import '../request/request_chat_page.dart';
import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'loan_model.dart';

Widget _loanTag(Loan loan) => loan.isLate
    ? const Tag('Terlambat', color: danger, tint: dangerTint)
    : Tag(loan.status.label, color: loan.status.color, tint: loan.status.tint);

Widget _assetTag(AssetStatus status) =>
    Tag(status.label, color: status.color, tint: status.tint);

/// Kode dan lokasi barang dalam satu baris, misalnya "IT-010 · Ruang ICT".
String _assetLine(LoanAsset asset) => [asset.code, ?asset.location].join(' · ');

/// Menjalankan aksi dengan layar proses, lalu menampilkan galat bila ada.
Future<bool> _run(
  BuildContext context,
  Future<String?> Function() action,
) async {
  String? error;
  await ProcessingActions.run(context, () async => error = await action());
  if (error != null && context.mounted) showMessage(context, error!);
  return error == null;
}

/// Kartu peminjaman: dipakai di Beranda dan daftar peminjaman.
class LoanCard extends StatelessWidget {
  const LoanCard({
    super.key,
    required this.controller,
    required this.loan,
    this.showBorrower = false,
  });

  final HelpdeskController controller;
  final Loan loan;
  final bool showBorrower;

  @override
  Widget build(BuildContext context) => RecordCard(
    cardKey: ValueKey('loan-card-${loan.id}'),
    leading: LeadingIcon(
      loan.icon,
      color: loan.isLate ? danger : loan.status.color,
    ),
    stubColor: loan.isLate ? dangerTint : loan.status.tint,
    title: loan.title,
    subtitle: loan.number ?? '${loan.items.length} barang',
    subtitleStyle: loan.number == null ? null : AppText.code,
    status: _loanTag(loan),
    details: [
      if (showBorrower)
        Text(
          [loan.borrower, ?loan.borrowerUnit].join(' · '),
          style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w600),
        ),
      Text(loan.purpose, style: AppText.meta, maxLines: 2),
    ],
    footer: 'Diajukan ${formatDay(loan.createdAt)}',
    onTap: () =>
        pushPage(context, LoanDetailPage(controller: controller, id: loan.id)),
  );
}

/// Daftar barang dari server dengan keadaan memuat, gagal, dan kosong.
abstract class _AssetListState<T extends StatefulWidget> extends State<T> {
  List<LoanAsset> assets = const [];
  bool loading = true;
  String? error;
  String query = '';

  HelpdeskController get controller;

  /// Status yang diminta ke server; null berarti semua yang boleh dilihat.
  String? get statusFilter;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await controller.loadAssets(status: statusFilter);
      if (mounted) setState(() => assets = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  List<LoanAsset> get visible {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return assets;
    return [
      for (final asset in assets)
        if ([
          asset.name,
          asset.code,
          ?asset.location,
          ?asset.serial,
        ].any((text) => text.toLowerCase().contains(needle)))
          asset,
    ];
  }

  Widget searchField(String hint) => TextField(
    onChanged: (value) => setState(() => query = value),
    style: AppText.field,
    decoration: searchFieldStyle(hint),
  );

  /// Pengganti daftar saat memuat, gagal, atau tidak ada hasil.
  Widget? placeholder({required String emptyTitle, required String empty}) {
    if (loading) return const ListSkeleton();
    if (error != null) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Barang gagal dimuat',
        message: error!,
        actionLabel: 'Coba lagi',
        onAction: load,
      );
    }
    if (visible.isEmpty) {
      return EmptyState(
        icon: Icons.inventory_2_outlined,
        title: query.isEmpty ? emptyTitle : 'Tidak ditemukan',
        message: query.isEmpty ? empty : 'Coba kata kunci lain.',
      );
    }
    return null;
  }
}

/// Katalog barang tersedia. Pilih satu atau beberapa, lalu ajukan sekaligus.
class LoanCatalogPage extends StatefulWidget {
  const LoanCatalogPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  State<LoanCatalogPage> createState() => _LoanCatalogPageState();
}

class _LoanCatalogPageState extends _AssetListState<LoanCatalogPage> {
  final _selected = <int>{};

  @override
  HelpdeskController get controller => widget.controller;

  @override
  String get statusFilter => 'available';

  Future<void> _apply() async {
    final chosen = [
      for (final asset in assets)
        if (_selected.contains(asset.id)) asset,
    ];
    final loan = await showSheet<Loan>(
      context,
      LoanFormPage(controller: controller, assets: chosen),
    );
    if (loan == null || !mounted) return;
    showMessage(context, 'Peminjaman diajukan. Ambil barang di ruang IT.');
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute(builder: (_) => MyLoansPage(controller: controller)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = visible;
    final empty = placeholder(
      emptyTitle: 'Belum ada barang tersedia',
      empty: 'Semua barang sedang dipinjam atau dalam perawatan.',
    );
    return RequestPageShell(
      title: 'Pinjam barang',
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: pagePadding,
                children: [
                  Panel(
                    children: [
                      PanelRow(
                        icon: Icons.history_rounded,
                        iconColor: blue,
                        title: 'Peminjaman saya',
                        onTap: () => pushPage(
                          context,
                          MyLoansPage(controller: controller),
                        ),
                      ),
                      if (controller.isItStaff) ...[
                        PanelRow(
                          icon: Icons.assignment_outlined,
                          iconColor: apricotInk,
                          title: 'Kelola peminjaman',
                          onTap: () => pushPage(
                            context,
                            LoanManagePage(controller: controller),
                          ),
                        ),
                        PanelRow(
                          icon: Icons.inventory_2_outlined,
                          iconColor: success,
                          title: 'Inventaris IT',
                          onTap: () => pushPage(
                            context,
                            AssetInventoryPage(controller: controller),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  searchField('Cari nama, kode, atau lokasi'),
                  const SectionTitle('Barang tersedia'),
                  if (empty != null)
                    empty
                  else
                    for (final (index, asset) in rows.indexed) ...[
                      if (index > 0) const SizedBox(height: 8),
                      _SelectableAsset(
                        asset: asset,
                        selected: _selected.contains(asset.id),
                        onTap: () => setState(() {
                          if (!_selected.remove(asset.id)) {
                            _selected.add(asset.id);
                          }
                        }),
                      ),
                    ],
                ],
              ),
            ),
          ),
          BottomBar(
            children: [
              FilledButton(
                onPressed: _selected.isEmpty ? null : _apply,
                style: primaryButton(),
                child: _selected.isEmpty
                    ? const Text('Pilih barang yang akan dipinjam')
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          const Flexible(child: Text('Ajukan peminjaman')),
                          CountBadge(
                            _selected.length,
                            label: 'barang',
                            onColor: true,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectableAsset extends StatelessWidget {
  const _SelectableAsset({
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final LoanAsset asset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    child: RecordCard(
      cardKey: ValueKey('loan-asset-${asset.id}'),
      leading: LeadingIcon(asset.icon),
      title: asset.name,
      subtitle: _assetLine(asset),
      color: selected ? softBlue : fieldFill,
      status: Icon(
        selected ? Icons.check_circle_rounded : Icons.circle_outlined,
        color: selected ? accentBlue : ruleStrong,
      ),
      onTap: onTap,
    ),
  );
}

/// Lembar pengajuan: barang terpilih dan keperluan. Mengembalikan [Loan].
class LoanFormPage extends StatefulWidget {
  const LoanFormPage({
    super.key,
    required this.controller,
    required this.assets,
  });

  final HelpdeskController controller;
  final List<LoanAsset> assets;

  @override
  State<LoanFormPage> createState() => _LoanFormPageState();
}

class _LoanFormPageState extends State<LoanFormPage> {
  final _form = GlobalKey<FormState>();
  final _purpose = TextEditingController();

  @override
  void dispose() {
    _purpose.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    Loan? loan;
    String? error;
    await ProcessingActions.run(context, () async {
      try {
        loan = await widget.controller.requestLoan(
          widget.assets,
          _purpose.text.trim(),
        );
      } on ApiException catch (e) {
        error = e.message;
      }
    });
    if (!mounted) return;
    if (error != null) {
      showMessage(context, error!);
      return;
    }
    Navigator.pop(context, loan);
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Ajukan peminjaman',
    children: [
      for (final asset in widget.assets) InfoRow(asset.name, _assetLine(asset)),
      const SizedBox(height: 12),
      Form(
        key: _form,
        child: TextFormField(
          controller: _purpose,
          style: AppText.field,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: fieldStyle('Keperluan'),
          validator: (value) => (value?.trim().isEmpty ?? true)
              ? 'Bagian ini wajib diisi.'
              : null,
        ),
      ),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: _submit,
        style: primaryButton(),
        child: const Text('Ajukan peminjaman'),
      ),
    ],
  );
}

/// Daftar peminjaman dengan tarik-untuk-memuat-ulang.
class _LoanList extends StatelessWidget {
  const _LoanList({
    required this.controller,
    required this.loans,
    required this.showBorrower,
    this.header = const [],
  });

  final HelpdeskController controller;
  final List<Loan> loans;
  final bool showBorrower;
  final List<Widget> header;

  Future<void> _refresh(BuildContext context) async {
    final error = await controller.refreshLoans();
    if (error != null && context.mounted) showMessage(context, error);
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: () => _refresh(context),
    child: ListView(
      padding: pagePadding,
      children: [
        ...header,
        if (loans.isEmpty)
          const EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Belum ada peminjaman',
            message: 'Peminjaman yang diajukan akan muncul di sini.',
          )
        else
          for (final (index, loan) in loans.indexed) ...[
            if (index > 0) const SizedBox(height: 8),
            LoanCard(
              controller: controller,
              loan: loan,
              showBorrower: showBorrower,
            ),
          ],
      ],
    ),
  );
}

class MyLoansPage extends StatelessWidget {
  const MyLoansPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => RequestPageShell(
      title: 'Peminjaman saya',
      body: _LoanList(
        controller: controller,
        loans: controller.myLoans,
        showBorrower: false,
      ),
    ),
  );
}

/// Semua peminjaman untuk staf IT, disaring per status.
class LoanManagePage extends StatefulWidget {
  const LoanManagePage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  State<LoanManagePage> createState() => _LoanManagePageState();
}

class _LoanManagePageState extends State<LoanManagePage> {
  LoanStatus? _filter;

  int _count(LoanStatus status) =>
      widget.controller.loans.where((loan) => loan.status == status).length;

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
                  if (_count(status) > 0) status,
              ],
              selected: selected,
              allLabel: 'Semua (${widget.controller.loans.length})',
              label: (status) => '${status.label} (${_count(status)})',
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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final all = widget.controller.loans;
      final shown = [
        for (final loan in all)
          if (_filter == null || loan.status == _filter) loan,
      ];
      return RequestPageShell(
        title: 'Kelola peminjaman',
        body: _LoanList(
          controller: widget.controller,
          showBorrower: true,
          loans: shown,
          header: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    [
                      '${shown.length} dari ${all.length} peminjaman.',
                      if (_filter case final status?) 'Filter: ${status.label}',
                    ].join(' '),
                    style: AppText.meta,
                  ),
                ),
                FilterButton(
                  tooltip: 'Filter status peminjaman',
                  onPressed: _openFilter,
                  activeFilters: _filter == null ? 0 : 1,
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
        ),
      );
    },
  );
}

/// Detail peminjaman. Staf IT menyetujui, menyerahkan, dan menerima kembali;
/// peminjam dapat membatalkan selama barang belum diambil.
class LoanDetailPage extends StatelessWidget {
  const LoanDetailPage({super.key, required this.controller, required this.id});

  final HelpdeskController controller;
  final int id;

  Future<void> _reject(BuildContext context, Loan loan) async {
    final note = await askText(
      context,
      title: 'Tolak peminjaman',
      label: 'Alasan penolakan',
      action: 'Tolak',
      actionColor: danger,
    );
    if (note != null && context.mounted) {
      await _run(context, () => controller.rejectLoan(loan, note));
    }
  }

  Future<void> _cancel(BuildContext context, Loan loan) async {
    final note = await askText(
      context,
      title: 'Batalkan peminjaman',
      label: 'Alasan pembatalan',
      action: 'Batalkan peminjaman',
      actionColor: danger,
    );
    if (note != null && context.mounted) {
      await _run(context, () => controller.cancelLoan(loan, note));
    }
  }

  Future<void> _checkout(BuildContext context, Loan loan) async {
    final result = await showSheet<({XFile photo, String? note})>(
      context,
      const _CheckoutSheet(),
    );
    if (result != null && context.mounted) {
      await _run(
        context,
        () => controller.checkoutLoan(loan, result.photo, result.note),
      );
    }
  }

  Future<void> _return(BuildContext context, Loan loan) async {
    final result =
        await showSheet<({Map<int, LoanCondition> conditions, String? note})>(
          context,
          _ReturnSheet(loan),
        );
    if (result != null && context.mounted) {
      await _run(
        context,
        () => controller.returnLoan(loan, result.conditions, result.note),
      );
    }
  }

  Future<void> _openChat(BuildContext context, Loan loan) async {
    HelpdeskTicket? ticket;
    await _run(context, () async {
      try {
        ticket = await controller.loanTicket(loan);
        return null;
      } on ApiException catch (e) {
        return e.message;
      }
    });
    if (ticket == null || !context.mounted) return;
    pushPage(
      context,
      RequestChatPage(
        controller: controller,
        ticket: ticket!,
        isAssignedTask: loan.borrowerId != controller.userId,
      ),
    );
  }

  List<Widget> _actions(BuildContext context, Loan loan) {
    final isIt = controller.isItStaff;
    final mine = loan.borrowerId == controller.userId;
    Widget secondary(String label, VoidCallback onPressed, {Color? color}) =>
        Expanded(
          child: OutlinedButton(
            onPressed: onPressed,
            style: secondaryButton(color ?? accentBlue),
            child: Text(label),
          ),
        );
    final handOver = FilledButton(
      onPressed: () => _checkout(context, loan),
      style: primaryButton(),
      child: const Text('Serahkan barang'),
    );
    return switch (loan.status) {
      LoanStatus.waiting when isIt => [
        handOver,
        Row(
          spacing: 8,
          children: [
            secondary(
              'Setujui',
              () => _run(context, () => controller.approveLoan(loan)),
            ),
            secondary('Tolak', () => _reject(context, loan), color: danger),
          ],
        ),
      ],
      LoanStatus.approved when isIt => [
        handOver,
        Row(
          children: [
            secondary('Batalkan', () => _cancel(context, loan), color: danger),
          ],
        ),
      ],
      LoanStatus.borrowed when isIt => [
        FilledButton(
          onPressed: () => _return(context, loan),
          style: primaryButton(),
          child: const Text('Terima pengembalian'),
        ),
      ],
      LoanStatus.waiting || LoanStatus.approved when mine => [
        OutlinedButton(
          onPressed: () => _cancel(context, loan),
          style: secondaryButton(danger),
          child: const Text('Batalkan peminjaman'),
        ),
      ],
      _ => const [],
    };
  }

  /// Arahan untuk peminjam sesuai status; staf IT melihat tombol aksi.
  String? _guide(Loan loan) => switch (loan.status) {
    LoanStatus.waiting => 'Datang ke ruang IT untuk mengambil barang.',
    LoanStatus.approved => 'Barang sudah disiapkan. Ambil di ruang IT.',
    LoanStatus.borrowed => 'Kembalikan barang ke ruang IT setelah selesai.',
    _ => null,
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final loan = controller.findLoan(id);
      if (loan == null) {
        return const RequestPageShell(
          title: 'Detail peminjaman',
          body: EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Peminjaman tidak ditemukan',
            message: 'Data mungkin sudah berubah. Muat ulang daftar.',
          ),
        );
      }
      final actions = _actions(context, loan);
      final guide = controller.isItStaff ? null : _guide(loan);
      return RequestPageShell(
        title: 'Detail peminjaman',
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: pagePadding,
                children: [
                  HeroSlip(
                    color: loan.isLate ? danger : blue,
                    icon: loan.icon,
                    title: loan.title,
                    status: loan.isLate ? 'Terlambat' : loan.status.label,
                    stubText: loan.number ?? '${loan.items.length} barang',
                  ),
                  const SizedBox(height: 12),
                  InfoCard(
                    children: [
                      InfoRow('Peminjam', loan.borrower),
                      if (loan.borrowerUnit != null)
                        InfoRow('Departemen asal', loan.borrowerUnit!),
                      InfoRow('Keperluan', loan.purpose),
                      InfoRow('Diajukan', formatDay(loan.createdAt)),
                      if (loan.borrowedAt != null)
                        InfoRow('Diambil', formatDay(loan.borrowedAt!)),
                      if (loan.until != null)
                        InfoRow('Batas kembali', formatDay(loan.until!)),
                      if (loan.returnedAt != null)
                        InfoRow('Dikembalikan', formatDay(loan.returnedAt!)),
                      if (loan.note != null) InfoRow('Catatan', loan.note!),
                    ],
                  ),
                  if (loan.isLate) ...[
                    const SizedBox(height: 12),
                    const InlineNotice(
                      'Masa pinjam sudah lewat. Mohon segera kembalikan barang.',
                      icon: Icons.warning_amber_rounded,
                    ),
                  ] else if (guide != null) ...[
                    const SizedBox(height: 12),
                    InlineNotice(guide, icon: Icons.info_outline_rounded),
                  ],
                  SectionTitle(
                    'Barang',
                    badge: CountBadge(loan.items.length, label: 'barang'),
                  ),
                  InfoCard(
                    children: [
                      for (final (index, line) in loan.items.indexed) ...[
                        if (index > 0) cardDivider,
                        Row(
                          children: [
                            LeadingIcon(line.asset.icon),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    line.asset.name,
                                    style: AppText.cardTitle,
                                  ),
                                  Text(line.asset.code, style: AppText.meta),
                                ],
                              ),
                            ),
                            if (line.condition case final condition?)
                              condition == LoanCondition.good
                                  ? Tag(
                                      condition.label,
                                      color: success,
                                      tint: successTint,
                                    )
                                  : Tag(
                                      condition.label,
                                      color: danger,
                                      tint: dangerTint,
                                    ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  if (loan.ticketId != null) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => _openChat(context, loan),
                      style: secondaryButton(),
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                      label: const Text('Percakapan'),
                    ),
                  ],
                ],
              ),
            ),
            if (actions.isNotEmpty) BottomBar(children: actions),
          ],
        ),
      );
    },
  );
}

/// Serah terima: foto peminjam wajib, catatan opsional.
class _CheckoutSheet extends StatefulWidget {
  const _CheckoutSheet();

  @override
  State<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<_CheckoutSheet> {
  final _note = TextEditingController();
  XFile? _photo;
  bool _photoMissing = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (photo != null && mounted) setState(() => _photo = photo);
    } catch (_) {
      if (mounted) showMessage(context, 'Kamera tidak dapat dibuka.');
    }
  }

  void _save() {
    final photo = _photo;
    if (photo == null) {
      setState(() => _photoMissing = true);
      return;
    }
    final note = _note.text.trim();
    Navigator.pop(context, (photo: photo, note: note.isEmpty ? null : note));
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Serahkan barang',
    subtitle: 'Foto peminjam saat menerima barang.',
    children: [
      FilledButton.icon(
        onPressed: _takePhoto,
        style: photoButton,
        icon: const Icon(Icons.photo_camera_outlined, size: 18),
        label: Text(_photo == null ? 'Foto peminjam' : 'Ganti foto'),
      ),
      if (_photo != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Foto terpilih: ${_photo!.name}', style: AppText.meta),
        )
      else if (_photoMissing)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Ambil foto peminjam terlebih dahulu.',
            style: AppText.meta.copyWith(color: danger),
          ),
        ),
      const SizedBox(height: 12),
      TextField(
        controller: _note,
        style: AppText.field,
        textCapitalization: TextCapitalization.sentences,
        decoration: fieldStyle('Catatan (opsional)'),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _save,
        style: primaryButton(),
        child: const Text('Konfirmasi serah terima'),
      ),
    ],
  );
}

/// Pengembalian: kondisi tiap barang dan catatan.
class _ReturnSheet extends StatefulWidget {
  const _ReturnSheet(this.loan);

  final Loan loan;

  @override
  State<_ReturnSheet> createState() => _ReturnSheetState();
}

class _ReturnSheetState extends State<_ReturnSheet> {
  final _note = TextEditingController();
  late final _conditions = {
    for (final line in widget.loan.items) line.asset.id: LoanCondition.good,
  };

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final note = _note.text.trim();
    Navigator.pop(context, (
      conditions: _conditions,
      note: note.isEmpty ? null : note,
    ));
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Terima pengembalian',
    subtitle: 'Barang yang rusak otomatis masuk perawatan.',
    children: [
      for (final line in widget.loan.items) ...[
        Text(
          '${line.asset.name} · ${line.asset.code}',
          style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        SegmentedButton<LoanCondition>(
          key: ValueKey('loan-condition-${line.asset.id}'),
          showSelectedIcon: false,
          segments: [
            for (final condition in LoanCondition.values)
              ButtonSegment(value: condition, label: Text(condition.label)),
          ],
          selected: {_conditions[line.asset.id]!},
          onSelectionChanged: (value) =>
              setState(() => _conditions[line.asset.id] = value.single),
        ),
        const SizedBox(height: 12),
      ],
      TextField(
        controller: _note,
        style: AppText.field,
        textCapitalization: TextCapitalization.sentences,
        decoration: fieldStyle('Catatan (opsional)'),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _save,
        style: primaryButton(),
        child: const Text('Konfirmasi pengembalian'),
      ),
    ],
  );
}

/// Inventaris IT untuk staf IT: semua barang, disaring per status.
class AssetInventoryPage extends StatefulWidget {
  const AssetInventoryPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  State<AssetInventoryPage> createState() => _AssetInventoryPageState();
}

class _AssetInventoryPageState extends _AssetListState<AssetInventoryPage> {
  final _search = TextEditingController();
  AssetStatus? _filter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  int _count(AssetStatus status) =>
      assets.where((asset) => asset.status == status).length;

  Future<void> _openFilter() async {
    var selected = _filter;
    final applied = await showSheet<bool>(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) => SheetFrame(
          title: 'Filter barang',
          children: [
            FilterGroup<AssetStatus>(
              title: 'Status',
              options: [
                for (final status in AssetStatus.values)
                  if (_count(status) > 0) status,
              ],
              selected: selected,
              allLabel: 'Semua (${assets.length})',
              label: (status) => '${status.label} (${_count(status)})',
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

  @override
  HelpdeskController get controller => widget.controller;

  @override
  String? get statusFilter => null;

  @override
  List<LoanAsset> get visible => [
    for (final asset in super.visible)
      if (_filter == null || asset.status == _filter) asset,
  ];

  Future<void> _toggle(LoanAsset asset) async {
    final target = asset.status == AssetStatus.maintenance
        ? AssetStatus.available
        : AssetStatus.maintenance;
    final confirmed = await showSheet<bool>(
      context,
      SheetFrame(
        title: asset.name,
        subtitle: _assetLine(asset),
        children: [
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: primaryButton(),
            child: Text(
              target == AssetStatus.maintenance
                  ? 'Tandai dalam perawatan'
                  : 'Tandai tersedia',
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final done = await _run(
      context,
      () => controller.setAssetStatus(asset, target),
    );
    if (done) await load();
  }

  @override
  Widget build(BuildContext context) {
    final empty = placeholder(
      emptyTitle: 'Belum ada barang',
      empty: 'Barang inventaris IT akan muncul di sini.',
    );
    return RequestPageShell(
      title: 'Inventaris IT',
      body: Column(
        children: [
          Expanded(child: _list(empty)),
          BottomBar(
            children: [
              FilledButton.icon(
                onPressed: _add,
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

  Future<void> _add() async {
    final added = await showSheet<bool>(
      context,
      _AssetFormSheet(controller: controller),
    );
    if (added != true || !mounted) return;
    showMessage(context, 'Barang ditambahkan.');
    await load();
  }

  Widget _list(Widget? empty) {
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: pagePadding,
        children: [
          SearchFilterBar(
            controller: _search,
            hint: 'Cari nama, kode, lokasi, atau serial',
            onChanged: (value) => setState(() => query = value),
            onCleared: () => setState(() => query = ''),
            onFilter: _openFilter,
            filterTooltip: 'Filter status barang',
            activeFilters: _filter == null ? 0 : 1,
          ),
          const SizedBox(height: 14),
          if (empty != null)
            empty
          else
            for (final (index, asset) in visible.indexed) ...[
              if (index > 0) const SizedBox(height: 8),
              RecordCard(
                cardKey: ValueKey('inventory-asset-${asset.id}'),
                leading: LeadingIcon(asset.icon, color: asset.status.color),
                title: asset.name,
                subtitle: _assetLine(asset),
                status: _assetTag(asset.status),
                details: [
                  if (asset.borrower != null)
                    Text('Dipinjam ${asset.borrower}', style: AppText.meta),
                  if (asset.serial != null)
                    Text('Serial ${asset.serial}', style: AppText.meta),
                ],
                // Barang yang dipesan atau dipinjam diatur lewat peminjaman.
                onTap:
                    asset.status == AssetStatus.available ||
                        asset.status == AssetStatus.maintenance
                    ? () => _toggle(asset)
                    : null,
              ),
            ],
        ],
      ),
    );
  }
}

/// Tambah barang inventaris IT. Galat validasi server tampil per isian.
class _AssetFormSheet extends StatefulWidget {
  const _AssetFormSheet({required this.controller});

  final HelpdeskController controller;

  @override
  State<_AssetFormSheet> createState() => _AssetFormSheetState();
}

class _AssetFormSheetState extends State<_AssetFormSheet> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _serial = TextEditingController();
  final _location = TextEditingController();
  ApiException? _error;

  @override
  void dispose() {
    for (final field in [_code, _name, _serial, _location]) {
      field.dispose();
    }
    super.dispose();
  }

  String? _optional(TextEditingController field) {
    final value = field.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    var saved = false;
    await ProcessingActions.run(context, () async {
      try {
        await widget.controller.createAsset(
          code: _code.text.trim(),
          name: _name.text.trim(),
          serial: _optional(_serial),
          location: _optional(_location),
        );
        saved = true;
      } on ApiException catch (e) {
        _error = e;
      }
    });
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() {});
      if (_error case final error? when !error.isValidation) {
        showMessage(context, error.message);
      }
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String key, {
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      style: AppText.field,
      decoration: fieldStyle(required ? label : '$label (opsional)')
          .copyWith(errorText: _error?.firstError(key)),
      validator: required
          ? (value) => (value?.trim().isEmpty ?? true)
                ? 'Bagian ini wajib diisi.'
                : null
          : null,
    ),
  );

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Tambah barang IT',
    children: [
      Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(_code, 'Kode barang', 'code', required: true),
            _field(_name, 'Nama barang', 'name', required: true),
            _field(_serial, 'Nomor seri', 'serial'),
            _field(_location, 'Lokasi', 'location'),
          ],
        ),
      ),
      const SizedBox(height: 6),
      FilledButton(
        onPressed: _save,
        style: primaryButton(),
        child: const Text('Simpan barang'),
      ),
    ],
  );
}

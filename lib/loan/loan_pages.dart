import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../request/request_page_shell.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/ui.dart';
import 'loan_model.dart';

Widget _loanTag(Loan loan) => loan.isLate
    ? const Tag('Terlambat', color: danger, tint: dangerTint)
    : Tag(loan.status.label, color: loan.status.color, tint: loan.status.tint);

Widget _stockTag(LoanItem item) => item.stock == 0
    ? const Tag('Stok habis', color: danger, tint: dangerTint)
    : Tag('Tersedia ${item.stock}', color: success, tint: successTint);

/// Kartu peminjaman: dipakai di Beranda dan daftar peminjaman.
class LoanCard extends StatelessWidget {
  const LoanCard({super.key, required this.controller, required this.loan});

  final HelpdeskController controller;
  final Loan loan;

  @override
  Widget build(BuildContext context) => RecordCard(
    leading: LeadingIcon(loan.item.icon),
    title: loan.item.name,
    subtitle: 'Jumlah ${loan.quantity}',
    status: _loanTag(loan),
    details: [
      Text(
        formatDayRange(loan.from, loan.until),
        style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w600),
      ),
      Text(loan.location, style: AppText.meta),
    ],
    onTap: () =>
        pushPage(context, LoanDetailPage(controller: controller, id: loan.id)),
  );
}

/// Kepala kartu detail: ikon barang, nama, dan chip status.
Widget _heading(IconData icon, String title, Widget tag) => Row(
  children: [
    LeadingIcon(icon, size: 48),
    const SizedBox(width: 12),
    Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.intro,
          ),
          const SizedBox(height: 6),
          tag,
        ],
      ),
    ),
  ],
);

class LoanCatalogPage extends StatelessWidget {
  const LoanCatalogPage({super.key, required this.controller, this.unit});

  final HelpdeskController controller;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final items = loanItems
        .where((item) => unit == null || item.unit == unit)
        .toList();
    final units = items.map((item) => item.unit).toSet();
    return RequestPageShell(
      title: 'Pinjam barang',
      body: ListView(
        padding: pagePadding,
        children: [
          Panel(
            children: [
              PanelRow(
                icon: Icons.history_rounded,
                title: 'Peminjaman saya',
                subtitle: 'Lihat status dan riwayat pinjaman',
                onTap: () =>
                    pushPage(context, MyLoansPage(controller: controller)),
              ),
            ],
          ),
          for (final group in units) ...[
            SectionTitle(group),
            for (final (index, item)
                in items.where((item) => item.unit == group).indexed) ...[
              if (index > 0) const SizedBox(height: 8),
              RecordCard(
                leading: LeadingIcon(item.icon),
                title: item.name,
                subtitle: item.condition,
                status: _stockTag(item),
                onTap: () => pushPage(
                  context,
                  LoanItemPage(controller: controller, item: item),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class LoanItemPage extends StatelessWidget {
  const LoanItemPage({super.key, required this.controller, required this.item});

  final HelpdeskController controller;
  final LoanItem item;

  @override
  Widget build(BuildContext context) {
    final used = controller.loans.where(
      (loan) =>
          loan.item == item &&
          (loan.status == LoanStatus.borrowed ||
              loan.status == LoanStatus.approved),
    );
    return RequestPageShell(
      title: 'Detail barang',
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: pagePadding,
              children: [
                _ItemHero(
                  item: item,
                  inUse: used.fold(0, (sum, loan) => sum + loan.quantity),
                ),
                const SizedBox(height: 12),
                InfoCard(
                  children: [
                    InfoRow('Kondisi', item.condition),
                    InfoRow('Dikelola oleh', item.unit),
                    InfoRow(
                      'Jadwal terpakai',
                      used.isEmpty
                          ? 'Belum ada'
                          : used
                                .map(
                                  (loan) =>
                                      '${formatDayRange(loan.from, loan.until)} (${loan.quantity})',
                                )
                                .join('\n'),
                    ),
                  ],
                ),
                if (item.stock == 0) ...[
                  const SizedBox(height: 12),
                  const InlineNotice(
                    'Semua unit sedang dipinjam. Coba lagi setelah ada yang '
                    'dikembalikan.',
                    icon: Icons.info_outline_rounded,
                  ),
                ],
              ],
            ),
          ),
          BottomBar(
            children: [
              FilledButton(
                onPressed: item.stock == 0
                    ? null
                    : () => showSheet<void>(
                        context,
                        LoanFormPage(controller: controller, item: item),
                      ),
                style: primaryButton(),
                child: const Text('Ajukan peminjaman'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class LoanFormPage extends StatefulWidget {
  const LoanFormPage({super.key, required this.controller, required this.item});

  final HelpdeskController controller;
  final LoanItem item;

  @override
  State<LoanFormPage> createState() => _LoanFormPageState();
}

class _LoanFormPageState extends State<LoanFormPage> {
  final _form = GlobalKey<FormState>();
  final _purpose = TextEditingController();
  final _location = TextEditingController();
  int _quantity = 1;
  DateTimeRange? _range;
  bool _dateMissing = false;

  @override
  void dispose() {
    _purpose.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final range = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      initialDateRange: _range,
    );
    if (range != null && mounted) setState(() => _range = range);
  }

  void _submit() {
    final valid = _form.currentState!.validate();
    final range = _range;
    if (range == null) setState(() => _dateMissing = true);
    if (!valid || range == null) return;
    widget.controller.addLoan((
      item: widget.item,
      quantity: _quantity,
      from: range.start,
      until: range.end,
      purpose: _purpose.text.trim(),
      location: _location.text.trim(),
    ));
    showMessage(context, 'Peminjaman diajukan, menunggu persetujuan.');
    // Tutup lembar isian, lalu ganti detail barang dengan daftar pinjaman.
    final navigator = Navigator.of(context)..pop();
    navigator.pushReplacement<void, void>(
      MaterialPageRoute(
        builder: (_) => MyLoansPage(controller: widget.controller),
      ),
    );
  }

  Widget _required(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        style: AppText.field,
        textCapitalization: TextCapitalization.sentences,
        decoration: fieldStyle(label),
        validator: (value) =>
            (value?.trim().isEmpty ?? true) ? 'Bagian ini wajib diisi.' : null,
      );

  Widget _quantityStepper() => InputDecorator(
    decoration: fieldStyle(
      'Jumlah',
    ).copyWith(helperText: 'Tersedia ${widget.item.stock} unit'),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              '$_quantity unit',
              style: AppText.field.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Kurangi jumlah',
          onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
          color: accentBlue,
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        IconButton(
          tooltip: 'Tambah jumlah',
          onPressed: _quantity < widget.item.stock
              ? () => setState(() => _quantity++)
              : null,
          color: accentBlue,
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    ),
  );

  Widget _dateField() => InkWell(
    onTap: _pickRange,
    borderRadius: BorderRadius.circular(AppRadius.field),
    child: InputDecorator(
      isEmpty: _range == null,
      decoration: fieldStyle(
        'Tanggal pinjam dan kembali',
        suffixIcon: const Icon(Icons.event_outlined, color: accentBlue),
      ).copyWith(
        errorText: _dateMissing && _range == null
            ? 'Pilih tanggal pinjam dan kembali.'
            : null,
      ),
      child: Text(
        _range == null ? '' : formatDayRange(_range!.start, _range!.end),
        style: AppText.field,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Pinjam ${widget.item.name.toLowerCase()}',
    subtitle: 'Dikelola oleh ${widget.item.unit}.',
    children: [
      Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _quantityStepper(),
            const SizedBox(height: 12),
            _dateField(),
            const SizedBox(height: 12),
            _required(_purpose, 'Keperluan'),
            const SizedBox(height: 12),
            _required(_location, 'Lokasi pemakaian'),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _submit,
              style: primaryButton(),
              child: const Text('Ajukan peminjaman'),
            ),
          ],
        ),
      ),
    ],
  );
}

class MyLoansPage extends StatelessWidget {
  const MyLoansPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final loans = controller.myLoans;
      return RequestPageShell(
        title: 'Peminjaman saya',
        body: ListView(
          padding: pagePadding,
          children: [
            if (loans.isEmpty)
              const EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Belum ada peminjaman',
                message: 'Barang yang Anda ajukan akan muncul di sini.',
              )
            else
              for (final (index, loan) in loans.indexed) ...[
                if (index > 0) const SizedBox(height: 8),
                LoanCard(controller: controller, loan: loan),
              ],
          ],
        ),
      );
    },
  );
}

/// Detail peminjaman: serah terima dan pengembalian.
class LoanDetailPage extends StatefulWidget {
  const LoanDetailPage({super.key, required this.controller, required this.id});

  final HelpdeskController controller;
  final int id;

  @override
  State<LoanDetailPage> createState() => _LoanDetailPageState();
}

class _LoanDetailPageState extends State<LoanDetailPage> {
  XFile? _photo;

  Future<void> _takePhoto() async {
    try {
      final photo = await ImagePicker().pickImage(source: ImageSource.camera);
      if (photo != null && mounted) setState(() => _photo = photo);
    } catch (_) {
      if (mounted) showMessage(context, 'Kamera tidak dapat dibuka.');
    }
  }

  void _set(LoanStatus status) {
    widget.controller.setLoanStatus(widget.id, status);
    setState(() => _photo = null);
  }

  List<Widget> _actions(Loan loan) => switch (loan.status) {
    LoanStatus.approved => [
      FilledButton(
        onPressed: () => _set(LoanStatus.borrowed),
        style: primaryButton(),
        child: const Text('Konfirmasi barang diterima'),
      ),
    ],
    LoanStatus.borrowed => [
      FilledButton(
        onPressed: () => _set(LoanStatus.returned),
        style: primaryButton(),
        child: const Text('Kembalikan barang'),
      ),
    ],
    _ => const [],
  };

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, _) {
      final loan = widget.controller.loans.firstWhere(
        (loan) => loan.id == widget.id,
      );
      final actions = _actions(loan);
      final needsPhoto =
          loan.status == LoanStatus.approved ||
          loan.status == LoanStatus.borrowed;
      return RequestPageShell(
        title: 'Detail peminjaman',
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: pagePadding,
                children: [
                  InfoCard(
                    children: [
                      _heading(loan.item.icon, loan.item.name, _loanTag(loan)),
                      cardDivider,
                      InfoRow('Jumlah', '${loan.quantity} unit'),
                      InfoRow('Peminjam', loan.borrower),
                      InfoRow(
                        'Tanggal',
                        formatDayRange(loan.from, loan.until),
                      ),
                      InfoRow('Keperluan', loan.purpose),
                      InfoRow('Lokasi', loan.location),
                      if (loan.note != null) InfoRow('Catatan', loan.note!),
                    ],
                  ),
                  if (loan.isLate) ...[
                    const SizedBox(height: 12),
                    const InlineNotice(
                      'Masa pinjam sudah lewat. Mohon segera kembalikan barang.',
                      icon: Icons.warning_amber_rounded,
                    ),
                  ],
                  if (needsPhoto) ...[
                    const SizedBox(height: 12),
                    FormSection(
                      title: 'Foto kondisi barang',
                      helper: loan.status == LoanStatus.approved
                          ? 'Foto saat barang diterima.'
                          : 'Foto saat barang dikembalikan.',
                      children: [
                        OutlinedButton.icon(
                          onPressed: _takePhoto,
                          style: secondaryButton(),
                          icon: const Icon(
                            Icons.photo_camera_outlined,
                            size: 18,
                          ),
                          label: Text(
                            _photo == null
                                ? 'Foto kondisi barang'
                                : 'Ganti foto kondisi',
                          ),
                        ),
                        if (_photo != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Foto terpilih: ${_photo!.name}',
                              style: AppText.meta,
                            ),
                          ),
                      ],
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

/// Kepala detail barang seperti kartu nilai Affirm: ikon besar, jumlah
/// tersedia sebagai angka fokus, lalu bilah ketersediaan dari data pinjaman.
class _ItemHero extends StatelessWidget {
  const _ItemHero({required this.item, required this.inUse});

  final LoanItem item;
  final int inUse;

  @override
  Widget build(BuildContext context) {
    final total = item.stock + inUse;
    final color = item.stock == 0 ? danger : success;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      decoration: cardSurface,
      child: Column(
        children: [
          LeadingIcon(item.icon, size: 64),
          const SizedBox(height: 12),
          Text(item.name, textAlign: TextAlign.center, style: AppText.intro),
          const SizedBox(height: 14),
          Text('Tersedia', style: AppText.meta),
          const SizedBox(height: 2),
          CountUp(
            item.stock,
            style: AppText.figure.copyWith(fontSize: 44, color: color),
          ),
          // Angka sudah menyebut jumlah tersedia; pil hanya saat stok habis.
          if (item.stock == 0) ...[
            const SizedBox(height: 10),
            _stockTag(item),
          ],
          if (total > 0) ...[
            const SizedBox(height: 16),
            ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: item.stock / total),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    color: success,
                    backgroundColor: paperRaised,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text('${item.stock} tersedia', style: AppText.meta),
                ),
                Text(
                  '$inUse terpakai',
                  style: AppText.meta,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

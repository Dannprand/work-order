import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../request/request_page_shell.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';
import 'loan_model.dart';

Widget _loanTag(Loan loan) => loan.isLate
    ? const Tag('Terlambat', color: danger, tint: Color(0xfffdeaea))
    : Tag(loan.status.label, color: loan.status.color, tint: loan.status.tint);

class LoanCatalogPage extends StatelessWidget {
  const LoanCatalogPage({super.key, required this.controller, this.unit});

  final HelpdeskController controller;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final items = loanItems.where((item) => unit == null || item.unit == unit);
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
                subtitle: 'Status, jatuh tempo dan pengembalian',
                onTap: () =>
                    pushPage(context, MyLoansPage(controller: controller)),
              ),
            ],
          ),
          const SectionTitle('Barang yang bisa dipinjam'),
          Panel(
            children: [
              for (final item in items)
                PanelRow(
                  icon: item.icon,
                  title: item.name,
                  subtitle: item.stock == 0
                      ? 'Stok habis'
                      : 'Tersedia ${item.stock}, ${item.unit}',
                  onTap: () => pushPage(
                    context,
                    LoanItemPage(controller: controller, item: item),
                  ),
                ),
            ],
          ),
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
      title: item.name,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: pagePadding,
              children: [
                Container(
                  height: 160,
                  decoration: requestDetailSurface,
                  child: Icon(item.icon, size: 64, color: accentBlue),
                ),
                const SizedBox(height: 14),
                Panel(
                  children: [
                    PanelRow(title: 'Stok tersedia', subtitle: '${item.stock}'),
                    PanelRow(title: 'Kondisi', subtitle: item.condition),
                    PanelRow(title: 'Dikelola oleh', subtitle: item.unit),
                  ],
                ),
                const SectionTitle('Jadwal terpakai'),
                Panel(
                  children: [
                    if (used.isEmpty)
                      const PanelRow(title: 'Belum ada jadwal terpakai.'),
                    for (final loan in used)
                      PanelRow(
                        title:
                            '${formatDay(loan.from)} sampai ${formatDay(loan.until)}',
                        subtitle: '${loan.quantity} dipinjam',
                      ),
                  ],
                ),
              ],
            ),
          ),
          BottomBar(
            children: [
              FilledButton(
                onPressed: item.stock == 0
                    ? null
                    : () => pushPage(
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
    if (!_form.currentState!.validate()) return;
    final range = _range;
    if (range == null) {
      showMessage(context, 'Pilih tanggal pinjam dan kembali.');
      return;
    }
    widget.controller.addLoan((
      item: widget.item,
      quantity: _quantity,
      from: range.start,
      until: range.end,
      purpose: _purpose.text.trim(),
      location: _location.text.trim(),
    ));
    showMessage(context, 'Peminjaman diajukan, menunggu persetujuan.');
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute(
        builder: (_) => MyLoansPage(controller: widget.controller),
      ),
    );
  }

  Widget _required(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        decoration: fieldStyle(label),
        validator: (value) =>
            (value?.trim().isEmpty ?? true) ? 'Bagian ini wajib diisi.' : null,
      );

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Form peminjaman',
    body: Column(
      children: [
        Expanded(
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: pagePadding,
              child: Column(
                children: [
                  Panel(
                    children: [
                      PanelRow(
                        icon: widget.item.icon,
                        title: widget.item.name,
                        subtitle: 'Tersedia ${widget.item.stock}',
                      ),
                      PanelRow(
                        title: 'Jumlah',
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Kurangi jumlah',
                              onPressed: _quantity > 1
                                  ? () => setState(() => _quantity--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text('$_quantity'),
                            IconButton(
                              tooltip: 'Tambah jumlah',
                              onPressed: _quantity < widget.item.stock
                                  ? () => setState(() => _quantity++)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ),
                      PanelRow(
                        title: 'Tanggal pinjam dan kembali',
                        subtitle: _range == null
                            ? 'Belum dipilih'
                            : '${formatDay(_range!.start)} sampai ${formatDay(_range!.end)}',
                        onTap: _pickRange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _required(_purpose, 'Keperluan'),
                  const SizedBox(height: 12),
                  _required(_location, 'Lokasi pemakaian'),
                ],
              ),
            ),
          ),
        ),
        BottomBar(
          children: [
            FilledButton(
              onPressed: _submit,
              style: primaryButton(),
              child: const Text('Ajukan peminjaman'),
            ),
          ],
        ),
      ],
    ),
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
              Panel(
                children: [
                  for (final loan in loans)
                    PanelRow(
                      icon: loan.item.icon,
                      title: '${loan.item.name} (${loan.quantity})',
                      subtitle: 'Kembali ${formatDay(loan.until)}',
                      trailing: _loanTag(loan),
                      onTap: () => pushPage(
                        context,
                        LoanDetailPage(controller: controller, id: loan.id),
                      ),
                    ),
                ],
              ),
          ],
        ),
      );
    },
  );
}

/// Detail peminjaman: persetujuan, serah terima dan pengembalian.
class LoanDetailPage extends StatefulWidget {
  const LoanDetailPage({
    super.key,
    required this.controller,
    required this.id,
    this.asApprover = false,
  });

  final HelpdeskController controller;
  final int id;
  final bool asApprover;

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

  Future<void> _reject() async {
    final note = await askText(
      context,
      title: 'Tolak peminjaman',
      label: 'Alasan penolakan',
      action: 'Tolak peminjaman',
    );
    if (note != null && mounted) _set(LoanStatus.rejected, note: note);
  }

  void _set(LoanStatus status, {String? note}) {
    widget.controller.setLoanStatus(widget.id, status, note: note);
    setState(() => _photo = null);
  }

  List<Widget> _actions(Loan loan) => switch (loan.status) {
    LoanStatus.waiting when widget.asApprover => [
      FilledButton(
        onPressed: () => _set(LoanStatus.approved),
        style: primaryButton(),
        child: const Text('Setujui peminjaman'),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: _reject,
        style: secondaryButton(danger),
        child: const Text('Tolak peminjaman'),
      ),
    ],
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
                  Align(alignment: Alignment.centerLeft, child: _loanTag(loan)),
                  const SizedBox(height: 12),
                  Panel(
                    children: [
                      PanelRow(
                        icon: loan.item.icon,
                        title: loan.item.name,
                        subtitle: 'Jumlah ${loan.quantity}',
                      ),
                      PanelRow(title: 'Peminjam', subtitle: loan.borrower),
                      PanelRow(
                        title: 'Tanggal',
                        subtitle:
                            '${formatDay(loan.from)} sampai ${formatDay(loan.until)}',
                      ),
                      PanelRow(title: 'Keperluan', subtitle: loan.purpose),
                      PanelRow(title: 'Lokasi', subtitle: loan.location),
                      if (loan.note != null)
                        PanelRow(title: 'Catatan', subtitle: loan.note),
                    ],
                  ),
                  if (needsPhoto) ...[
                    const SectionTitle('Foto kondisi barang'),
                    OutlinedButton.icon(
                      onPressed: _takePhoto,
                      style: secondaryButton(),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: Text(_photo == null ? 'Ambil foto' : 'Ganti foto'),
                    ),
                    if (_photo != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Foto terpilih: ${_photo!.name}',
                          style: const TextStyle(color: muted, fontSize: 11),
                        ),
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

class ApprovalPage extends StatelessWidget {
  const ApprovalPage({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final pending = controller.loans
          .where((loan) => loan.status == LoanStatus.waiting)
          .toList();
      return RequestPageShell(
        title: 'Persetujuan',
        body: ListView(
          padding: pagePadding,
          children: [
            if (pending.isEmpty)
              const EmptyState(
                icon: Icons.how_to_reg_outlined,
                title: 'Tidak ada yang menunggu',
                message: 'Pengajuan peminjaman baru akan muncul di sini.',
              )
            else
              Panel(
                children: [
                  for (final loan in pending)
                    PanelRow(
                      icon: loan.item.icon,
                      title: '${loan.item.name} (${loan.quantity})',
                      subtitle:
                          'Diajukan ${loan.borrower}, mulai ${formatDay(loan.from)}',
                      onTap: () => pushPage(
                        context,
                        LoanDetailPage(
                          controller: controller,
                          id: loan.id,
                          asApprover: true,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      );
    },
  );
}

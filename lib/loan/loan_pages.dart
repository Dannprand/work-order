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

/// Kartu peminjaman: dipakai di Beranda dan daftar peminjaman.
class LoanCard extends StatelessWidget {
  const LoanCard({super.key, required this.controller, required this.loan});

  final HelpdeskController controller;
  final Loan loan;

  @override
  Widget build(BuildContext context) => _ItemCard(
    icon: loan.item.icon,
    title: '${loan.item.name} (${loan.quantity})',
    lines: [
      '${formatDay(loan.from)} sampai ${formatDay(loan.until)}',
      loan.location,
    ],
    tag: _loanTag(loan),
    onTap: () =>
        pushPage(context, LoanDetailPage(controller: controller, id: loan.id)),
  );
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.icon,
    required this.title,
    required this.lines,
    required this.tag,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final List<String> lines;
  final Widget tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ItemIcon(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    for (final text in lines)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          text,
                          style: const TextStyle(color: muted, fontSize: 11),
                        ),
                      ),
                    const SizedBox(height: 8),
                    tag,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ItemIcon extends StatelessWidget {
  const _ItemIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: const BoxDecoration(
      color: Color(0xffe8f2ff),
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: accentBlue, size: 22),
  );
}

Widget _heading(IconData icon, String title, Widget tag) => Row(
  children: [
    _ItemIcon(icon),
    const SizedBox(width: 12),
    Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          tag,
        ],
      ),
    ),
  ],
);

const _cardDivider = Divider(height: 28, thickness: 1, color: line);

Widget _stockTag(LoanItem item) => item.stock == 0
    ? const Tag('Stok habis', color: danger, tint: Color(0xfffdeaea))
    : Tag(
        'Tersedia ${item.stock}',
        color: const Color(0xff166455),
        tint: const Color(0xffdff5ed),
      );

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
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () =>
                  pushPage(context, MyLoansPage(controller: controller)),
              icon: const Icon(Icons.history_rounded, size: 17),
              label: const Text('Peminjaman saya'),
            ),
          ),
          for (final item in items)
            _ItemCard(
              icon: item.icon,
              title: item.name,
              lines: [item.unit],
              tag: _stockTag(item),
              onTap: () => pushPage(
                context,
                LoanItemPage(controller: controller, item: item),
              ),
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
      title: 'Detail barang',
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: pagePadding,
              children: [
                InfoCard(
                  children: [
                    _heading(item.icon, item.name, _stockTag(item)),
                    _cardDivider,
                    InfoRow('Kondisi', item.condition),
                    InfoRow('Dikelola oleh', item.unit),
                    InfoRow(
                      'Jadwal terpakai',
                      used.isEmpty
                          ? 'Belum ada'
                          : used
                                .map(
                                  (loan) =>
                                      '${formatDay(loan.from)} sampai ${formatDay(loan.until)} (${loan.quantity})',
                                )
                                .join('\n'),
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
    if (!_form.currentState!.validate()) return;
    final range = _range;
    if (range == null) {
      setState(() => _dateMissing = true);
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
        decoration: fieldStyle(label),
        validator: (value) =>
            (value?.trim().isEmpty ?? true) ? 'Bagian ini wajib diisi.' : null,
      );

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Pinjam ${widget.item.name.toLowerCase()}',
    children: [
      Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Jumlah (tersedia ${widget.item.stock})',
                    style: const TextStyle(color: ink, fontSize: 13),
                  ),
                ),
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
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickRange,
              style: secondaryButton(),
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text(
                _range == null
                    ? 'Pilih tanggal pinjam dan kembali'
                    : '${formatDay(_range!.start)} sampai ${formatDay(_range!.end)}',
              ),
            ),
            if (_dateMissing && _range == null)
              const Text(
                'Pilih tanggal pinjam dan kembali.',
                style: TextStyle(color: danger, fontSize: 11),
              ),
            const SizedBox(height: 12),
            _required(_purpose, 'Keperluan'),
            const SizedBox(height: 12),
            _required(_location, 'Lokasi pemakaian'),
            const SizedBox(height: 16),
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
              for (final loan in loans)
                LoanCard(controller: controller, loan: loan),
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
                      _cardDivider,
                      InfoRow('Jumlah', '${loan.quantity}'),
                      InfoRow('Peminjam', loan.borrower),
                      InfoRow(
                        'Tanggal',
                        '${formatDay(loan.from)} sampai ${formatDay(loan.until)}',
                      ),
                      InfoRow('Keperluan', loan.purpose),
                      InfoRow('Lokasi', loan.location),
                      if (loan.note != null) InfoRow('Catatan', loan.note!),
                      if (needsPhoto) ...[
                        _cardDivider,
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
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Foto terpilih: ${_photo!.name}',
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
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

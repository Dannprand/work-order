import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../loan/loan_model.dart' show formatDay;
import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/processing_loading.dart';
import '../shared/share_file.dart';
import '../shared/ui.dart';
import 'facility_form_model.dart';

/// Formulir kertas 007/008 milik satu work order.
class FacilityFormsPage extends StatefulWidget {
  const FacilityFormsPage({
    super.key,
    required this.controller,
    required this.job,
  });

  final HelpdeskController controller;
  final HelpdeskTicket job;

  @override
  State<FacilityFormsPage> createState() => _FacilityFormsPageState();
}

class _FacilityFormsPageState extends State<FacilityFormsPage> {
  List<FacilityForm> _forms = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final forms = await widget.controller.facilityForms(widget.job);
      if (mounted) setState(() => _forms = forms);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit(FacilityForm form) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FacilityFormEditPage(
          controller: widget.controller,
          job: widget.job,
          form: form,
        ),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _create() async {
    final type = await showSheet<FacilityFormType>(
      context,
      SheetFrame(
        title: 'Buat formulir',
        subtitle: 'Isian awal diambil dari ${widget.job.number}.',
        highlight: widget.job.number,
        children: [
          for (final type in FacilityFormType.values) ...[
            if (type.index > 0) const SizedBox(height: 8),
            FilledButton(
              onPressed: () => Navigator.pop(context, type),
              style: primaryButton(),
              child: Text(type.title, textAlign: TextAlign.center),
            ),
          ],
        ],
      ),
    );
    if (type == null || !mounted) return;
    FacilityForm? form;
    String? error;
    await ProcessingActions.run(context, () async {
      try {
        form = await widget.controller.newFacilityForm(widget.job, type);
      } on ApiException catch (e) {
        error = e.message;
      }
    });
    if (!mounted) return;
    if (form == null) {
      showError(context, error ?? 'Formulir tidak dapat dibuat.');
      return;
    }
    await _edit(form!);
  }

  List<Widget> _content() {
    if (_loading) return const [ListSkeleton()];
    if (_error != null) {
      return [
        EmptyCard(
          icon: Icons.error_outline_rounded,
          title: 'Formulir gagal dimuat',
          message: _error!,
          actionLabel: 'Coba lagi',
          onAction: _load,
        ),
      ];
    }
    if (_forms.isEmpty) {
      return const [
        EmptyCard(
          icon: Icons.description_outlined,
          title: 'Belum ada formulir',
          message:
              'Buat laporan kerusakan (008) atau permintaan barang/jasa '
              '(007) untuk work order ini.',
        ),
      ];
    }
    return [
      for (final (index, form) in _forms.indexed) ...[
        if (index > 0) const SizedBox(height: 8),
        RecordCard(
          cardKey: ValueKey('facility-form-${form.id}'),
          leading: LeadingIcon(
            form.type == FacilityFormType.damage
                ? Icons.report_problem_outlined
                : Icons.shopping_cart_outlined,
          ),
          title: form.type.title,
          subtitle: form.data.date == null
              ? 'Tanpa tanggal'
              : formatDay(form.data.date!),
          details: [
            Text('${form.data.items.length} barang', style: AppText.meta),
          ],
          footer: [
            ?form.author,
            if (form.updatedAt != null)
              'diperbarui ${formatDay(form.updatedAt!)}',
          ].join(', '),
          onTap: () => _edit(form),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Formulir ${widget.job.number}',
    highlight: widget.job.number,
    body: Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(padding: pagePadding, children: _content()),
          ),
        ),
        BottomBar(
          children: [
            FilledButton.icon(
              onPressed: _create,
              style: primaryButton(),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Buat formulir'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Satu baris tabel barang yang sedang diisi.
class _ItemFields {
  _ItemFields([FacilityFormItem? item])
    : name = TextEditingController(text: item?.name),
      spec = TextEditingController(text: item?.spec),
      qty = TextEditingController(text: item?.qty),
      extra = TextEditingController(text: item?.extra);

  final TextEditingController name;
  final TextEditingController spec;
  final TextEditingController qty;
  final TextEditingController extra;

  FacilityFormItem get value => (
    name: name.text.trim(),
    spec: spec.text.trim(),
    qty: qty.text.trim(),
    extra: extra.text.trim(),
  );

  void dispose() {
    for (final field in [name, spec, qty, extra]) {
      field.dispose();
    }
  }
}

/// Isi formulir 007 atau 008: tambah baru atau ubah yang tersimpan.
/// Mengembalikan true bila formulir disimpan atau dihapus.
class FacilityFormEditPage extends StatefulWidget {
  const FacilityFormEditPage({
    super.key,
    required this.controller,
    required this.job,
    required this.form,
  });

  final HelpdeskController controller;
  final HelpdeskTicket job;
  final FacilityForm form;

  @override
  State<FacilityFormEditPage> createState() => _FacilityFormEditPageState();
}

class _FacilityFormEditPageState extends State<FacilityFormEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final FacilityForm _form = widget.form;
  late FacilityFormData _data = _form.data;
  late DateTime? _date = _data.date;
  late DateTime? _estimateDate = _data.estimateDate;
  late String? _unit = _data.unit;
  late FacilityPurpose? _purpose = _data.purpose;
  late final Set<int> _boxes = {..._data.attachments};
  late final _text = {
    'requester_name': _data.requesterName,
    'technician_name': _data.technicianName,
    'reporter_unit': _data.reporterUnit,
    'location': _data.location,
    'asset_name': _data.assetName,
    'asset_brand': _data.assetBrand,
    'asset_sn': _data.assetSn,
    'chronology': _data.chronology,
    'analysis': _data.analysis,
    'purpose_note': _data.purposeNote,
  }.map((key, value) => MapEntry(key, TextEditingController(text: value)));
  late final _items = [for (final item in _data.items) _ItemFields(item)];
  ApiException? _error;

  bool get _isDamage => _form.type == FacilityFormType.damage;

  @override
  void dispose() {
    for (final field in _text.values) {
      field.dispose();
    }
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  String? _value(String key) {
    final value = _text[key]!.text.trim();
    return value.isEmpty ? null : value;
  }

  String? _serverError(String key) => _error?.firstError('data.$key');

  Future<void> _pickDate({required bool estimate}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: (estimate ? _estimateDate : _date) ?? today,
      firstDate: DateTime(today.year - 2),
      lastDate: DateTime(today.year + 2),
    );
    if (picked == null || !mounted) return;
    setState(() => estimate ? _estimateDate = picked : _date = picked);
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!validateForm(_formKey)) return;
    _data = FacilityFormData(
      date: _date,
      unit: _unit,
      requesterName: _value('requester_name'),
      technicianName: _value('technician_name'),
      reporterUnit: _value('reporter_unit'),
      location: _value('location'),
      assetName: _value('asset_name'),
      assetBrand: _value('asset_brand'),
      assetSn: _value('asset_sn'),
      chronology: _value('chronology'),
      analysis: _value('analysis'),
      estimateDate: _estimateDate,
      purpose: _purpose,
      purposeNote: _value('purpose_note'),
      items: [
        for (final item in _items)
          if (item.value case final value
              when [
                value.name,
                value.spec,
                value.qty,
                value.extra,
              ].any((text) => text.isNotEmpty))
            value,
      ],
      attachments: _boxes.toList()..sort(),
      unknown: _data.unknown,
    );
    FacilityForm? saved;
    await ProcessingActions.run(context, () async {
      try {
        saved = await widget.controller.saveFacilityForm(
          widget.job,
          FacilityForm(id: _form.id, type: _form.type, data: _data),
        );
      } on ApiException catch (e) {
        _error = e;
      }
    });
    if (!mounted) return;
    if (saved != null) {
      showMessage(context, 'Formulir disimpan.');
      Navigator.pop(context, true);
      return;
    }
    setState(() {});
    // kesalahan validasi tampil di isiannya; snackbar hanya untuk kesalahan lain.
    if (_error case final error? when !error.isValidation) {
      showError(context, error.message);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showSheet<bool>(
      context,
      SheetFrame(
        title: 'Hapus formulir?',
        subtitle: '${_form.type.title} dihapus dari ${widget.job.number}.',
        highlight: widget.job.number,
        children: [
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: primaryButton(danger),
            child: const Text('Hapus formulir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    String? error;
    await ProcessingActions.run(
      context,
      () async => error = await widget.controller.deleteFacilityForm(_form),
    );
    if (!mounted) return;
    if (error != null) {
      showError(context, error!);
      return;
    }
    showMessage(context, 'Formulir dihapus.');
    Navigator.pop(context, true);
  }

  Widget _field(
    String key,
    String label, {
    bool required = false,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: _text[key],
      minLines: 1,
      maxLines: maxLines,
      style: AppText.field,
      textCapitalization: TextCapitalization.sentences,
      decoration: fieldStyle(required ? label : '$label (opsional)')
          .copyWith(errorText: _serverError(key)),
      validator: required
          ? (value) => (value?.trim().isEmpty ?? true)
                ? 'Bagian ini wajib diisi.'
                : null
          : null,
    ),
  );

  Widget _dateField(
    String label,
    DateTime? value,
    String key, {
    required bool estimate,
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: FormField<DateTime>(
      validator: (_) => required && value == null ? 'Pilih tanggal.' : null,
      builder: (field) => InkWell(
        onTap: () => _pickDate(estimate: estimate),
        borderRadius: BorderRadius.circular(AppRadius.field),
        child: InputDecorator(
          isEmpty: value == null,
          decoration:
              fieldStyle(
                required ? label : '$label (opsional)',
                suffixIcon: Icon(Icons.event_outlined, color: accentBlue),
              ).copyWith(
                errorText:
                    _serverError(key) ??
                    (value == null ? field.errorText : null),
              ),
          child: Text(
            value == null ? '' : formatDay(value),
            style: AppText.field,
          ),
        ),
      ),
    ),
  );

  Widget _dropdown<T>(
    String key,
    String label,
    List<T> items,
    T? value,
    String Function(T) itemLabel,
    ValueChanged<T?> onChanged, {
    FormFieldValidator<T>? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppDropdownField<T>(
      label: label,
      items: items,
      initialValue: value,
      itemLabel: itemLabel,
      errorText: _serverError(key),
      onChanged: (value) => setState(() => onChanged(value)),
      validator: validator,
    ),
  );

  Widget _itemCard(int index, _ItemFields item) {
    Widget cell(TextEditingController controller, String label, String key) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextFormField(
            controller: controller,
            style: AppText.field,
            decoration: fieldStyle(label)
                .copyWith(errorText: _serverError('items.$index.$key')),
          ),
        );
    return Container(
      key: ObjectKey(item),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 4),
      decoration: ShapeDecoration(
        color: fieldFill,
        shape: panelShape(
          cut: AppCorner.small,
          side: BorderSide(color: ticketLine),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Barang ${index + 1}', style: AppText.section),
              ),
              IconButton(
                tooltip: 'Hapus barang ${index + 1}',
                onPressed: () => setState(() {
                  _items.remove(item);
                  item.dispose();
                }),
                style: glassCircle(size: 40, color: vivid(danger)),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cell(item.name, 'Nama barang', 'name'),
                cell(item.spec, 'Spesifikasi', 'spec'),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(child: cell(item.qty, 'Jumlah', 'qty')),
                    Expanded(child: cell(item.extra, 'Keterangan', 'extra')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: _form.type.title,
    body: Column(
      children: [
        Expanded(
          child: Form(
            key: _formKey,
            // Column agar semua isian tetap divalidasi walau di luar layar.
            child: SingleChildScrollView(
              padding: pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FormSection(
                    step: 1,
                    title: 'Kepala formulir',
                    children: [
                      _dateField(
                        'Tanggal',
                        _date,
                        'date',
                        estimate: false,
                        required: true,
                      ),
                      _dropdown(
                        'unit',
                        'Unit',
                        {...facilityFormUnits, ?_unit}.toList(),
                        _unit,
                        (value) => value,
                        (value) => _unit = value,
                        validator: (value) =>
                            value == null ? 'Pilih unit.' : null,
                      ),
                      _field('requester_name', 'Nama pemohon', required: true),
                      _field('technician_name', 'Nama teknisi', required: true),
                      if (_isDamage) _field('reporter_unit', 'Unit pelapor'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isDamage)
                    FormSection(
                      step: 2,
                      title: 'Kerusakan',
                      children: [
                        _field('location', 'Lokasi', required: true),
                        _field('asset_name', 'Nama aset'),
                        _field('asset_brand', 'Merek / tipe'),
                        _field('asset_sn', 'Nomor seri'),
                        _field('chronology', 'Kronologi', maxLines: 5),
                        _field('analysis', 'Analisis', maxLines: 4),
                        _dateField(
                          'Perkiraan selesai',
                          _estimateDate,
                          'estimate_date',
                          estimate: true,
                        ),
                      ],
                    )
                  else
                    FormSection(
                      step: 2,
                      title: 'Keperluan',
                      children: [
                        _dropdown(
                          'purpose',
                          'Jenis keperluan (opsional)',
                          FacilityPurpose.values,
                          _purpose,
                          (value) => value.label,
                          (value) => _purpose = value,
                        ),
                        _field(
                          'purpose_note',
                          'Keterangan keperluan',
                          maxLines: 4,
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  FormSection(
                    step: 3,
                    title: 'Daftar barang',
                    helper: 'Barang atau suku cadang yang dibutuhkan.',
                    children: [
                      for (final (index, item) in _items.indexed)
                        _itemCard(index, item),
                      OutlinedButton.icon(
                        onPressed: () =>
                            setState(() => _items.add(_ItemFields())),
                        style: compactOutlinedButton(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah barang'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FormSection(
                    step: 4,
                    title: 'Lampiran',
                    helper: 'Pilih kotak lampiran sesuai urutan di formulir kertas.',
                    children: [
                      AppMultiDropdownField<int>(
                        label: 'Lampiran (opsional)',
                        items: [
                          for (
                            var box = 0;
                            box < facilityFormAttachmentBoxes;
                            box++
                          )
                            box,
                        ],
                        itemLabel: (box) => 'Lampiran ${box + 1}',
                        selected: _boxes,
                        // Set.remove gagal berarti belum dipilih.
                        onToggle: (box) => setState(() {
                          if (!_boxes.remove(box)) _boxes.add(box);
                        }),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        BottomBar(
          children: [
            if (_form.id != null)
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => downloadAndShare(
                        context,
                        () => widget.controller.facilityFormPdf(_form),
                        name: downloadFileName(
                          'Form ${_form.type.code}',
                          details: [widget.job.number],
                          extension: 'pdf',
                        ),
                        mimeType: 'application/pdf',
                      ),
                      style: compactOutlinedButton(),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text('Unduh PDF'),
                    ),
                  ),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _delete,
                      style: compactOutlinedButton(danger),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus'),
                    ),
                  ),
                ],
              ),
            FilledButton(
              onPressed: _save,
              style: primaryButton(),
              child: const Text('Simpan formulir'),
            ),
          ],
        ),
      ],
    ),
  );
}

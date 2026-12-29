import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/photo_picker.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'facility_job_model.dart';

/// Prioritas work order di server, dengan label yang sama seperti tiket.
const facilityPriorities = {
  'normal': Urgency.normal,
  'urgent': Urgency.urgent,
  'development': Urgency.development,
};

/// Batas foto per progres, sesuai server.
const maxUpdatePhotos = 6;

String? _required(String? value) =>
    (value?.trim().isEmpty ?? true) ? 'Bagian ini wajib diisi.' : null;

String? _optional(TextEditingController field) {
  final value = field.text.trim();
  return value.isEmpty ? null : value;
}

/// Isian klasifikasi: jenis pekerjaan, prioritas, skala, lingkup,
/// pelaksana, dan inventaris terkait. Dipakai saat mengambil dan mengubah.
class FacilityClassificationFields extends StatefulWidget {
  const FacilityClassificationFields({
    super.key,
    required this.options,
    required this.initial,
    required this.onChanged,
    this.scaleRequired = false,
    this.error,
  });

  final FacilityJobOptions options;
  final FacilityClassification initial;
  final ValueChanged<FacilityClassification> onChanged;
  final bool scaleRequired;
  final ApiException? error;

  @override
  State<FacilityClassificationFields> createState() =>
      _FacilityClassificationFieldsState();
}

class _FacilityClassificationFieldsState
    extends State<FacilityClassificationFields> {
  late String _jobType = widget.initial.jobType;
  late String _priority = widget.initial.priority;
  late FacilityScale? _scale = widget.initial.scale;
  late final _scope = TextEditingController(text: widget.initial.scope);
  late final _engineering = TextEditingController(
    text: widget.initial.scopeEngineering,
  );
  late final _inventory = TextEditingController(
    text: widget.initial.inventoryNo,
  );
  final _focus = [FocusNode(), FocusNode(), FocusNode()];

  @override
  void dispose() {
    for (final field in [_scope, _engineering, _inventory]) {
      field.dispose();
    }
    for (final node in _focus) {
      node.dispose();
    }
    super.dispose();
  }

  void _changed() => widget.onChanged((
    jobType: _jobType,
    priority: _priority,
    scope: _optional(_scope),
    scopeEngineering: _optional(_engineering),
    scale: _scale,
    inventoryNo: _optional(_inventory),
  ));

  Widget _dropdown<T>(
    String key,
    String label,
    List<T> items,
    T? value,
    String Function(T) itemLabel,
    ValueChanged<T> onSelect, {
    FormFieldValidator<T>? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppDropdownField<T>(
      label: label,
      items: items,
      initialValue: value,
      itemLabel: itemLabel,
      errorText: widget.error?.firstError(key),
      onChanged: (value) {
        if (value == null) return;
        setState(() => onSelect(value));
        _changed();
      },
      validator: validator,
    ),
  );

  /// Panah yang membuka semua saran, untuk daftar saran yang pendek.
  Widget _allOptions(
    TextEditingController controller,
    String label,
    List<String> options,
    double width,
  ) => PopupMenuButton<String>(
    tooltip: 'Pilihan ${label.toLowerCase()}',
    icon: Icon(Icons.keyboard_arrow_down_rounded, color: muted),
    color: pageSurface,
    position: PopupMenuPosition.under,
    constraints: BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: 360,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
    ),
    onOpened: () => FocusManager.instance.primaryFocus?.unfocus(),
    onSelected: (value) {
      controller.text = value;
      _changed();
    },
    itemBuilder: (_) => [
      for (final option in options)
        PopupMenuItem(
          value: option,
          child: Text(option, style: AppText.field),
        ),
    ],
  );

  /// Isian teks dengan saran dari server, tetap boleh diisi bebas.
  Widget _suggested(
    TextEditingController controller,
    FocusNode focusNode,
    String label,
    String key,
    List<String> suggestions, {
    Map<String, String> captions = const {},
    bool showAll = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: RawAutocomplete<String>(
      textEditingController: controller,
      focusNode: focusNode,
      optionsBuilder: (value) {
        final needle = value.text.trim().toLowerCase();
        return suggestions.where(
          (option) =>
              needle.isEmpty ||
              option.toLowerCase().contains(needle) ||
              (captions[option]?.toLowerCase().contains(needle) ?? false),
        );
      },
      onSelected: (_) => _changed(),
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
          LayoutBuilder(
            builder: (context, box) => TextFormField(
              controller: controller,
              focusNode: focusNode,
              style: AppText.field,
              onChanged: (_) => _changed(),
              decoration: fieldStyle(
                '$label (opsional)',
                suffixIcon: showAll && suggestions.isNotEmpty
                    ? _allOptions(controller, label, suggestions, box.maxWidth)
                    : null,
              ).copyWith(errorText: widget.error?.firstError(key)),
            ),
          ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          color: pageSurface,
          borderRadius: BorderRadius.circular(AppRadius.field),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220, maxWidth: 360),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    dense: true,
                    title: Text(option, style: AppText.bodySmall),
                    subtitle: captions[option] == null
                        ? null
                        : Text(captions[option]!, style: AppText.meta),
                    onTap: () => onSelected(option),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _dropdown(
          'job_type',
          'Jenis pekerjaan',
          {...options.jobTypes, _jobType}.toList(),
          _jobType,
          (value) => value,
          (value) => _jobType = value,
        ),
        _dropdown(
          'priority',
          'Prioritas',
          facilityPriorities.keys.toList(),
          _priority,
          (value) => facilityPriorities[value]!.label,
          (value) => _priority = value,
        ),
        _dropdown(
          'scale',
          widget.scaleRequired ? 'Skala' : 'Skala (opsional)',
          FacilityScale.values,
          _scale,
          (value) => value.label,
          (value) => _scale = value,
          validator: (value) => widget.scaleRequired && value == null
              ? 'Pilih skala pekerjaan.'
              : null,
        ),
        _suggested(
          _scope,
          _focus[0],
          'Lingkup',
          'scope',
          options.scopes,
          showAll: true,
        ),
        _suggested(
          _engineering,
          _focus[1],
          'Pelaksana',
          'scope_engineering',
          const ['In-house', 'Vendor'],
          showAll: true,
        ),
        _suggested(
          _inventory,
          _focus[2],
          'No. inventaris terkait',
          'inventory_no',
          [for (final item in options.inventory) item.no],
          captions: {for (final item in options.inventory) item.no: item.name},
        ),
      ],
    );
  }
}

/// Mengambil work order: klasifikasi dan catatan pertama.
class FacilityTakeSheet extends StatefulWidget {
  const FacilityTakeSheet({
    super.key,
    required this.controller,
    required this.job,
  });

  final HelpdeskController controller;
  final HelpdeskTicket job;

  @override
  State<FacilityTakeSheet> createState() => _FacilityTakeSheetState();
}

class _FacilityTakeSheetState extends State<FacilityTakeSheet> {
  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();
  late FacilityClassification _value =
      (widget.job.facility ??
              const FacilityJobInfo(description: '', status: 'open'))
          .classification;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!validateForm(_form)) return;
    String? error;
    await ProcessingActions.run(
      context,
      () async => error = await widget.controller.takeFacilityJob(
        widget.job,
        _value,
        _note.text.trim(),
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Ambil work order',
    subtitle: 'Nomor ${widget.job.number}',
    highlight: widget.job.number,
    surfaceKey: const ValueKey('facility-take-sheet'),
    children: [
      Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FacilityClassificationFields(
              options: widget.controller.facilityOptions,
              initial: _value,
              scaleRequired: true,
              onChanged: (value) => _value = value,
            ),
            TextFormField(
              controller: _note,
              minLines: 2,
              maxLines: 4,
              style: AppText.field,
              textCapitalization: TextCapitalization.sentences,
              decoration: fieldStyle('Catatan awal'),
              validator: _required,
            ),
          ],
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: 10),
        Text(_error!, style: AppText.meta.copyWith(color: danger)),
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _save,
        style: primaryButton(),
        child: const Text('Ambil dan mulai kerjakan'),
      ),
    ],
  );
}

/// Kirim progres, selesaikan, atau buka kembali: catatan wajib dan foto
/// opsional. [status] null berarti hanya progres.
class FacilityUpdateSheet extends StatefulWidget {
  const FacilityUpdateSheet({
    super.key,
    required this.controller,
    required this.job,
    required this.title,
    required this.noteLabel,
    required this.action,
    this.status,
  });

  final HelpdeskController controller;
  final HelpdeskTicket job;
  final String title;
  final String noteLabel;
  final String action;
  final String? status;

  @override
  State<FacilityUpdateSheet> createState() => _FacilityUpdateSheetState();
}

class _FacilityUpdateSheetState extends State<FacilityUpdateSheet> {
  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();
  final _photos = <TicketAttachment>[];

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    String? error;
    await ProcessingActions.run(
      context,
      () async => error = await widget.controller.postFacilityUpdate(
        widget.job,
        note: _note.text.trim(),
        status: widget.status,
        photos: _photos,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      showMessage(context, error!);
    }
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: widget.title,
    subtitle: 'Nomor ${widget.job.number}',
    highlight: widget.job.number,
    surfaceKey: const ValueKey('facility-update-sheet'),
    children: [
      Form(
        key: _form,
        child: TextFormField(
          controller: _note,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          style: AppText.field,
          textCapitalization: TextCapitalization.sentences,
          decoration: fieldStyle(widget.noteLabel),
          validator: _required,
        ),
      ),
      const SizedBox(height: 14),
      Text('Foto pekerjaan (opsional)', style: AppText.section),
      const SizedBox(height: 8),
      PhotoPickerField(photos: _photos, max: maxUpdatePhotos),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _save,
        style: primaryButton(),
        child: Text(widget.action),
      ),
    ],
  );
}

/// Edit penuh oleh staf Building & Facility.
class FacilityJobEditPage extends StatefulWidget {
  const FacilityJobEditPage({
    super.key,
    required this.controller,
    required this.job,
  });

  final HelpdeskController controller;
  final HelpdeskTicket job;

  @override
  State<FacilityJobEditPage> createState() => _FacilityJobEditPageState();
}

class _FacilityJobEditPageState extends State<FacilityJobEditPage> {
  final _form = GlobalKey<FormState>();
  late final FacilityJobInfo _info = widget.job.facility!;
  late final _description = TextEditingController(text: _info.description);
  late final _location = TextEditingController(text: _info.location);
  late final _floor = TextEditingController(text: _info.floor);
  late final _analysis = TextEditingController(text: _info.analysis);
  late final _progress = TextEditingController(text: _info.progressNote);
  late FacilityClassification _value = _info.classification;
  ApiException? _error;

  @override
  void dispose() {
    for (final field in [
      _description,
      _location,
      _floor,
      _analysis,
      _progress,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!validateForm(_form)) return;
    final info = FacilityJobInfo(
      description: _description.text.trim(),
      status: _info.status,
      location: _optional(_location),
      floor: _optional(_floor),
      jobType: _value.jobType,
      priority: _value.priority,
      scope: _value.scope,
      scopeEngineering: _value.scopeEngineering,
      scale: _value.scale,
      inventoryNo: _value.inventoryNo,
      analysis: _optional(_analysis),
      progressNote: _optional(_progress),
      openedAt: _info.openedAt,
      doneAt: _info.doneAt,
    );
    var saved = false;
    await ProcessingActions.run(context, () async {
      try {
        await widget.controller.updateFacilityJob(widget.job, info);
        saved = true;
      } on ApiException catch (e) {
        _error = e;
      }
    });
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
      return;
    }
    // kesalahan validasi tampil di isiannya; snackbar hanya untuk kesalahan lain.
    setState(() {});
    if (_error case final error? when !error.isValidation) {
      showMessage(context, error.message);
    }
  }

  Widget _text(
    TextEditingController controller,
    String label,
    String key, {
    bool required = false,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      minLines: 1,
      maxLines: maxLines,
      style: AppText.field,
      textCapitalization: TextCapitalization.sentences,
      decoration: fieldStyle(required ? label : '$label (opsional)')
          .copyWith(errorText: _error?.firstError(key)),
      validator: required ? _required : null,
    ),
  );

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Ubah ${widget.job.number}',
    highlight: widget.job.number,
    body: Column(
      children: [
        Expanded(
          child: Form(
            key: _form,
            // Column agar semua isian tetap divalidasi walau di luar layar.
            child: SingleChildScrollView(
              padding: pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FormSection(
                    step: 1,
                    title: 'Laporan',
                    children: [
                      _text(
                        _description,
                        'Deskripsi',
                        'description',
                        required: true,
                        maxLines: 5,
                      ),
                      _text(_location, 'Ruangan', 'location', required: true),
                      _text(_floor, 'Lantai', 'floor', required: true),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FormSection(
                    step: 2,
                    title: 'Klasifikasi',
                    children: [
                      FacilityClassificationFields(
                        options: widget.controller.facilityOptions,
                        initial: _value,
                        error: _error,
                        onChanged: (value) => _value = value,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FormSection(
                    step: 3,
                    title: 'Hasil pemeriksaan',
                    children: [
                      _text(_analysis, 'Analisis', 'analysis', maxLines: 4),
                      _text(
                        _progress,
                        'Catatan progres',
                        'progress_note',
                        maxLines: 3,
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
            FilledButton(
              onPressed: _save,
              style: primaryButton(),
              child: const Text('Simpan perubahan'),
            ),
          ],
        ),
      ],
    ),
  );
}

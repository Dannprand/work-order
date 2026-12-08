import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../loan/loan_pages.dart';
import '../request/request_attachment_image.dart';
import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../shared/branding.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'service_model.dart';

/// Alur lengkap membuat tiket: katalog, form, tinjau, lalu sukses.
Future<void> startNewTicket(
  BuildContext context,
  HelpdeskController controller, {
  required VoidCallback onCreated,
  ServiceUnit? unit,
}) async {
  final request = await Navigator.of(context).push<TicketRequest>(
    MaterialPageRoute(
      builder: (_) => ServiceCatalogPage(controller: controller, unit: unit),
    ),
  );
  if (!context.mounted || request == null) return;
  late final HelpdeskTicket ticket;
  await ProcessingActions.run(context, () {
    ticket = controller.addRequest(request);
  });
  if (!context.mounted) return;
  await Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => _SuccessPage(ticket: ticket)));
  if (context.mounted) onCreated();
}

class ServiceCatalogPage extends StatefulWidget {
  const ServiceCatalogPage({super.key, required this.controller, this.unit});

  final HelpdeskController controller;
  final ServiceUnit? unit;

  @override
  State<ServiceCatalogPage> createState() => _ServiceCatalogPageState();
}

class _ServiceCatalogPageState extends State<ServiceCatalogPage> {
  String _query = '';

  Future<void> _open(ServiceUnit unit, HelpService service) async {
    if (service.isLoan) {
      pushPage(
        context,
        LoanCatalogPage(controller: widget.controller, unit: unit.name),
      );
      return;
    }
    final request = await Navigator.of(context).push<TicketRequest>(
      MaterialPageRoute(
        builder: (_) => ServiceFormPage(unit: unit, service: service),
      ),
    );
    if (request != null && mounted) Navigator.pop(context, request);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final units = widget.unit == null ? serviceUnits : [widget.unit!];
    final sections = [
      for (final unit in units)
        (
          unit,
          unit.services
              .where(
                (service) => '${service.name} ${service.description}'
                    .toLowerCase()
                    .contains(query),
              )
              .toList(),
        ),
    ].where((section) => section.$2.isNotEmpty).toList();
    return RequestPageShell(
      title: 'Pilih layanan',
      body: ListView(
        padding: pagePadding,
        children: [
          Text(
            widget.unit == null
                ? 'Pilih layanan yang paling sesuai dengan keluhan Anda.'
                : 'Layanan unit ${widget.unit!.name}.',
            style: AppText.meta,
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) => setState(() => _query = value),
            style: AppText.field,
            textInputAction: TextInputAction.search,
            decoration: searchFieldStyle('Cari layanan, misalnya printer'),
          ),
          if (sections.isEmpty)
            const EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Layanan tidak ditemukan',
              message: 'Coba kata lain, misalnya "printer" atau "AC".',
            ),
          for (final (unit, services) in sections) ...[
            SectionTitle(unit.name),
            Panel(
              children: [
                for (final service in services)
                  PanelRow(
                    icon: service.icon,
                    iconColor: unitColor(unit),
                    title: service.name,
                    subtitle: service.isLoan
                        ? '${service.description} (peminjaman)'
                        : service.description,
                    onTap: () => _open(unit, service),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PendingImage {
  _PendingImage(this.file);

  final XFile file;
  final description = TextEditingController();
}

class ServiceFormPage extends StatefulWidget {
  const ServiceFormPage({super.key, required this.unit, required this.service});

  final ServiceUnit unit;
  final HelpService service;

  @override
  State<ServiceFormPage> createState() => _ServiceFormPageState();
}

class _ServiceFormPageState extends State<ServiceFormPage> {
  final _form = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _room = TextEditingController();
  final _images = <_PendingImage>[];
  final _details = <String, String>{};
  String _building = buildings.first;
  Urgency _urgency = Urgency.normal;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _room.dispose();
    for (final image in _images) {
      image.description.dispose();
    }
    super.dispose();
  }

  Future<void> _pick({required bool camera}) async {
    try {
      final files = <XFile>[];
      if (camera) {
        final file = await _picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1600,
          imageQuality: 85,
        );
        if (file != null) files.add(file);
      } else {
        files.addAll(
          await _picker.pickMultiImage(
            maxWidth: 1600,
            maxHeight: 1600,
            imageQuality: 85,
            requestFullMetadata: false,
          ),
        );
      }
      if (mounted) setState(() => _images.addAll(files.map(_PendingImage.new)));
    } on PlatformException {
      if (mounted) showMessage(context, 'Gambar tidak dapat dipilih.');
    }
  }

  Future<void> _review() async {
    if (!_form.currentState!.validate()) return;
    _details.clear();
    _form.currentState!.save();
    final request = (
      title: _title.text.trim(),
      description: _description.text.trim(),
      department: widget.unit.name,
      category: widget.service.name,
      location: '$_building, ${_room.text.trim()}',
      urgency: _urgency,
      details: {..._details},
      attachments: [
        for (final image in _images)
          TicketAttachment.file(
            file: image.file,
            description: image.description.text.trim(),
          ),
      ],
    );
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _ReviewPage(request: request)),
    );
    if (confirmed == true && mounted) Navigator.pop(context, request);
  }

  String? _required(String? value) =>
      (value?.trim().isEmpty ?? true) ? 'Bagian ini wajib diisi.' : null;

  Widget _extraField(ServiceField field) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: field.options.isEmpty
        ? TextFormField(
            style: AppText.field,
            decoration: fieldStyle(field.label),
            onSaved: (value) {
              final text = value?.trim() ?? '';
              if (text.isNotEmpty) _details[field.label] = text;
            },
          )
        : AppDropdownField<String>(
            label: field.label,
            items: field.options,
            itemLabel: (option) => option,
            onSaved: (value) {
              if (value != null) _details[field.label] = value;
            },
          ),
  );

  Widget _photoRow(int index, _PendingImage image) => Container(
    key: ObjectKey(image),
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.all(8),
    decoration: ShapeDecoration(
      color: fieldFill,
      shape: panelShape(
        cut: AppCorner.small,
        side: const BorderSide(color: ticketLine),
      ),
    ),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox.square(
            dimension: 56,
            child: RequestAttachmentImage(
              attachment: TicketAttachment.file(
                file: image.file,
                description: '',
              ),
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            controller: image.description,
            style: AppText.field,
            decoration: fieldStyle(
              'Keterangan foto ${index + 1}',
            ).copyWith(fillColor: Colors.white),
          ),
        ),
        IconButton(
          tooltip: 'Hapus gambar ${index + 1}',
          onPressed: () => setState(() => _images.remove(image)),
          color: danger,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: widget.service.name,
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
                  Row(
                    children: [
                      LeadingIcon(widget.service.icon, size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tiket akan dikirim ke unit ${widget.unit.name}.',
                          style: AppText.meta,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSection(
                    step: 1,
                    title: 'Detail keluhan',
                    helper: 'Jelaskan masalah dengan singkat dan jelas.',
                    children: [
                      TextFormField(
                        controller: _title,
                        maxLength: 120,
                        style: AppText.field,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: fieldStyle('Judul singkat'),
                        validator: _required,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _description,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: 500,
                        style: AppText.field,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: fieldStyle('Deskripsi'),
                        validator: _required,
                      ),
                      for (final field in widget.service.fields)
                        _extraField(field),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FormSection(
                    step: 2,
                    title: 'Lokasi',
                    helper: 'Tempat petugas perlu datang.',
                    children: [
                      AppDropdownField<String>(
                        label: 'Gedung',
                        initialValue: _building,
                        items: buildings,
                        itemLabel: (building) => building,
                        onChanged: (value) => _building = value ?? _building,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _room,
                        style: AppText.field,
                        decoration: fieldStyle('Lantai dan ruangan'),
                        validator: _required,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FormSection(
                    step: 3,
                    title: 'Urgensi',
                    helper: 'Pilih Mendesak bila mengganggu layanan pasien.',
                    children: [
                      SegmentedButton<Urgency>(
                        showSelectedIcon: false,
                        segments: [
                          for (final urgency in Urgency.values)
                            ButtonSegment(
                              value: urgency,
                              label: Text(urgency.label),
                            ),
                        ],
                        selected: {_urgency},
                        onSelectionChanged: (value) =>
                            setState(() => _urgency = value.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FormSection(
                    step: 4,
                    title: 'Foto (opsional)',
                    helper: 'Foto membantu petugas memahami masalah.',
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pick(camera: true),
                              style: secondaryButton(),
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: const Text('Kamera'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const ValueKey('pick-request-images'),
                              onPressed: () => _pick(camera: false),
                              style: secondaryButton(),
                              icon: const Icon(Icons.photo_library_outlined),
                              label: const Text('Galeri'),
                            ),
                          ),
                        ],
                      ),
                      for (final (index, image) in _images.indexed)
                        _photoRow(index, image),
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
              onPressed: _review,
              style: primaryButton(),
              child: const Text('Tinjau tiket'),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ReviewPage extends StatelessWidget {
  const _ReviewPage({required this.request});

  final TicketRequest request;

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Tinjau tiket',
    body: Column(
      children: [
        Expanded(
          child: ListView(
            padding: pagePadding,
            children: [
              Text(
                'Periksa kembali sebelum mengirim. Anda dapat kembali untuk '
                'mengubah isian.',
                style: AppText.meta,
              ),
              const SizedBox(height: 12),
              InfoCard(
                children: [
                  const Text('Tujuan', style: AppText.section),
                  const SizedBox(height: 6),
                  InfoRow('Unit tujuan', request.department),
                  InfoRow('Layanan', request.category),
                  cardDivider,
                  const Text('Keluhan', style: AppText.section),
                  const SizedBox(height: 6),
                  InfoRow('Judul', request.title),
                  InfoRow('Deskripsi', request.description),
                  for (final entry in request.details.entries)
                    InfoRow(entry.key, entry.value),
                  cardDivider,
                  const Text('Lokasi dan urgensi', style: AppText.section),
                  const SizedBox(height: 6),
                  InfoRow('Lokasi', request.location),
                  InfoRow('Urgensi', request.urgency.label),
                  InfoRow('Foto', '${request.attachments.length} gambar'),
                ],
              ),
              const SizedBox(height: 12),
              const InlineNotice(
                'Setelah dikirim, unit tujuan akan menunjuk petugas.',
                icon: Icons.info_outline_rounded,
              ),
            ],
          ),
        ),
        BottomBar(
          children: [
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: primaryButton(),
              child: const Text('Kirim tiket'),
            ),
          ],
        ),
      ],
    ),
  );
}

class _SuccessPage extends StatelessWidget {
  const _SuccessPage({required this.ticket});

  final HelpdeskTicket ticket;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: helpdeskBackground,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: pageMaxWidth),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(pageInset),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                        decoration: cardSurface,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const LeadingIcon(
                              Icons.check_rounded,
                              size: 64,
                              color: success,
                            ),
                            const SizedBox(height: 16),
                            Semantics(
                              header: true,
                              liveRegion: true,
                              child: const Text(
                                'Tiket terkirim',
                                style: AppText.intro,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Unit ${ticket.department} akan menunjuk petugas.',
                              textAlign: TextAlign.center,
                              style: AppText.meta,
                            ),
                            const SizedBox(height: 18),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: ShapeDecoration(
                                color: fieldFill,
                                shape: panelShape(
                                  cut: AppCorner.small,
                                  side: const BorderSide(color: ticketLine),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Text('Nomor tiket', style: AppText.caption),
                                  const SizedBox(height: 2),
                                  Text(
                                    ticket.number,
                                    // Nomor WO adalah fokus halaman sukses.
                                    style: AppText.code.copyWith(
                                      color: ink,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    ticket.title,
                                    textAlign: TextAlign.center,
                                    style: AppText.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                BottomBar(
                  children: [
                    FilledButton(
                      onPressed: () => Navigator.pop(context),
                      style: primaryButton(),
                      child: const Text('Lihat tiket saya'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

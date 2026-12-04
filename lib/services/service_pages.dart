import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../loan/loan_pages.dart';
import '../request/request_attachment_image.dart';
import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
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
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: fieldStyle('Cari layanan'),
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
                    title: service.name,
                    subtitle: service.description,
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
            decoration: fieldStyle(field.label),
            onSaved: (value) {
              final text = value?.trim() ?? '';
              if (text.isNotEmpty) _details[field.label] = text;
            },
          )
        : DropdownButtonFormField<String>(
            isExpanded: true,
            decoration: fieldStyle(field.label),
            items: [
              for (final option in field.options)
                DropdownMenuItem(value: option, child: Text(option)),
            ],
            onChanged: (_) {},
            onSaved: (value) {
              if (value != null) _details[field.label] = value;
            },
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
                  const SectionTitle('Detail keluhan'),
                  TextFormField(
                    controller: _title,
                    maxLength: 120,
                    decoration: fieldStyle('Judul singkat'),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 500,
                    decoration: fieldStyle('Deskripsi'),
                    validator: _required,
                  ),
                  for (final field in widget.service.fields) _extraField(field),
                  const SectionTitle('Lokasi'),
                  DropdownButtonFormField<String>(
                    initialValue: _building,
                    isExpanded: true,
                    decoration: fieldStyle('Gedung'),
                    items: [
                      for (final building in buildings)
                        DropdownMenuItem(
                          value: building,
                          child: Text(building),
                        ),
                    ],
                    onChanged: (value) => _building = value ?? _building,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _room,
                    decoration: fieldStyle('Lantai dan ruangan'),
                    validator: _required,
                  ),
                  const SectionTitle('Urgensi'),
                  SegmentedButton<Urgency>(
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
                  const SectionTitle('Foto (opsional)'),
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
                    Padding(
                      key: ObjectKey(image),
                      padding: const EdgeInsets.only(top: 10),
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
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: image.description,
                              decoration: fieldStyle('Keterangan foto'),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus gambar ${index + 1}',
                            onPressed: () =>
                                setState(() => _images.remove(image)),
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ],
                      ),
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
              Panel(
                children: [
                  PanelRow(title: 'Unit tujuan', subtitle: request.department),
                  PanelRow(title: 'Layanan', subtitle: request.category),
                  PanelRow(title: 'Judul', subtitle: request.title),
                  PanelRow(title: 'Deskripsi', subtitle: request.description),
                  for (final entry in request.details.entries)
                    PanelRow(title: entry.key, subtitle: entry.value),
                  PanelRow(title: 'Lokasi', subtitle: request.location),
                  PanelRow(title: 'Urgensi', subtitle: request.urgency.label),
                  PanelRow(
                    title: 'Foto',
                    subtitle: '${request.attachments.length} gambar',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Setelah dikirim, unit tujuan akan menunjuk petugas.',
                style: TextStyle(color: muted, fontSize: 12),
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
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: EmptyState(
                icon: Icons.check_circle_outline_rounded,
                title: 'Tiket terkirim',
                message:
                    'Nomor tiket WO-${ticket.id.toString().padLeft(4, '0')}. Unit ${ticket.department} akan menunjuk petugas.',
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
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../api/api_client.dart';
import '../loan/loan_pages.dart';
import '../request/attachment_viewer.dart';
import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../shared/branding.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'service_model.dart';

/// Batas jumlah foto menurut server: tiket hingga 20 berkas, laporan
/// Building & Facility 1–6 foto.
const _maxTicketPhotos = 20;
const _maxFacilityPhotos = 6;

/// Alur lengkap membuat tiket: katalog, form, tinjau dan kirim, lalu sukses.
Future<void> startNewTicket(
  BuildContext context,
  HelpdeskController controller, {
  required VoidCallback onCreated,
  ServiceUnit? unit,
}) async {
  final ticket = await Navigator.of(context).push<HelpdeskTicket>(
    MaterialPageRoute(
      builder: (_) => ServiceCatalogPage(controller: controller, unit: unit),
    ),
  );
  if (!context.mounted || ticket == null) return;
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
      // Inventaris pinjaman hanya milik unit IT, jadi tidak disaring per unit.
      pushPage(context, LoanCatalogPage(controller: widget.controller));
      return;
    }
    final ticket = await Navigator.of(context).push<HelpdeskTicket>(
      MaterialPageRoute(
        builder: (_) => ServiceFormPage(
          controller: widget.controller,
          unit: unit,
          service: service,
        ),
      ),
    );
    if (ticket != null && mounted) Navigator.pop(context, ticket);
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final units = widget.unit == null
        ? widget.controller.serviceUnits
        : [widget.unit!];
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
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) => setState(() => _query = value),
            style: AppText.field,
            textInputAction: TextInputAction.search,
            decoration: searchFieldStyle('Cari layanan'),
          ),
          if (sections.isEmpty)
            EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Layanan tidak ditemukan',
              message: query.isEmpty
                  ? 'Unit ini belum punya layanan.'
                  : 'Coba kata lain.',
            ),
          for (final (unit, services) in sections) ...[
            const SizedBox(height: 14),
            Panel(
              children: [
                // Kepala berwarna unit agar tujuan tiket terbaca sekilas.
                Container(
                  color: deepFill(unitColor(unit)),
                  padding: const EdgeInsets.all(16),
                  child: Semantics(
                    header: true,
                    child: Text(
                      unit.name,
                      style: AppText.section.copyWith(color: Colors.white),
                    ),
                  ),
                ),
                for (final service in services)
                  PanelRow(
                    icon: service.icon,
                    iconColor: unitColor(unit),
                    title: service.name,
                    subtitle: switch ((service.isLoan, service.description)) {
                      (true, '') => 'Peminjaman',
                      (true, final text) => '$text (peminjaman)',
                      (false, '') => null,
                      (false, final text) => text,
                    },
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

class ServiceFormPage extends StatefulWidget {
  const ServiceFormPage({
    super.key,
    required this.controller,
    required this.unit,
    required this.service,
  });

  final HelpdeskController controller;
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
  final _location = TextEditingController();
  final _floor = TextEditingController();
  final _images = <TicketAttachment>[];
  final _fields = <String, String>{};
  final _details = <String, String>{};
  String? _photoError;

  bool get _isFacility => widget.service.isFacility;
  int get _maxPhotos => _isFacility ? _maxFacilityPhotos : _maxTicketPhotos;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _floor.dispose();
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
      if (!mounted) return;
      final room = _maxPhotos - _images.length;
      setState(() {
        _images.addAll(files.take(room).map(TicketAttachment.file));
        _photoError = files.length > room
            ? 'Maksimal $_maxPhotos foto; sebagian tidak ditambahkan.'
            : null;
      });
    } on PlatformException {
      if (mounted) showMessage(context, 'Gambar tidak dapat dipilih.');
    }
  }

  Future<void> _review() async {
    final valid = _form.currentState!.validate();
    final missingPhoto = _isFacility && _images.isEmpty;
    setState(
      () => _photoError = missingPhoto ? 'Tambahkan minimal satu foto.' : null,
    );
    if (!valid || missingPhoto) return;
    _fields.clear();
    _details.clear();
    _form.currentState!.save();
    final request = (
      title: _title.text.trim(),
      description: _description.text.trim(),
      location: _location.text.trim(),
      floor: _floor.text.trim(),
      fields: {..._fields},
      details: {..._details},
      attachments: [..._images],
    );
    final ticket = await Navigator.of(context).push<HelpdeskTicket>(
      MaterialPageRoute(
        builder: (_) => _ReviewPage(
          controller: widget.controller,
          unit: widget.unit,
          service: widget.service,
          request: request,
        ),
      ),
    );
    if (ticket != null && mounted) Navigator.pop(context, ticket);
  }

  String? _required(String? value) =>
      (value?.trim().isEmpty ?? true) ? 'Bagian ini wajib diisi.' : null;

  Widget _extraField(ServiceField field) {
    void save(String? value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return;
      _fields[field.id] = text;
      _details[field.label] = text;
    }

    final label = field.required ? field.label : '${field.label} (opsional)';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: field.options.isEmpty
          ? TextFormField(
              style: AppText.field,
              decoration: fieldStyle(label),
              validator: field.required ? _required : null,
              onSaved: save,
            )
          : AppDropdownField<String>(
              label: label,
              items: field.options,
              itemLabel: (option) => option,
              validator: field.required
                  ? (value) => value == null ? 'Pilih salah satu.' : null
                  : null,
              onSaved: save,
            ),
    );
  }

  Widget _photoRow(int index, TicketAttachment image) => Container(
    key: ObjectKey(image),
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.all(8),
    decoration: ShapeDecoration(
      color: fieldFill,
      shape: panelShape(
        cut: AppCorner.small,
        side: BorderSide(color: ticketLine),
      ),
    ),
    child: Row(
      children: [
        SizedBox.square(
          dimension: 56,
          child: PhotoTile(attachments: _images, index: index),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            image.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodySmall,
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
  Widget build(BuildContext context) {
    var step = 0;
    return RequestPageShell(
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
                    // Tujuan tiket berwarna unit, agar salah unit terlihat.
                    Material(
                      color: deepFill(unitColor(widget.unit)),
                      elevation: cardElevation,
                      shadowColor: cardShadow,
                      shape: raisedShape(AppRadius.overview),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: pageSurface,
                              child: Icon(
                                widget.service.icon,
                                color: unitColor(widget.unit),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _isFacility
                                    ? 'Laporan akan dikirim ke '
                                          '${widget.unit.name}.'
                                    : 'Tiket akan dikirim ke unit '
                                          '${widget.unit.name}.',
                                style: AppText.bodySmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FormSection(
                      step: ++step,
                      title: _isFacility
                          ? 'Detail kerusakan'
                          : 'Detail keluhan',
                      helper: 'Jelaskan masalah dengan singkat dan jelas.',
                      children: [
                        if (!_isFacility) ...[
                          TextFormField(
                            controller: _title,
                            maxLength: 120,
                            style: AppText.field,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: fieldStyle('Judul singkat'),
                            validator: _required,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _description,
                          minLines: 3,
                          maxLines: 5,
                          maxLength: 2000,
                          style: AppText.field,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: fieldStyle('Deskripsi'),
                          validator: _required,
                        ),
                        for (final field in widget.service.fields)
                          _extraField(field),
                      ],
                    ),
                    if (_isFacility) ...[
                      const SizedBox(height: 12),
                      FormSection(
                        step: ++step,
                        title: 'Lokasi',
                        helper: 'Tempat petugas perlu datang.',
                        children: [
                          TextFormField(
                            controller: _location,
                            style: AppText.field,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: fieldStyle('Ruangan'),
                            // Opsional di server, tetapi petugas perlu tahu
                            // harus datang ke mana.
                            validator: _required,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _floor,
                            style: AppText.field,
                            decoration: fieldStyle('Lantai'),
                            validator: _required,
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    FormSection(
                      step: ++step,
                      title: _isFacility ? 'Foto' : 'Foto (opsional)',
                      helper: _isFacility
                          ? 'Wajib 1–$_maxFacilityPhotos foto kerusakan.'
                          : 'Foto membantu petugas memahami masalah.',
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _pick(camera: true),
                                style: photoButton,
                                icon: const Icon(Icons.photo_camera_outlined),
                                label: const Text('Kamera'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                key: const ValueKey('pick-request-images'),
                                onPressed: () => _pick(camera: false),
                                style: photoButton,
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Galeri'),
                              ),
                            ),
                          ],
                        ),
                        if (_photoError case final error?)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              error,
                              style: AppText.meta.copyWith(color: danger),
                            ),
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
                child: Text(_isFacility ? 'Tinjau laporan' : 'Tinjau tiket'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewPage extends StatelessWidget {
  const _ReviewPage({
    required this.controller,
    required this.unit,
    required this.service,
    required this.request,
  });

  final HelpdeskController controller;
  final ServiceUnit unit;
  final HelpService service;
  final TicketRequest request;

  /// Pengiriman terjadi di sini agar isian tidak hilang bila gagal.
  Future<void> _submit(BuildContext context) async {
    HelpdeskTicket? ticket;
    String? error;
    await ProcessingActions.run(context, () async {
      try {
        ticket = await controller.createRequest(unit, service, request);
      } on ApiException catch (e) {
        error = e.message;
      }
    });
    if (!context.mounted) return;
    if (error != null) {
      showMessage(context, error!);
      return;
    }
    Navigator.pop(context, ticket);
  }

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: service.isFacility ? 'Tinjau laporan' : 'Tinjau tiket',
    body: Column(
      children: [
        Expanded(
          child: ListView(
            padding: pagePadding,
            children: [
              InfoCard(
                children: [
                  Text('Tujuan', style: AppText.section),
                  const SizedBox(height: 6),
                  InfoRow('Unit tujuan', unit.name),
                  InfoRow('Layanan', service.name),
                  cardDivider,
                  Text('Keluhan', style: AppText.section),
                  const SizedBox(height: 6),
                  if (!service.isFacility) InfoRow('Judul', request.title),
                  InfoRow('Deskripsi', request.description),
                  for (final entry in request.details.entries)
                    InfoRow(entry.key, entry.value),
                  if (service.isFacility) ...[
                    InfoRow('Ruangan', request.location),
                    InfoRow('Lantai', request.floor),
                  ],
                  if (request.attachments.isEmpty)
                    const InfoRow('Foto', 'Tidak ada'),
                ],
              ),
              if (request.attachments.isNotEmpty) ...[
                const SizedBox(height: 12),
                InfoCard(
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('Foto', style: AppText.section)),
                        CountBadge(request.attachments.length, label: 'gambar'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pastikan fotonya benar. Tekan foto untuk memperbesar.',
                      style: AppText.meta,
                    ),
                    const SizedBox(height: 12),
                    GridView.extent(
                      maxCrossAxisExtent: 130,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (var i = 0; i < request.attachments.length; i++)
                          PhotoTile(attachments: request.attachments, index: i),
                      ],
                    ),
                  ],
                ),
              ],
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
              onPressed: () => _submit(context),
              style: primaryButton(),
              child: Text(service.isFacility ? 'Kirim laporan' : 'Kirim tiket'),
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
                        decoration: ShapeDecoration(
                          color: successTint,
                          shape: cardShape,
                          shadows: cardSurface.shadows,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            LeadingIcon(
                              Icons.check_rounded,
                              size: 64,
                              color: success,
                            ),
                            const SizedBox(height: 16),
                            Semantics(
                              header: true,
                              liveRegion: true,
                              child: Text(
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
                                  side: BorderSide(color: ticketLine),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text('Nomor tiket', style: AppText.caption),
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

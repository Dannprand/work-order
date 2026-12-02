import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../shared/helpdesk_page_frame.dart';
import 'request_attachment_image.dart';
import 'request_model.dart';
import 'request_page_shell.dart';
import 'request_widgets.dart';

class RequestCreatePage extends StatefulWidget {
  const RequestCreatePage({super.key});

  @override
  State<RequestCreatePage> createState() => _RequestCreatePageState();
}

class _RequestCreatePageState extends State<RequestCreatePage> {
  static const _departments = [
    'Teknologi Informasi',
    'Teknik & Fasilitas',
    'Administrasi',
    'Keuangan',
  ];

  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  final List<_PendingRequestImage> _images = [];
  var _department = _departments.first;
  var _title = '';
  var _description = '';
  var _assignee = '';

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    Navigator.of(context).pop<TicketRequest>((
      title: _title,
      description: _description,
      department: _department,
      assignee: _assignee,
      attachments: [
        for (final image in _images)
          TicketAttachment.file(
            file: image.file,
            description: image.descriptionController.text.trim(),
          ),
      ],
    ));
  }

  Future<void> _pickImages() async {
    try {
      final pickedImages = await _imagePicker.pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (!mounted || pickedImages.isEmpty) return;
      setState(() {
        _images.addAll(pickedImages.map(_PendingRequestImage.new));
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      final message = error.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message == null || message.isEmpty
                ? 'Gambar tidak dapat dipilih.'
                : 'Gambar tidak dapat dipilih: $message',
          ),
        ),
      );
    }
  }

  void _removeImage(_PendingRequestImage image) {
    setState(() => _images.remove(image));
    WidgetsBinding.instance.addPostFrameCallback((_) => image.dispose());
  }

  @override
  void dispose() {
    for (final image in _images) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Buat tiket',
    body: Column(
      children: [
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 12),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(2, 4, 2, 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tulis Keluhan Anda',
                        style: TextStyle(
                          color: ink,
                          fontSize: 18,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Isi detail keluhan dan tentukan petugas yang dituju.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _RequestFormSection(
                  step: '01',
                  title: 'Detail keluhan',
                  description: 'Jelaskan hal yang perlu dibantu.',
                  children: [
                    TextFormField(
                      autofocus: true,
                      maxLength: 120,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(fontSize: 14, color: ink),
                      decoration: _requestInputDecoration(
                        'Tugas yang diminta *',
                        hintText: 'Contoh: Komputer tidak bisa terhubung',
                      ),
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Isi tugas yang diminta.'
                          : null,
                      onSaved: (value) => _title = value?.trim() ?? '',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      minLines: 3,
                      maxLines: 5,
                      maxLength: 500,
                      textInputAction: TextInputAction.newline,
                      style: const TextStyle(fontSize: 14, color: ink),
                      decoration: _requestInputDecoration(
                        'Deskripsi keluhan *',
                        hintText:
                            'Ceritakan kendala atau bantuan yang diperlukan',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Jelaskan keluhan atau kebutuhan tiket.'
                          : null,
                      onSaved: (value) => _description = value?.trim() ?? '',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _RequestFormSection(
                  step: '02',
                  title: 'Tujuan penanganan',
                  description: 'Pilih departemen dan petugas tujuan.',
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _department,
                      isExpanded: true,
                      style: const TextStyle(
                        fontFamily: 'Kumbh Sans',
                        fontSize: 14,
                        color: ink,
                      ),
                      dropdownColor: const Color(0xfffbfdff),
                      borderRadius: BorderRadius.circular(14),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      iconEnabledColor: muted,
                      elevation: 2,
                      decoration: _requestInputDecoration(
                        'Departemen tujuan *',
                      ),
                      items: [
                        for (final department in _departments)
                          DropdownMenuItem(
                            value: department,
                            child: Text(department),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _department = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      maxLength: 80,
                      textInputAction: TextInputAction.done,
                      style: const TextStyle(fontSize: 14, color: ink),
                      decoration: _requestInputDecoration(
                        'Petugas yang dituju *',
                        hintText: 'Masukkan nama petugas',
                      ),
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Isi nama petugas.'
                          : null,
                      onSaved: (value) => _assignee = value?.trim() ?? '',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _RequestFormSection(
                  step: '03',
                  title: 'Lampiran gambar',
                  description:
                      'Pilih beberapa gambar dan jelaskan isi tiap gambar.',
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const ValueKey('pick-request-images'),
                        onPressed: _pickImages,
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 19,
                        ),
                        label: Text(
                          _images.isEmpty ? 'Pilih gambar' : 'Tambah gambar',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xff2f70b6),
                          side: const BorderSide(color: Color(0xff9bc5e8)),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    if (_images.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${_images.length} gambar dipilih',
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final (index, image) in _images.indexed) ...[
                        if (index > 0) const SizedBox(height: 8),
                        _PendingImageField(
                          image: image,
                          index: index,
                          onRemove: () => _removeImage(image),
                        ),
                      ],
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xff2f70b6),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: const Text('Kirim tiket'),
            ),
          ),
        ),
      ],
    ),
  );
}

class _PendingRequestImage {
  _PendingRequestImage(this.file)
    : descriptionController = TextEditingController();

  final XFile file;
  final TextEditingController descriptionController;

  void dispose() => descriptionController.dispose();
}

class _PendingImageField extends StatelessWidget {
  const _PendingImageField({
    required this.image,
    required this.index,
    required this.onRemove,
  });

  final _PendingRequestImage image;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xfffbfdff),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: ticketLine),
    ),
    child: Column(
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 82,
                height: 72,
                child: RequestAttachmentImage(
                  attachment: TicketAttachment.file(
                    file: image.file,
                    description: '',
                  ),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Hapus gambar ${index + 1}',
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline_rounded),
              color: const Color(0xffb33e3e),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextFormField(
          key: ValueKey('request-image-description-$index'),
          controller: image.descriptionController,
          minLines: 1,
          maxLines: 3,
          textInputAction: TextInputAction.newline,
          style: const TextStyle(fontSize: 14, color: ink),
          decoration: _requestInputDecoration(
            'Deskripsi gambar ${index + 1} *',
            hintText: 'Jelaskan informasi yang terlihat pada gambar',
            alignLabelWithHint: true,
          ),
          validator: (value) => (value?.trim().isEmpty ?? true)
              ? 'Isi deskripsi gambar ini.'
              : null,
        ),
      ],
    ),
  );
}

class _RequestFormSection extends StatelessWidget {
  const _RequestFormSection({
    required this.step,
    required this.title,
    required this.description,
    required this.children,
  });

  final String step;
  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: requestDetailSurface,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xffeaf3fc),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                step,
                style: const TextStyle(
                  color: Color(0xff2f70b6),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 11,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    ),
  );
}

InputDecoration _requestInputDecoration(
  String label, {
  String? hintText,
  bool alignLabelWithHint = false,
}) => InputDecoration(
  labelText: label,
  hintText: hintText,
  alignLabelWithHint: alignLabelWithHint,
  counterText: '',
  errorMaxLines: 2,
  labelStyle: const TextStyle(fontSize: 12, color: muted),
  hintStyle: const TextStyle(fontSize: 12, color: muted),
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
  filled: true,
  fillColor: const Color(0xfffbfdff),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: ticketLine),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: Color(0xff2f70b6), width: 1.5),
  ),
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: Color(0xffc2413b)),
  ),
  focusedErrorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: Color(0xffc2413b)),
  ),
);

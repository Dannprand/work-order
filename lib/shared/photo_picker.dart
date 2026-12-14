import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../request/request_attachment_image.dart';
import '../request/request_model.dart';
import 'ui.dart';

/// Pilih foto dari kamera atau galeri, tampil sebagai deretan pratinjau
/// yang bisa dihapus. Daftar [photos] milik pemanggil dan diubah di tempat.
class PhotoPickerField extends StatefulWidget {
  const PhotoPickerField({
    super.key,
    required this.photos,
    required this.max,
    this.error,
  });

  final List<XFile> photos;
  final int max;
  final String? error;

  @override
  State<PhotoPickerField> createState() => _PhotoPickerFieldState();
}

class _PhotoPickerFieldState extends State<PhotoPickerField> {
  final _picker = ImagePicker();
  String? _notice;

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
      final room = widget.max - widget.photos.length;
      setState(() {
        widget.photos.addAll(files.take(room));
        _notice = files.length > room
            ? 'Maksimal ${widget.max} foto; sebagian tidak ditambahkan.'
            : null;
      });
    } on PlatformException {
      if (mounted) showMessage(context, 'Gambar tidak dapat dipilih.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final full = widget.photos.length >= widget.max;
    final message = widget.error ?? _notice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: full ? null : () => _pick(camera: true),
                style: compactOutlinedButton(),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Kamera'),
              ),
            ),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: full ? null : () => _pick(camera: false),
                style: compactOutlinedButton(),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Galeri'),
              ),
            ),
          ],
        ),
        if (widget.photos.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (index, photo) in widget.photos.indexed)
                Stack(
                  key: ObjectKey(photo),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox.square(
                        dimension: 64,
                        child: RequestAttachmentImage(
                          attachment: TicketAttachment.file(photo),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton(
                        tooltip: 'Hapus foto ${index + 1}',
                        onPressed: () =>
                            setState(() => widget.photos.remove(photo)),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          minimumSize: const Size(28, 28),
                          padding: EdgeInsets.zero,
                        ),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: danger,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        Text(
          message ?? '${widget.photos.length}/${widget.max} foto',
          style: AppText.meta.copyWith(
            color: widget.error != null ? danger : null,
          ),
        ),
      ],
    );
  }
}

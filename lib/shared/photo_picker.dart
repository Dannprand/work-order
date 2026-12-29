import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../request/attachment_viewer.dart';
import '../request/request_model.dart';
import 'ui.dart';

/// Pilih foto dari kamera atau galeri, tampil sebagai deretan pratinjau
/// yang bisa diperbesar dan dihapus. Daftar [photos] milik pemanggil dan diubah di tempat.
class PhotoPickerField extends StatefulWidget {
  const PhotoPickerField({
    super.key,
    required this.photos,
    required this.max,
    this.error,
  });

  final List<TicketAttachment> photos;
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
        widget.photos.addAll(files.take(room).map(TicketAttachment.file));
        _notice = files.length > room
            ? 'Maksimal ${widget.max} foto; sebagian tidak ditambahkan.'
            : null;
      });
    } on PlatformException {
      if (mounted) showError(context, 'Gambar tidak dapat dipilih.');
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
                    SizedBox.square(
                      dimension: 84,
                      child: PhotoTile(
                        attachments: widget.photos,
                        index: index,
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
                          backgroundColor: pageSurface,
                          side: keyEdge,
                          elevation: 2,
                          minimumSize: const Size(32, 32),
                          // Area tekan bawaan (48) menutupi tengah foto,
                          // sehingga niat memperbesar malah menghapus.
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: EdgeInsets.zero,
                        ),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: vivid(danger),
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

import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'request_model.dart';

class RequestAttachmentImage extends StatefulWidget {
  const RequestAttachmentImage({
    super.key,
    required this.attachment,
    this.fit = BoxFit.contain,
    this.width,
    this.height,
  });

  final TicketAttachment attachment;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  State<RequestAttachmentImage> createState() => _RequestAttachmentImageState();
}

class _RequestAttachmentImageState extends State<RequestAttachmentImage> {
  Future<Uint8List>? _fileBytes;

  @override
  void initState() {
    super.initState();
    _loadFile();
  }

  @override
  void didUpdateWidget(RequestAttachmentImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attachment.file != widget.attachment.file) {
      _loadFile();
    }
  }

  void _loadFile() {
    _fileBytes = widget.attachment.file?.readAsBytes();
  }

  @override
  Widget build(BuildContext context) {
    final assetPath = widget.attachment.assetPath;
    if (assetPath != null) {
      return Image.asset(
        assetPath,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        errorBuilder: (context, error, stackTrace) => _placeholder(
          const Icon(Icons.broken_image_outlined, color: Color(0xff718096)),
        ),
      );
    }

    final bytes = _fileBytes;
    if (bytes == null) {
      return _placeholder(
        const Icon(Icons.broken_image_outlined, color: Color(0xff718096)),
      );
    }

    return FutureBuilder<Uint8List>(
      future: bytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _placeholder(
            const Icon(Icons.broken_image_outlined, color: Color(0xff718096)),
          );
        }
        if (!snapshot.hasData) {
          return _placeholder(
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        return Image.memory(
          snapshot.data!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
        );
      },
    );
  }

  Widget _placeholder(Widget child) => Container(
    width: widget.width,
    height: widget.height,
    color: const Color(0xfff3f7fb),
    alignment: Alignment.center,
    child: child,
  );
}

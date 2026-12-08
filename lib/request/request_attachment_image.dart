import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../shared/design_system.dart';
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
        gaplessPlayback: true,
        // Fade saat decode selesai supaya gambar tidak muncul mendadak.
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
            wasSynchronouslyLoaded
            ? child
            : AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: child,
              ),
        errorBuilder: (context, error, stackTrace) => _placeholder(
          const Icon(Icons.broken_image_outlined, color: muted),
        ),
      );
    }

    final bytes = _fileBytes;
    if (bytes == null) {
      return _placeholder(
        const Icon(Icons.broken_image_outlined, color: muted),
      );
    }

    return FutureBuilder<Uint8List>(
      future: bytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _transition(
            _placeholder(
              const Icon(Icons.broken_image_outlined, color: muted),
            ),
          );
        }
        if (!snapshot.hasData) {
          return _transition(
            _AttachmentImageSkeleton(
              key: const ValueKey('attachment-image-skeleton'),
              width: widget.width,
              height: widget.height,
            ),
          );
        }
        return _transition(
          Image.memory(
            snapshot.data!,
            key: const ValueKey('attachment-image-content'),
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
          ),
        );
      },
    );
  }

  Widget _transition(Widget child) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 180),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.center,
      fit: StackFit.passthrough,
      children: [...previous, ?current],
    ),
    child: child,
  );

  Widget _placeholder(Widget child) => Container(
    width: widget.width,
    height: widget.height,
    color: paperRaised,
    alignment: Alignment.center,
    child: child,
  );
}

class _AttachmentImageSkeleton extends StatefulWidget {
  const _AttachmentImageSkeleton({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<_AttachmentImageSkeleton> createState() =>
      _AttachmentImageSkeletonState();
}

class _AttachmentImageSkeletonState extends State<_AttachmentImageSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      // Denyut warna padat antara dua tingkat kertas: menandakan sedang
      // memuat tanpa gradien (gradien hanya untuk latar halaman).
      final pulse = 1 - (_controller.value * 2 - 1).abs();
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.field),
          color: Color.lerp(paperRaised, paperSunken, pulse),
        ),
      );
    },
  );
}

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
          return _transition(
            _placeholder(
              const Icon(Icons.broken_image_outlined, color: Color(0xff718096)),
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
    color: const Color(0xfff3f7fb),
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
      // Sorotan masuk dari kiri dan keluar di kanan: loop tanpa lompatan.
      final offset = _controller.value * 4 - 2;
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            begin: Alignment(-1 + offset, 0),
            end: Alignment(1 + offset, 0),
            colors: const [
              Color(0xffedf2f7),
              Color(0xfff8fbff),
              Color(0xffedf2f7),
            ],
            stops: const [0.1, 0.5, 0.9],
          ),
        ),
      );
    },
  );
}

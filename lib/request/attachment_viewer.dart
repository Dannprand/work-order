import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_attachment_image.dart';
import 'request_model.dart';

/// Penampil foto layar penuh: geser untuk berpindah, cubit untuk memperbesar.
/// Tombol tutup mengembalikan indeks foto terakhir yang dilihat.
class AttachmentViewer extends StatefulWidget {
  const AttachmentViewer({
    super.key,
    required this.attachments,
    required this.initialIndex,
  });

  final List<TicketAttachment> attachments;
  final int initialIndex;

  @override
  State<AttachmentViewer> createState() => _AttachmentViewerState();
}

class _AttachmentViewerState extends State<AttachmentViewer> {
  late int _selectedIndex = widget.initialIndex;
  late final PageController _pageController = PageController(
    initialPage: widget.initialIndex,
  );
  final _zoom = TransformationController();
  int? _activePointer;
  Offset? _pointerStart;
  Offset? _pointerEnd;
  bool _multiplePointers = false;

  void _handlePointerDown(PointerDownEvent event) {
    if (_activePointer != null) {
      _multiplePointers = true;
      return;
    }

    _activePointer = event.pointer;
    _pointerStart = event.position;
    _pointerEnd = event.position;
    _multiplePointers = false;
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer == _activePointer) {
      _pointerEnd = event.position;
    }
  }

  void _handlePointerUp(PointerEvent event) {
    if (event.pointer != _activePointer) return;

    final delta = (_pointerEnd ?? event.position) - _pointerStart!;
    // Saat diperbesar, geseran dipakai untuk menggeser foto, bukan berpindah.
    final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
    if (!_multiplePointers &&
        !zoomed &&
        delta.dx.abs() >= 60 &&
        delta.dx.abs() > delta.dy.abs()) {
      final offset = delta.dx < 0 ? 1 : -1;
      final nextIndex =
          (_selectedIndex + offset + widget.attachments.length) %
          widget.attachments.length;
      _pageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }

    _resetPointer();
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (event.pointer == _activePointer) {
      _resetPointer();
    }
  }

  void _resetPointer() {
    _activePointer = null;
    _pointerStart = null;
    _pointerEnd = null;
    _multiplePointers = false;
  }

  @override
  void dispose() {
    _zoom.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final attachment = widget.attachments[_selectedIndex];
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      // Penampil foto memakai slate agar gambar menjadi satu-satunya fokus.
      backgroundColor: slate,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Tutup lampiran',
                    onPressed: () => Navigator.pop(context, _selectedIndex),
                    icon: const Icon(Icons.close_rounded, color: slateInk),
                  ),
                  Expanded(
                    child: Text(
                      '${_selectedIndex + 1} / ${widget.attachments.length} gambar',
                      textAlign: TextAlign.center,
                      style: AppText.bodySmall.copyWith(
                        color: slateInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: Listener(
                onPointerDown: _handlePointerDown,
                onPointerMove: _handlePointerMove,
                onPointerUp: _handlePointerUp,
                onPointerCancel: _handlePointerCancel,
                child: PageView.builder(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: widget.attachments.length,
                  onPageChanged: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  itemBuilder: (context, index) {
                    final image = widget.attachments[index];
                    return Center(
                      child: InteractiveViewer(
                        key: ValueKey(index),
                        transformationController: _zoom,
                        minScale: 1,
                        maxScale: 4,
                        child: RequestAttachmentImage(
                          attachment: image,
                          width: size.width,
                          height: size.height * 0.65,
                          fit: BoxFit.contain,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
              child: Column(
                children: [
                  Text(
                    attachment.name,
                    textAlign: TextAlign.center,
                    style: AppText.bodySmall.copyWith(color: slateInk),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Foto kecil yang membuka penampil layar penuh saat ditekan.
class PhotoTile extends StatelessWidget {
  const PhotoTile({super.key, required this.attachments, required this.index});

  final List<TicketAttachment> attachments;
  final int index;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Perbesar gambar ${index + 1}',
    child: Material(
      color: fieldFill,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RequestAttachmentImage(
            attachment: attachments[index],
            fit: BoxFit.cover,
          ),
          // Di atas foto agar efek tekannya terlihat.
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => Navigator.of(context).push<int>(
                MaterialPageRoute(
                  builder: (_) => AttachmentViewer(
                    attachments: attachments,
                    initialIndex: index,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

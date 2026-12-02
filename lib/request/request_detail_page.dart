import 'package:flutter/material.dart';

import '../shared/helpdesk_page_frame.dart';
import 'request_attachment_image.dart';
import 'request_chat_page.dart';
import 'request_model.dart';
import 'request_page_shell.dart';

class RequestDetailPage extends StatefulWidget {
  const RequestDetailPage({
    super.key,
    required this.ticket,
    required this.isAssignedTask,
  });

  final HelpdeskTicket ticket;
  final bool isAssignedTask;

  @override
  State<RequestDetailPage> createState() => _RequestDetailPageState();
}

class _RequestDetailPageState extends State<RequestDetailPage> {
  int _selectedAttachmentIndex = 0;

  Future<void> _openAttachmentViewer() async {
    final attachments = widget.ticket.attachments;
    if (attachments.isEmpty) return;
    final selectedIndex = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => _AttachmentViewer(
          attachments: attachments,
          initialIndex: _selectedAttachmentIndex,
        ),
      ),
    );
    if (selectedIndex != null && mounted) {
      setState(() => _selectedAttachmentIndex = selectedIndex);
    }
  }

  void _changeAttachment(int offset) {
    final attachmentCount = widget.ticket.attachments.length;
    if (attachmentCount == 0) return;
    setState(() {
      _selectedAttachmentIndex =
          (_selectedAttachmentIndex + offset + attachmentCount) %
          attachmentCount;
    });
  }

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Detail',
    body: ListView(
      padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 20),
      children: [
        _PerspectiveLabel(isAssignedTask: widget.isAssignedTask),
        const SizedBox(height: 12),
        Container(
          decoration: requestDetailSurface,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'WO-${widget.ticket.id.toString().padLeft(4, '0')}',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _StatusChip(status: widget.ticket.status),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                widget.ticket.title,
                style: const TextStyle(
                  color: ink,
                  fontSize: 20,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _DescriptionCard(description: widget.ticket.description),
        const SizedBox(height: 12),
        Container(
          decoration: requestDetailSurface,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Informasi tiket',
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              if (widget.isAssignedTask) ...[
                _DetailItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Pengirim',
                  value: widget.ticket.requestedBy,
                ),
                _DetailItem(
                  icon: Icons.apartment_rounded,
                  label: 'Departemen asal',
                  value: widget.ticket.department,
                ),
                _DetailItem(
                  icon: Icons.badge_outlined,
                  label: 'Petugas',
                  value: widget.ticket.assignee,
                ),
              ] else ...[
                _DetailItem(
                  icon: Icons.apartment_rounded,
                  label: 'Departemen tujuan',
                  value: widget.ticket.department,
                ),
                _DetailItem(
                  icon: Icons.badge_outlined,
                  label: 'Petugas tujuan',
                  value: widget.ticket.assignee,
                ),
                _DetailItem(
                  icon: Icons.person_outline_rounded,
                  label: 'Diajukan oleh',
                  value: widget.ticket.requestedBy,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Lampiran dari pengirim',
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '${widget.ticket.attachments.length} gambar',
              style: const TextStyle(
                color: muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (widget.ticket.attachments.isEmpty)
          Container(
            decoration: requestDetailSurface,
            padding: const EdgeInsets.all(16),
            child: const Text(
              'Belum ada gambar terlampir.',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          )
        else
          _SenderImage(
            attachments: widget.ticket.attachments,
            selectedIndex: _selectedAttachmentIndex,
            onSwipe: _changeAttachment,
            onTap: _openAttachmentViewer,
          ),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton.filled(
            tooltip: 'Buka chat tiket',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => RequestChatPage(
                  ticket: widget.ticket,
                  isAssignedTask: widget.isAssignedTask,
                ),
              ),
            ),
            style: IconButton.styleFrom(
              backgroundColor: widget.isAssignedTask
                  ? const Color(0xff103469)
                  : const Color(0xff2f70b6),
              foregroundColor: Colors.white,
              minimumSize: const Size(54, 54),
              fixedSize: const Size(54, 54),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 23),
          ),
        ),
      ],
    ),
  );
}

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({required this.description});

  final String description;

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
              decoration: BoxDecoration(
                color: const Color(0xffeaf3ff),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.description_outlined,
                size: 18,
                color: Color(0xff2f70b6),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Deskripsi keluhan',
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          description,
          style: const TextStyle(
            color: Color(0xff42536a),
            fontSize: 13,
            height: 1.55,
          ),
        ),
      ],
    ),
  );
}

class _PerspectiveLabel extends StatelessWidget {
  const _PerspectiveLabel({required this.isAssignedTask});

  final bool isAssignedTask;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: isAssignedTask
            ? const Color(0xff103469)
            : const Color(0xff2f70b6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        child: Text(
          isAssignedTask ? 'TUGAS UNTUK SAYA' : 'TIKET SAYA',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
      ),
    ),
  );
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: const Color(0xff2f70b6)),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: muted, fontSize: 10)),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final TicketStatus status;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: status.tint,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Text(
        status.label,
        style: TextStyle(
          color: status.color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _SenderImage extends StatelessWidget {
  const _SenderImage({
    required this.attachments,
    required this.selectedIndex,
    required this.onSwipe,
    required this.onTap,
  });

  final List<TicketAttachment> attachments;
  final int selectedIndex;
  final ValueChanged<int> onSwipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final attachment = attachments[selectedIndex];
    var horizontalDragDistance = 0.0;
    return Container(
      decoration: requestDetailSurface,
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: GestureDetector(
                onHorizontalDragStart: (_) => horizontalDragDistance = 0,
                onHorizontalDragUpdate: (details) {
                  horizontalDragDistance += details.delta.dx;
                },
                onHorizontalDragEnd: (_) {
                  if (horizontalDragDistance.abs() < 40) return;
                  onSwipe(horizontalDragDistance < 0 ? 1 : -1);
                },
                child: Material(
                  color: const Color(0xfff3f7fb),
                  child: InkWell(
                    key: const ValueKey('attachment-image'),
                    onTap: onTap,
                    child: Semantics(
                      button: true,
                      label: 'Perbesar lampiran ${selectedIndex + 1}',
                      child: RequestAttachmentImage(
                        attachment: attachment,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 11, 8, 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        attachment.description,
                        style: const TextStyle(
                          color: Color(0xff42536a),
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${selectedIndex + 1}/${attachments.length}',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentViewer extends StatefulWidget {
  const _AttachmentViewer({
    required this.attachments,
    required this.initialIndex,
  });

  final List<TicketAttachment> attachments;
  final int initialIndex;

  @override
  State<_AttachmentViewer> createState() => _AttachmentViewerState();
}

class _AttachmentViewerState extends State<_AttachmentViewer> {
  late int _selectedIndex = widget.initialIndex;
  late final PageController _pageController = PageController(
    initialPage: widget.initialIndex,
  );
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
    if (!_multiplePointers &&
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
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final attachment = widget.attachments[_selectedIndex];
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: const Color(0xff101a28),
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
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      '${_selectedIndex + 1} / ${widget.attachments.length} gambar',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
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
                    attachment.description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xffd0d9e5),
                      fontSize: 13,
                      height: 1.45,
                    ),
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

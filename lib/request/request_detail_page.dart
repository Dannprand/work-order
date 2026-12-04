import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart' show compactButton, askText;
import 'request_attachment_image.dart';
import 'request_chat_page.dart';
import 'request_model.dart';
import 'request_page_shell.dart';
import 'request_widgets.dart';
import 'ticket_actions.dart';

class RequestDetailPage extends StatefulWidget {
  const RequestDetailPage({
    super.key,
    required this.controller,
    required this.ticket,
    required this.isAssignedTask,
    this.asSupervisor = false,
  });

  final HelpdeskController controller;
  final bool asSupervisor;

  final HelpdeskTicket ticket;
  final bool isAssignedTask;

  @override
  State<RequestDetailPage> createState() => _RequestDetailPageState();
}

class _RequestDetailPageState extends State<RequestDetailPage> {
  int _selectedAttachmentIndex = 0;

  // Selalu baca versi terbaru agar status dan riwayat ikut berubah.
  HelpdeskTicket get _ticket =>
      widget.controller.findTicket(widget.ticket.id) ?? widget.ticket;

  Future<void> _assign() async {
    final name = await askText(
      context,
      title: 'Tunjuk petugas',
      label: 'Nama petugas',
      action: 'Tunjuk petugas',
    );
    if (name == null) return;
    widget.controller.updateTicket(
      _ticket.id,
      event: 'Petugas ditunjuk',
      assignee: name,
      note: name,
    );
  }

  Future<void> _openAttachmentViewer() async {
    final attachments = _ticket.attachments;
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
    final attachmentCount = _ticket.attachments.length;
    if (attachmentCount == 0) return;
    setState(() {
      _selectedAttachmentIndex =
          (_selectedAttachmentIndex + offset + attachmentCount) %
          attachmentCount;
    });
  }

  void _openChat() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => RequestChatPage(
        ticket: _ticket,
        isAssignedTask: widget.isAssignedTask,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, _) => _page(),
  );

  Widget _page() {
    final ticket = _ticket;
    final assigned = widget.isAssignedTask;
    final accent = perspectiveColor(assigned);

    return RequestPageShell(
      title: 'Detail',
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    pageInset,
                    0,
                    pageInset,
                    20,
                  ),
                  children: [
                    _TicketSlip(ticket: ticket, isAssignedTask: assigned),
                    const SizedBox(height: 22),
                    _Card(
                      children: [
                        const _SectionTitle('Deskripsi keluhan'),
                        const SizedBox(height: 8),
                        Text(
                          ticket.description,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 14,
                            height: 1.6,
                          ),
                        ),
                        const _CardDivider(),
                        _InfoRow('Layanan', ticketCategory(ticket)),
                        if (ticket.location.isNotEmpty)
                          _InfoRow('Lokasi', ticket.location),
                        _InfoRow('Urgensi', ticket.urgency.label),
                        for (final entry in ticket.details.entries)
                          _InfoRow(entry.key, entry.value),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _Card(
                      children: [
                        const _SectionTitle('Alur penanganan'),
                        const SizedBox(height: 12),
                        _PartyRow(
                          label: assigned ? 'Pengirim' : 'Diajukan oleh',
                          name: ticket.requestedBy,
                          accent: accent,
                        ),
                        if (assigned)
                          _PartyDepartment(
                            label: 'Departemen asal',
                            value: ticket.department,
                          ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 2,
                            height: 18,
                            margin: const EdgeInsets.fromLTRB(18, 4, 0, 4),
                            color: ticketLine,
                          ),
                        ),
                        _PartyRow(
                          label: assigned ? 'Petugas' : 'Petugas tujuan',
                          name: ticket.assignee,
                          accent: accent,
                        ),
                        if (!assigned)
                          _PartyDepartment(
                            label: 'Departemen tujuan',
                            value: ticket.department,
                          ),
                        const _CardDivider(),
                        const _SectionTitle('Riwayat tiket'),
                        const SizedBox(height: 10),
                        TicketHistory(events: ticket.history),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Expanded(
                          child: _SectionTitle('Lampiran dari pengirim'),
                        ),
                        Text(
                          '${ticket.attachments.length} gambar',
                          style: const TextStyle(
                            color: muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (ticket.attachments.isEmpty)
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
                        attachments: ticket.attachments,
                        selectedIndex: _selectedAttachmentIndex,
                        accent: accent,
                        onSwipe: _changeAttachment,
                        onSelect: (index) =>
                            setState(() => _selectedAttachmentIndex = index),
                        onTap: _openAttachmentViewer,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 70, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: !widget.asSupervisor
                          ? TicketActions(
                              controller: widget.controller,
                              ticket: ticket,
                              isAssignedTask: assigned,
                            )
                          : ticket.isRunning
                          ? Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                onPressed: _assign,
                                style: compactButton(accent),
                                child: const Text('Tunjuk petugas'),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 10,
            child: IconButton.filled(
              tooltip: 'Buka chat tiket',
              onPressed: _openChat,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: accent,
                side: const BorderSide(color: ticketLine),
                elevation: 4,
                shadowColor: const Color(0x333d6b9e),
                fixedSize: const Size.square(48),
              ),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: requestDetailSurface,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 28, thickness: 1, color: ticketLine);
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: const TextStyle(
              color: ink,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: ink,
      fontSize: 14,
      fontWeight: FontWeight.w800,
    ),
  );
}

/// Kepala lembar work order: nomor, judul, dan posisi status.
class _TicketSlip extends StatelessWidget {
  const _TicketSlip({required this.ticket, required this.isAssignedTask});

  final HelpdeskTicket ticket;
  final bool isAssignedTask;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: perspectiveColor(isAssignedTask),
      borderRadius: BorderRadius.circular(20),
    ),
    padding: const EdgeInsets.all(6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAssignedTask ? 'TUGAS UNTUK SAYA' : 'TIKET SAYA',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'WO-${ticket.id.toString().padLeft(4, '0')}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ticket.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Dibuat ${formatTicketDate(ticket.createdAt)}',
                style: const TextStyle(color: Color(0xffdceeff), fontSize: 11),
              ),
            ],
          ),
        ),
        _StatusTrack(status: ticket.status),
      ],
    ),
  );
}

class _StatusTrack extends StatelessWidget {
  const _StatusTrack({required this.status});

  final TicketStatus status;

  static const _steps = [
    TicketStatus.open,
    TicketStatus.active,
    TicketStatus.done,
  ];

  int get _current => switch (status) {
    TicketStatus.open || TicketStatus.waitingApproval => 0,
    TicketStatus.active || TicketStatus.onHold => 1,
    TicketStatus.waitingConfirm || TicketStatus.done => 2,
    TicketStatus.rejected || TicketStatus.cancelled => -1,
  };

  Widget _label(TicketStatus shown, {required bool current}) => Row(
    children: [
      Icon(shown.icon, size: 13, color: current ? status.color : muted),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          shown.label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: current ? status.color : muted,
            fontSize: 11,
            fontWeight: current ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Status tiket: ${status.label}',
    excludeSemantics: true,
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      padding: const EdgeInsets.all(12),
      // Ditolak dan dibatalkan keluar dari jalur, cukup satu keterangan.
      child: _current < 0
          ? _label(status, current: true)
          : Row(
              children: [
                for (final (index, step) in _steps.indexed)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 4,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            color: index <= _current
                                ? status.color
                                : ticketLine,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 7),
                        _label(
                          index == _current ? status : step,
                          current: index == _current,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    ),
  );
}

class _PartyRow extends StatelessWidget {
  const _PartyRow({
    required this.label,
    required this.name,
    required this.accent,
  });

  final String label;
  final String name;
  final Color accent;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      PersonAvatar(name: name, color: accent),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: muted, fontSize: 10)),
            Text(
              name,
              style: const TextStyle(
                color: ink,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _PartyDepartment extends StatelessWidget {
  const _PartyDepartment({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 50, top: 6),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: muted, fontSize: 10)),
          Text(value, style: const TextStyle(color: ink, fontSize: 12)),
        ],
      ),
    ),
  );
}

class _SenderImage extends StatelessWidget {
  const _SenderImage({
    required this.attachments,
    required this.selectedIndex,
    required this.accent,
    required this.onSwipe,
    required this.onSelect,
    required this.onTap,
  });

  final List<TicketAttachment> attachments;
  final int selectedIndex;
  final Color accent;
  final ValueChanged<int> onSwipe;
  final ValueChanged<int> onSelect;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final attachment = attachments[selectedIndex];
    var horizontalDragDistance = 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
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
                color: Colors.white,
                child: InkWell(
                  key: const ValueKey('attachment-image'),
                  onTap: onTap,
                  child: Semantics(
                    button: true,
                    label: 'Perbesar lampiran ${selectedIndex + 1}',
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: SizedBox.expand(
                        key: ValueKey(selectedIndex),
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
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                attachment.description,
                style: const TextStyle(color: ink, fontSize: 12, height: 1.45),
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
        if (attachments.length > 1) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var index = 0; index < attachments.length; index++)
                Semantics(
                  button: true,
                  selected: index == selectedIndex,
                  label: 'Pilih lampiran ${index + 1}',
                  child: GestureDetector(
                    onTap: () => onSelect(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 56,
                      height: 56,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          width: 2,
                          color: index == selectedIndex ? accent : ticketLine,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: RequestAttachmentImage(
                          attachment: attachments[index],
                          fit: BoxFit.cover,
                          width: 48,
                          height: 48,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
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

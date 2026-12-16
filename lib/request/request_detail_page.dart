import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/ui.dart';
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
  });

  final HelpdeskController controller;

  final HelpdeskTicket ticket;
  final bool isAssignedTask;

  @override
  State<RequestDetailPage> createState() => _RequestDetailPageState();
}

class _RequestDetailPageState extends State<RequestDetailPage> {
  int _selectedAttachmentIndex = 0;
  String? _loadError;

  // Selalu baca versi terbaru agar status dan riwayat ikut berubah.
  HelpdeskTicket get _ticket =>
      widget.controller.findTicket(widget.ticket.key) ?? widget.ticket;

  StreamSubscription<void>? _changes;

  @override
  void initState() {
    super.initState();
    _load();
    // Daftar yang dimuat ulang hanya berisi ringkasan; rincian dan riwayat
    // perlu dimuat lagi saat tiket ini berubah di server.
    _changes = widget.controller.changes
        .where(
          (change) => HelpdeskController.changeKey(change) == widget.ticket.key,
        )
        .listen((_) => _load());
  }

  @override
  void dispose() {
    _changes?.cancel();
    super.dispose();
  }

  /// Daftar hanya memuat ringkasan; rincian, lampiran dan riwayat dimuat
  /// saat detail dibuka.
  Future<void> _load() async {
    final error = await widget.controller.loadTicket(_ticket);
    if (!mounted) return;
    setState(() => _loadError = error);
    final count = _ticket.attachments.length;
    if (_selectedAttachmentIndex >= count) {
      setState(() => _selectedAttachmentIndex = 0);
    }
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
        controller: widget.controller,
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
      light: true,
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(pageInset, 4, pageInset, 20),
                children: [
                  if (_loadError case final error?) ...[
                    InlineNotice(error, icon: Icons.error_outline_rounded),
                    const SizedBox(height: 12),
                  ],
                  _TicketSlip(ticket: ticket, isAssignedTask: assigned),
                  const SizedBox(height: 12),
                  _StatusTrack(status: ticket.status),
                  const SizedBox(height: 16),
                  InfoCard(
                    children: [
                      const _CardHeading('Deskripsi keluhan'),
                      const SizedBox(height: 8),
                      Text(ticket.description, style: AppText.body),
                      cardDivider,
                      InfoRow('Layanan', ticketCategory(ticket)),
                      if (ticket.location.isNotEmpty)
                        InfoRow('Lokasi', ticket.location),
                      InfoRow('Prioritas', ticket.urgency.label),
                      for (final entry in ticket.details.entries)
                        InfoRow(entry.key, entry.value),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InfoCard(
                    children: [
                      const _CardHeading('Alur penanganan'),
                      const SizedBox(height: 14),
                      _PartyRow(
                        label: 'Pengirim',
                        name: ticket.requestedBy,
                        department: assigned ? ticket.department : null,
                        departmentLabel: 'Departemen asal',
                        accent: accent,
                        tint: softBlue,
                      ),
                      const SizedBox(height: 8),
                      _PartyRow(
                        label: 'Petugas',
                        name: ticket.assignee,
                        department: assigned ? null : ticket.department,
                        departmentLabel: 'Departemen tujuan',
                        accent: accent,
                        tint: successTint,
                      ),
                      cardDivider,
                      const _CardHeading('Riwayat tiket'),
                      const SizedBox(height: 12),
                      TicketHistory(events: ticket.history),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InfoCard(
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: _CardHeading('Lampiran dari pengirim'),
                          ),
                          Tag(
                            '${ticket.attachments.length} gambar',
                            color: muted,
                            tint: mist,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (ticket.attachments.isEmpty)
                        Text('Belum ada gambar terlampir.', style: AppText.meta)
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
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 12),
            child: TicketActions(
              controller: widget.controller,
              ticket: ticket,
              isAssignedTask: assigned,
              onChat: _openChat,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardHeading extends StatelessWidget {
  const _CardHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, child: Text(text, style: AppText.section));
}

/// Kepala detail berbentuk karcis, sama dengan kartu tiket: bidang biru
/// berisi label, judul, nomor WO dan status; potongan bawah tanggal dibuat.
class _TicketSlip extends StatelessWidget {
  const _TicketSlip({required this.ticket, required this.isAssignedTask});

  final HelpdeskTicket ticket;
  final bool isAssignedTask;

  @override
  Widget build(BuildContext context) {
    final stub = math.max(44.0, MediaQuery.textScalerOf(context).scale(44));
    return Material(
      color: blue,
      shape: TicketShape(stub: stub),
      elevation: cardElevation,
      shadowColor: cardShadow,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAssignedTask ? 'Tugas untuk saya' : 'Tiket saya',
                  style: AppText.label.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  ticket.title,
                  style: AppText.intro.copyWith(
                    color: Colors.white,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      ticket.number,
                      style: AppText.code.copyWith(
                        color: Colors.white,
                        fontSize: 20,
                      ),
                    ),
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: ticket.status.tint,
                        shape: const StadiumBorder(),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: StatusTag(ticket.status),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            height: stub,
            color: ticket.status.tint,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.centerLeft,
            child: Text(
              'Dibuat ${formatTicketDate(ticket.createdAt)}',
              style: AppText.meta.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiga langkah penanganan sebagai lingkaran berikon yang tersambung.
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

  Widget _line(bool visible, bool reached) => Expanded(
    child: Container(
      height: 3,
      color: !visible
          ? Colors.transparent
          : reached
          ? status.color
          : ticketLine,
    ),
  );

  Widget _step(int index) {
    final current = index == _current;
    final shown = current ? status : _steps[index];
    final reached = index <= _current;
    return Column(
      children: [
        Row(
          children: [
            _line(index > 0, reached),
            CircleAvatar(
              radius: 17,
              backgroundColor: reached ? status.color : mist,
              child: Icon(
                shown.icon,
                size: 17,
                color: reached ? Colors.white : muted,
              ),
            ),
            _line(index < _steps.length - 1, index < _current),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          shown.label,
          maxLines: 2,
          textAlign: TextAlign.center,
          style: AppText.meta.copyWith(
            color: current ? status.color : muted,
            height: 1.25,
            fontWeight: current ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Status tiket: ${status.label}',
    excludeSemantics: true,
    // Ditolak dan dibatalkan keluar dari jalur, cukup satu keterangan.
    child: _current < 0
        ? Center(child: StatusTag(status))
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < _steps.length; index++)
                Expanded(child: _step(index)),
            ],
          ),
  );
}

/// Satu pihak dalam alur penanganan: peran, nama, dan departemennya.
class _PartyRow extends StatelessWidget {
  const _PartyRow({
    required this.label,
    required this.name,
    required this.accent,
    required this.departmentLabel,
    required this.tint,
    this.department,
  });

  final String label;
  final String name;
  final Color accent;
  final Color tint;
  final String departmentLabel;
  final String? department;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: tint.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(AppRadius.compact),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PersonAvatar(name: name, color: accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.caption),
              Text(
                name,
                style: AppText.body.copyWith(
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (department != null) ...[
                const SizedBox(height: 6),
                Text(departmentLabel, style: AppText.caption),
                Text(department!, style: AppText.bodySmall),
              ],
            ],
          ),
        ),
      ],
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
          borderRadius: BorderRadius.circular(AppRadius.field),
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
                color: mist,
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
            Expanded(child: Text(attachment.name, style: AppText.bodySmall)),
            const SizedBox(width: 8),
            Text(
              '${selectedIndex + 1}/${attachments.length}',
              style: AppText.caption.copyWith(fontWeight: FontWeight.w600),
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
                  child: InkWell(
                    onTap: () => onSelect(index),
                    borderRadius: BorderRadius.circular(12),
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

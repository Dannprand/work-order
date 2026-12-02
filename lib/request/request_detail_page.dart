import 'package:flutter/material.dart';

import '../shared/branding.dart';
import '../shared/helpdesk_page_frame.dart';
import 'request_model.dart';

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
    final selectedIndex = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => _AttachmentViewer(
          attachments: _sampleAttachments,
          initialIndex: _selectedAttachmentIndex,
        ),
      ),
    );
    if (selectedIndex != null && mounted) {
      setState(() => _selectedAttachmentIndex = selectedIndex);
    }
  }

  void _changeAttachment(int offset) {
    setState(() {
      _selectedAttachmentIndex =
          (_selectedAttachmentIndex + offset + _sampleAttachments.length) %
          _sampleAttachments.length;
    });
  }

  @override
  Widget build(BuildContext context) => _RequestPageShell(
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
              '${_sampleAttachments.length} gambar',
              style: const TextStyle(
                color: muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _SenderImage(
          attachments: _sampleAttachments,
          selectedIndex: _selectedAttachmentIndex,
          onPrevious: () => _changeAttachment(-1),
          onNext: () => _changeAttachment(1),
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

class RequestChatPage extends StatefulWidget {
  const RequestChatPage({
    super.key,
    required this.ticket,
    required this.isAssignedTask,
  });

  final HelpdeskTicket ticket;
  final bool isAssignedTask;

  @override
  State<RequestChatPage> createState() => _RequestChatPageState();
}

class _RequestChatPageState extends State<RequestChatPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final String _currentUser;
  late final String _otherUser;
  late final List<_MockChatMessage> _messages;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.isAssignedTask
        ? widget.ticket.assignee
        : widget.ticket.requestedBy;
    _otherUser = widget.isAssignedTask
        ? widget.ticket.requestedBy
        : widget.ticket.assignee;
    _messages = [
      _MockChatMessage(
        sender: _otherUser,
        message: 'Halo, saya sudah mengirimkan foto perangkat yang bermasalah.',
        time: '09:14',
        isMine: false,
      ),
      _MockChatMessage(
        sender: _currentUser,
        message: 'Terima kasih, saya akan memeriksa printer dan memberi kabar.',
        time: '09:18',
        isMine: true,
      ),
      _MockChatMessage(
        sender: _otherUser,
        message: 'Baik, kabari saya jika sudah ada pembaruan.',
        time: '09:20',
        isMine: false,
      ),
    ];
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    final now = DateTime.now();
    setState(() {
      _messages.add(
        _MockChatMessage(
          sender: _currentUser,
          message: message,
          time:
              '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
          isMine: true,
        ),
      );
      _messageController.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => _RequestPageShell(
    title: 'Chat',
    body: Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(pageInset, 0, pageInset, 10),
          padding: const EdgeInsets.all(13),
          decoration: requestDetailSurface,
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xffeaf3ff),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: Color(0xff2f70b6),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _otherUser,
                      style: const TextStyle(
                        color: ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'WO-${widget.ticket.id.toString().padLeft(4, '0')} · ${widget.ticket.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(pageInset, 12, pageInset, 16),
            children: [
              Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xffeaf3ff),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(
                      'Contoh percakapan · Hari ini',
                      style: TextStyle(
                        color: Color(0xff315f91),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              for (final message in _messages)
                _ChatMessageBubble(message: message),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(pageInset, 10, pageInset, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xffdeebf8))),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: InputDecoration(
                    hintText: 'Tulis pesan...',
                    filled: true,
                    fillColor: const Color(0xfff4f8fc),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              IconButton.filled(
                tooltip: 'Kirim pesan',
                onPressed: _sendMessage,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xff2f70b6),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(44, 44),
                  fixedSize: const Size(44, 44),
                ),
                icon: const Icon(Icons.send_rounded, size: 19),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MockChatMessage {
  const _MockChatMessage({
    required this.sender,
    required this.message,
    required this.time,
    required this.isMine,
  });

  final String sender;
  final String message;
  final String time;
  final bool isMine;
}

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({required this.message});

  final _MockChatMessage message;

  @override
  Widget build(BuildContext context) => Align(
    alignment: message.isMine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 280),
      margin: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: message.isMine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              message.isMine ? 'Anda' : message.sender,
              style: const TextStyle(
                color: muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: message.isMine ? const Color(0xff2f70b6) : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(15),
                topRight: const Radius.circular(15),
                bottomLeft: Radius.circular(message.isMine ? 15 : 4),
                bottomRight: Radius.circular(message.isMine ? 4 : 15),
              ),
              border: message.isMine
                  ? null
                  : Border.all(color: const Color(0xffdeebf8)),
            ),
            child: Text(
              message.message,
              style: TextStyle(
                color: message.isMine ? Colors.white : ink,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              message.time,
              style: const TextStyle(color: muted, fontSize: 9),
            ),
          ),
        ],
      ),
    ),
  );
}

class _RequestPageShell extends StatelessWidget {
  const _RequestPageShell({required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: helpdeskBackground,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                _DetailHeader(title: title),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _DetailHeader extends StatelessWidget {
  const _DetailHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(pageInset, 20, pageInset, 14),
    child: Row(
      children: [
        IconButton.filled(
          tooltip: 'Kembali',
          onPressed: () => Navigator.maybePop(context),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: blue,
          ),
          icon: const Icon(Icons.chevron_left_rounded, size: 24),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: ink,
              fontSize: 19,
              height: 1.16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 48),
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

typedef _TicketAttachment = ({
  String title,
  String description,
  String assetPath,
});

const _sampleAttachments = <_TicketAttachment>[
  (
    title: 'Printer Epson',
    description: 'Printer Epson tidak dapat mencetak dokumen. Mohon periksa koneksi dan kondisi tinta.',
    assetPath: 'assets/images/epson.jpg',
  ),
  (
    title: 'Printer HP',
    description: 'Hasil cetak printer HP terlihat buram. Mohon periksa toner dan unit pencetak.',
    assetPath: 'assets/images/hp.jpg',
  ),
  (
    title: 'Printer thermal',
    description: 'Cetakan printer thermal terputus-putus. Mohon periksa kertas dan kepala printer.',
    assetPath: 'assets/images/thermal.jpg',
  ),
];

class _SenderImage extends StatelessWidget {
  const _SenderImage({
    required this.attachments,
    required this.selectedIndex,
    required this.onPrevious,
    required this.onNext,
    required this.onTap,
  });

  final List<_TicketAttachment> attachments;
  final int selectedIndex;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final attachment = attachments[selectedIndex];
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
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Material(
                    color: const Color(0xfff3f7fb),
                    child: InkWell(
                      key: const ValueKey('attachment-image'),
                      onTap: onTap,
                      child: Semantics(
                        button: true,
                        label: 'Perbesar gambar ${attachment.title}',
                        child: Image.asset(
                          attachment.assetPath,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _GalleryArrow(
                        tooltip: 'Gambar sebelumnya',
                        icon: Icons.chevron_left_rounded,
                        onPressed: onPrevious,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _GalleryArrow(
                        tooltip: 'Gambar berikutnya',
                        icon: Icons.chevron_right_rounded,
                        onPressed: onNext,
                      ),
                    ),
                  ),
                ],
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
                        attachment.title,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        attachment.description,
                        style: const TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.4,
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

class _GalleryArrow extends StatelessWidget {
  const _GalleryArrow({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: ink,
      shape: const CircleBorder(),
      minimumSize: const Size(42, 42),
      fixedSize: const Size(42, 42),
    ),
    icon: Icon(icon, size: 25),
  );
}

class _AttachmentViewer extends StatefulWidget {
  const _AttachmentViewer({
    required this.attachments,
    required this.initialIndex,
  });

  final List<_TicketAttachment> attachments;
  final int initialIndex;

  @override
  State<_AttachmentViewer> createState() => _AttachmentViewerState();
}

class _AttachmentViewerState extends State<_AttachmentViewer> {
  late int _selectedIndex = widget.initialIndex;

  void _changeAttachment(int offset) {
    setState(() {
      _selectedIndex =
          (_selectedIndex + offset + widget.attachments.length) %
          widget.attachments.length;
    });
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
                      '${_selectedIndex + 1} dari ${widget.attachments.length} gambar',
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
              child: Stack(
                children: [
                  Center(
                    child: InteractiveViewer(
                      key: ValueKey(_selectedIndex),
                      minScale: 1,
                      maxScale: 4,
                      child: Image.asset(
                        attachment.assetPath,
                        width: size.width,
                        height: size.height * 0.65,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _GalleryArrow(
                        tooltip: 'Gambar sebelumnya',
                        icon: Icons.chevron_left_rounded,
                        onPressed: () => _changeAttachment(-1),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _GalleryArrow(
                        tooltip: 'Gambar berikutnya',
                        icon: Icons.chevron_right_rounded,
                        onPressed: () => _changeAttachment(1),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
              child: Column(
                children: [
                  Text(
                    attachment.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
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

const requestDetailSurface = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xffdeebf8))),
);

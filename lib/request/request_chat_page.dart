import 'package:flutter/material.dart';

import '../shared/helpdesk_page_frame.dart';
import 'request_model.dart';
import 'request_page_shell.dart';
import 'request_widgets.dart';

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

  Color get _ticketColor => perspectiveColor(widget.isAssignedTask);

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
        message: 'Halo, saya sudah mengirimkan foto untuk tiket ini. Mohon kabari jika ada pembaruan.',
        time: '09:14',
      ),
      _MockChatMessage(
        sender: _currentUser,
        message: 'Terima kasih, tiket sudah saya terima dan sedang saya tindak lanjuti.',
        time: '09:18',
        isMine: true,
      ),
      _MockChatMessage(
        sender: _otherUser,
        message: 'Baik, saya tunggu informasinya. Terima kasih.',
        time: '09:20',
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
          isNew: true,
        ),
      );
      _messageController.clear();
    });
    // Daftar terbalik: offset 0 adalah pesan paling baru.
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _contactCard() => Container(
    key: const ValueKey('chat-contact-card'),
    margin: const EdgeInsets.symmetric(horizontal: pageInset),
    padding: const EdgeInsets.all(12),
    decoration: ticketSurface,
    child: Column(
      children: [
        Row(
          children: [
            PersonAvatar(name: _otherUser, color: _ticketColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _otherUser,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    widget.isAssignedTask
                        ? 'Pengirim tiket'
                        : 'Petugas penanganan',
                    style: const TextStyle(color: muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: widget.ticket.status.tint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                widget.ticket.status.icon,
                size: 16,
                color: widget.ticket.status.color,
                semanticLabel: widget.ticket.status.label,
              ),
              const SizedBox(width: 8),
              Text(
                'WO-${widget.ticket.id.toString().padLeft(4, '0')}',
                style: TextStyle(
                  color: widget.ticket.status.color,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.ticket.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: ink, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _composer() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
    child: Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: const Color(0x333d6b9e),
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 5, 5, 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 4,
                textAlignVertical: TextAlignVertical.center,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                // onEditingComplete menjaga keyboard tetap terbuka.
                onEditingComplete: _sendMessage,
                style: const TextStyle(color: ink, fontSize: 13, height: 1.4),
                decoration: InputDecoration(
                  hintText: 'Tulis pesan',
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xfff8fbff),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: ticketLine),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: ticketLine),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: _ticketColor, width: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Kirim pesan',
              onPressed: _sendMessage,
              style: IconButton.styleFrom(
                backgroundColor: _ticketColor,
                foregroundColor: Colors.white,
                fixedSize: const Size(40, 40),
              ),
              icon: const Icon(Icons.send_rounded, size: 18),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Chat',
    body: Column(
      children: [
        _contactCard(),
        Expanded(
          // Pesan mulai dari atas. Begitu melebihi layar, daftar terbalik
          // tetap menempel pada pesan terbaru.
          child: Align(
            alignment: Alignment.topCenter,
            child: ListView.builder(
              controller: _scrollController,
              reverse: true,
              shrinkWrap: true,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(pageInset, 16, pageInset, 8),
              itemCount: _messages.length + 1,
              itemBuilder: (context, index) {
                if (index == _messages.length) {
                  return const _ChatDateDivider(label: 'Hari ini');
                }
                final position = _messages.length - 1 - index;
                final message = _messages[position];
                return _ChatMessageBubble(
                  key: ObjectKey(message),
                  message: message,
                  outgoingColor: _ticketColor,
                  startsGroup:
                      position == 0 ||
                      _messages[position - 1].isMine != message.isMine,
                );
              },
            ),
          ),
        ),
        _composer(),
      ],
    ),
  );
}

class _ChatDateDivider extends StatelessWidget {
  const _ChatDateDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Center(
      child: Text(
        label,
        style: const TextStyle(
          color: muted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _MockChatMessage {
  const _MockChatMessage({
    required this.sender,
    required this.message,
    required this.time,
    this.isMine = false,
    this.isNew = false,
  });

  final String sender;
  final String message;
  final String time;
  final bool isMine;
  final bool isNew;
}

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({
    super.key,
    required this.message,
    required this.outgoingColor,
    required this.startsGroup,
  });

  final _MockChatMessage message;
  final Color outgoingColor;
  final bool startsGroup;

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine;
    final bubble = Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(top: startsGroup ? 8 : 0, bottom: 4),
        child: Semantics(
          label: mine ? 'Anda' : message.sender,
          child: Container(
            key: ValueKey(
              mine ? 'outgoing-chat-bubble' : 'incoming-chat-bubble',
            ),
            constraints: const BoxConstraints(maxWidth: 290),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 7),
            decoration: BoxDecoration(
              color: mine ? outgoingColor : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(!mine && startsGroup ? 4 : 18),
                topRight: Radius.circular(mine && startsGroup ? 4 : 18),
                bottomLeft: const Radius.circular(18),
                bottomRight: const Radius.circular(18),
              ),
            ),
            child: IntrinsicWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    message.message,
                    style: TextStyle(
                      color: mine ? Colors.white : ink,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message.time,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: mine ? const Color(0xffdceeff) : muted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // Hanya pesan yang baru dikirim yang dianimasikan.
    if (!message.isNew || MediaQuery.disableAnimationsOf(context)) {
      return bubble;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
      child: bubble,
    );
  }
}

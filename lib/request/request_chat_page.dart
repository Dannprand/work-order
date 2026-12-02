import 'package:flutter/material.dart';

import '../shared/helpdesk_page_frame.dart';
import '../shared/processing_loading.dart';
import 'request_model.dart';
import 'request_page_shell.dart';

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

  Color get _ticketColor =>
      widget.isAssignedTask ? const Color(0xff103469) : const Color(0xff2f70b6);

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

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    final now = DateTime.now();
    await ProcessingActions.run(context, () {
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
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Chat',
    body: Column(
      children: [
        Container(
          key: const ValueKey('chat-contact-card'),
          margin: const EdgeInsets.fromLTRB(pageInset, 0, pageInset, 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xffdeebf8)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0d315f91),
                blurRadius: 16,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _otherUser,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.isAssignedTask
                              ? 'Pengirim tiket'
                              : 'Petugas penanganan',
                          style: const TextStyle(
                            color: muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: _ticketColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Text(
                        'WO-${widget.ticket.id.toString().padLeft(4, '0')}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xfff3f7fc),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  widget.ticket.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(pageInset, 14, pageInset, 16),
            children: [
              const _ChatDateDivider(label: 'Hari ini'),
              const SizedBox(height: 20),
              for (final message in _messages)
                _ChatMessageBubble(
                  message: message,
                  outgoingColor: _ticketColor,
                ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 12),
          padding: const EdgeInsets.fromLTRB(17, 4, 5, 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: const Color(0xffdce7f3)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x10315f91),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: const InputDecoration(
                    hintText: 'Tulis pesan...',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              IconButton.filled(
                tooltip: 'Kirim pesan',
                onPressed: _sendMessage,
                style: IconButton.styleFrom(
                  backgroundColor: _ticketColor,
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

class _ChatDateDivider extends StatelessWidget {
  const _ChatDateDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Divider(color: Color(0xffdce7f3))),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          label,
          style: const TextStyle(
            color: muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const Expanded(child: Divider(color: Color(0xffdce7f3))),
    ],
  );
}

class _MockChatMessage {
  const _MockChatMessage({
    required this.sender,
    required this.message,
    required this.time,
    this.isMine = false,
  });

  final String sender;
  final String message;
  final String time;
  final bool isMine;
}

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({
    required this.message,
    required this.outgoingColor,
  });

  final _MockChatMessage message;
  final Color outgoingColor;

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
            key: ValueKey(
              message.isMine ? 'outgoing-chat-bubble' : 'incoming-chat-bubble',
            ),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: message.isMine ? outgoingColor : Colors.white,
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

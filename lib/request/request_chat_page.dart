import 'package:flutter/material.dart';

import '../shared/ui.dart';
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
  late final List<ChatMessage> _messages;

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
    _messages = sampleChatMessages(me: _currentUser, other: _otherUser);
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
        ChatMessage(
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

  /// Lawan bicara di atas, lalu tiket yang dibicarakan di baki berwarna
  /// muda di dalam kartu, seperti baris penawaran pada Affirm.
  Widget _contactCard() => Container(
    key: const ValueKey('chat-contact-card'),
    margin: const EdgeInsets.symmetric(horizontal: pageInset),
    padding: const EdgeInsets.all(12),
    decoration: cardSurface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    style: AppText.cardTitle.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    widget.isAssignedTask
                        ? 'Pengirim tiket'
                        : 'Petugas penanganan',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusTag(widget.ticket.status),
          ],
        ),
        const SizedBox(height: 10),
        DecoratedBox(
          decoration: ShapeDecoration(
            color: _ticketColor.withValues(alpha: 0.07),
            shape: panelShape(cut: AppCorner.small),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
            child: Row(
              children: [
                LeadingIcon(
                  Icons.confirmation_number_outlined,
                  size: 32,
                  color: _ticketColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.ticket.number, style: AppText.code),
                      Text(
                        widget.ticket.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  // Kolom pesan berbentuk pil dan tombol kirim bulat, seperti tombol dan
  // isian pil pada referensi; tanpa bayangan.
  Widget _composer() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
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
            style: AppText.field.copyWith(height: 1.4),
            decoration: InputDecoration(
              hintText: 'Tulis pesan',
              hintStyle: AppText.bodySmall.copyWith(color: muted),
              isDense: true,
              filled: true,
              fillColor: fieldFill,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: ruleStrong),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: ruleStrong),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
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
            fixedSize: const Size(48, 48),
            shape: const CircleBorder(),
          ),
          icon: const Icon(Icons.send_rounded, size: 18),
        ),
      ],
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
    // Pil kecil di tengah, seperti penanda tanggal pada aplikasi pesan.
    child: Center(
      child: DecoratedBox(
        decoration: const ShapeDecoration(
          color: paperRaised,
          shape: StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(
            label,
            style: AppText.caption.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ),
  );
}

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({
    super.key,
    required this.message,
    required this.outgoingColor,
    required this.startsGroup,
  });

  final ChatMessage message;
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
            // Lebar mengikuti layar agar pesan panjang tidak terlalu sempit.
            constraints: BoxConstraints(
              maxWidth: (MediaQuery.sizeOf(context).width * 0.82).clamp(
                240,
                420,
              ),
            ),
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
                    style: AppText.body.copyWith(
                      color: mine ? Colors.white : ink,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message.time,
                    textAlign: TextAlign.right,
                    style: AppText.caption.copyWith(
                      color: mine ? Colors.white : muted,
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

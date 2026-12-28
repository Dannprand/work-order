import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../loan/loan_model.dart' show formatDay;
import '../shared/helpdesk_controller.dart';
import '../shared/ui.dart';
import 'request_model.dart';
import 'request_page_shell.dart';
import 'request_widgets.dart';

class RequestChatPage extends StatefulWidget {
  const RequestChatPage({
    super.key,
    required this.controller,
    required this.ticket,
    required this.isAssignedTask,
  });

  final HelpdeskController controller;
  final HelpdeskTicket ticket;
  final bool isAssignedTask;

  @override
  State<RequestChatPage> createState() => _RequestChatPageState();
}

/// Baris daftar chat: pesan atau pemisah tanggal.
typedef _ChatRow = ({ChatMessage? message, String? day});

class _RequestChatPageState extends State<RequestChatPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final String _otherUser = widget.isAssignedTask
      ? widget.ticket.requestedBy
      : widget.ticket.assignee;
  final _messages = <ChatMessage>[];
  bool _loading = true;
  bool _sending = false;
  bool _hasOlder = false;
  bool _loadingOlder = false;
  String? _loadError;

  Color get _ticketColor => perspectiveColor(widget.isAssignedTask);

  /// Server menutup chat selama tiket berstatus selesai.
  bool get _closed => widget.ticket.status == TicketStatus.done;

  StreamSubscription<void>? _changes;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _load();
    widget.controller.openChats.add(_visibleKey);
    _changes = widget.controller.changes
        .where(
          (change) =>
              change.type == 'message.created' &&
              HelpdeskController.changeKey(change) == widget.ticket.key,
        )
        .listen((_) => _loadNewer());
  }

  /// Pesan untuk chat yang sedang dibaca tidak perlu jadi notifikasi.
  String? _visibleKey() =>
      ModalRoute.of(context)?.isCurrent ?? true ? widget.ticket.key : null;

  /// Daftar terbalik: ujung atas daftar adalah batas gulir terjauh.
  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 120) _loadOlder();
  }

  @override
  void dispose() {
    _changes?.cancel();
    widget.controller.openChats.remove(_visibleKey);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final page = await widget.controller.messages(widget.ticket);
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(page.messages);
        _hasOlder = page.hasMore;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e.message;
      });
    }
  }

  /// Pesan baru dari server ditambahkan di bawah tanpa membuang pesan lama
  /// yang sudah dimuat.
  Future<void> _loadNewer() async {
    if (_loading) return;
    try {
      final page = await widget.controller.messages(widget.ticket);
      if (!mounted) return;
      final known = {for (final message in _messages) message.id};
      final newest = _messages.isEmpty ? null : _messages.last.id;
      setState(() {
        _messages.addAll([
          for (final message in page.messages)
            if (!known.contains(message.id) &&
                (newest == null || message.id > newest))
              message,
        ]);
      });
    } on ApiException {
      // Gagal diam-diam: pesan tetap muncul saat chat dibuka lagi.
    }
  }

  Future<void> _loadOlder() async {
    if (!_hasOlder || _loadingOlder || _messages.isEmpty) return;
    setState(() => _loadingOlder = true);
    try {
      final page = await widget.controller.messages(
        widget.ticket,
        before: _messages.first.id,
      );
      if (!mounted) return;
      final known = {for (final message in _messages) message.id};
      setState(() {
        // Daftar terbalik menjaga posisi gulir saat pesan lama ditambahkan
        // di atas.
        _messages.insertAll(0, [
          for (final message in page.messages)
            if (!known.contains(message.id)) message,
        ]);
        _hasOlder = page.hasMore && page.messages.isNotEmpty;
      });
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  /// Baris paling atas: tombol atau penanda memuat pesan lama.
  Widget _olderRow() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Center(
      child: _loadingOlder
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : TextButton.icon(
              onPressed: _loadOlder,
              style: TextButton.styleFrom(
                foregroundColor: _ticketColor,
                textStyle: AppText.action,
              ),
              icon: const Icon(Icons.history_rounded, size: 18),
              label: const Text('Muat pesan sebelumnya'),
            ),
    ),
  );

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final message = await widget.controller.sendMessage(widget.ticket, text);
      if (!mounted) return;
      setState(() {
        _messages.add(message);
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
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  static String _dayLabel(DateTime at) {
    final local = at.toLocal();
    final today = DateUtils.dateOnly(DateTime.now());
    final day = DateUtils.dateOnly(local);
    if (day == today) return 'Hari ini';
    if (day == today.subtract(const Duration(days: 1))) return 'Kemarin';
    return formatDay(local);
  }

  /// Pesan urut dari yang terlama, dengan pemisah setiap ganti hari.
  List<_ChatRow> get _rows {
    final rows = <_ChatRow>[];
    String? lastDay;
    for (final message in _messages) {
      final day = _dayLabel(message.at);
      if (day != lastDay) rows.add((message: null, day: day));
      rows.add((message: message, day: null));
      lastDay = day;
    }
    return rows;
  }

  /// Lawan bicara di atas, lalu tiket yang dibicarakan di potongan karcis.
  Widget _contactCard() {
    final stub = math.max(48.0, MediaQuery.textScalerOf(context).scale(48));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: pageInset),
      child: Material(
        key: const ValueKey('chat-contact-card'),
        color: fieldFill,
        shape: SlipShape(stub: stub),
        elevation: cardElevation,
        shadowColor: cardShadow,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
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
            ),
            Container(
              height: stub,
              color: widget.ticket.status.tint,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(widget.ticket.number, style: AppText.code),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.ticket.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: ink),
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

  // Kolom pesan berbentuk pil dan tombol kirim bulat, seperti tombol dan
  // isian pil pada referensi; tanpa bayangan.
  Widget _composer() => _closed
      ? const Padding(
          padding: EdgeInsets.fromLTRB(pageInset, 4, pageInset, 12),
          child: InlineNotice(
            'Chat ditutup karena tiket sudah selesai. Buka kembali tiket '
            'untuk melanjutkan percakapan.',
            icon: Icons.lock_outline_rounded,
          ),
        )
      : Padding(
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
                    fillColor: mist,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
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
                onPressed: _sending ? null : _sendMessage,
                style: IconButton.styleFrom(
                  backgroundColor: _ticketColor,
                  foregroundColor: onColor(_ticketColor),
                  fixedSize: const Size(48, 48),
                  shape: const CircleBorder(),
                ),
                icon: const Icon(Icons.send_rounded, size: 18),
              ),
            ],
          ),
        );

  Widget _conversation() {
    if (_loading) {
      // Bisa digulir agar tidak meluap di layar pendek.
      return ListView(
        padding: const EdgeInsets.all(pageInset),
        children: const [ListSkeleton()],
      );
    }
    if (_loadError case final error?) {
      return EmptyState(
        card: EmptyCard(
          icon: Icons.error_outline_rounded,
          title: 'Chat gagal dimuat',
          message: error,
          actionLabel: 'Coba lagi',
          onAction: _load,
        ),
      );
    }
    if (_messages.isEmpty) {
      return const EmptyState(
        card: EmptyCard(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Belum ada pesan',
          message: 'Tulis pesan pertama untuk tiket ini.',
        ),
      );
    }
    final rows = _rows;
    // Pesan mulai dari atas. Begitu melebihi layar, daftar terbalik tetap
    // menempel pada pesan terbaru.
    return Align(
      alignment: Alignment.topCenter,
      child: ListView.builder(
        controller: _scrollController,
        reverse: true,
        shrinkWrap: true,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(pageInset, 16, pageInset, 8),
        itemCount: rows.length + (_hasOlder ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == rows.length) return _olderRow();
          final position = rows.length - 1 - index;
          final row = rows[position];
          final message = row.message;
          if (message == null) return _ChatDateDivider(label: row.day!);
          final previous = rows[position - 1].message;
          return _ChatMessageBubble(
            key: ValueKey(message.id),
            message: message,
            outgoingColor: _ticketColor,
            startsGroup: previous == null || previous.isMine != message.isMine,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Chat',
    body: Column(
      children: [
        _contactCard(),
        Expanded(child: _conversation()),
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
        decoration: ShapeDecoration(color: softBlue, shape: StadiumBorder()),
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
              color: mine ? deepFill(outgoingColor) : fieldFill,
              border: Border.fromBorderSide(rimSide),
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
                  if (message.message.isNotEmpty)
                    Text(
                      message.message,
                      style: AppText.body.copyWith(
                        color: mine ? Colors.white : ink,
                        height: 1.45,
                      ),
                    ),
                  for (final name in message.attachments)
                    Text(
                      'Lampiran: $name',
                      style: AppText.bodySmall.copyWith(
                        color: mine ? Colors.white : muted,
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

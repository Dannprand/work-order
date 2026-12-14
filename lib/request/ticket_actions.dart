import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'request_model.dart';
import 'request_widgets.dart';

typedef _ActionSpec = ({
  String label,
  VoidCallback onPressed,
  bool primary,
  Color color,
});

/// Bilah aksi di bawah detail tiket: chat, lalu aksi sesuai peran
/// (petugas atau pengirim) dan status tiket. Aksi utama selalu di kanan
/// bawah. Hanya aksi yang tersedia di server yang ditampilkan.
class TicketActions extends StatelessWidget {
  const TicketActions({
    super.key,
    required this.controller,
    required this.ticket,
    required this.isAssignedTask,
    required this.onChat,
  });

  final HelpdeskController controller;
  final HelpdeskTicket ticket;
  final bool isAssignedTask;
  final VoidCallback onChat;

  Color get _accent => perspectiveColor(isAssignedTask);

  /// Work order Building & Facility tidak punya chat.
  bool get _hasChat => !ticket.isFacility;

  Future<void> _run(
    BuildContext context,
    Future<String?> Function() action,
  ) async {
    String? error;
    await ProcessingActions.run(context, () async => error = await action());
    if (error != null && context.mounted) showMessage(context, error!);
  }

  Future<void> _complete(BuildContext context) async {
    final note = await showSheet<String>(context, _CompleteSheet(_accent));
    if (note != null && context.mounted) {
      await _run(context, () => controller.completeTicket(ticket, note));
    }
  }

  Future<void> _reopen(BuildContext context) async {
    final note = await askText(
      context,
      title: 'Buka kembali',
      label: 'Apa yang masih bermasalah?',
      action: 'Buka kembali',
      actionColor: _accent,
    );
    if (note != null && context.mounted) {
      await _run(context, () => controller.reopenTicket(ticket, note));
    }
  }

  List<_ActionSpec> _specs(BuildContext context) {
    // Status work order dan peminjaman diubah lewat alur masing-masing,
    // yang belum tersedia di aplikasi.
    if (ticket.isFacility || ticket.isLoan) return const [];

    _ActionSpec primary(String label, VoidCallback onPressed) =>
        (label: label, onPressed: onPressed, primary: true, color: _accent);
    _ActionSpec secondary(String label, VoidCallback onPressed) =>
        (label: label, onPressed: onPressed, primary: false, color: _accent);

    if (isAssignedTask) {
      final isMine = ticket.assigneeIds.contains(controller.userId);
      return switch (ticket.status) {
        TicketStatus.open => [
          primary(
            'Ambil tugas',
            () => _run(context, () => controller.takeTicket(ticket)),
          ),
        ],
        TicketStatus.active when isMine => [
          secondary(
            'Lepas tugas',
            () => _run(context, () => controller.releaseTicket(ticket)),
          ),
          primary('Selesaikan', () => _complete(context)),
        ],
        TicketStatus.active => [
          primary(
            'Ikut menangani',
            () => _run(context, () => controller.takeTicket(ticket)),
          ),
        ],
        TicketStatus.done => [primary('Buka kembali', () => _reopen(context))],
        _ => const [],
      };
    }
    return switch (ticket.status) {
      TicketStatus.done => [primary('Buka kembali', () => _reopen(context))],
      _ => const [],
    };
  }

  Widget _button(_ActionSpec spec) => spec.primary
      ? FilledButton(
          onPressed: spec.onPressed,
          style: compactButton(spec.color),
          child: Text(spec.label, textAlign: TextAlign.center),
        )
      : OutlinedButton(
          onPressed: spec.onPressed,
          style: compactOutlinedButton(spec.color),
          child: Text(spec.label, textAlign: TextAlign.center),
        );

  @override
  Widget build(BuildContext context) {
    final specs = _specs(context);
    final chatLabel = isAssignedTask
        ? 'Chat dengan pengirim'
        : 'Chat dengan petugas';

    if (specs.isEmpty) {
      if (!_hasChat) return const SizedBox.shrink();
      // Tanpa aksi lain, chat menjadi satu tombol lebar yang jelas.
      return Tooltip(
        message: 'Buka chat tiket',
        child: OutlinedButton.icon(
          onPressed: onChat,
          style: secondaryButton(_accent),
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 19),
          label: Text(chatLabel),
        ),
      );
    }

    final main = specs.last;
    final others = specs.sublist(0, specs.length - 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (others.isNotEmpty) ...[
          Row(
            children: [
              for (final (index, spec) in others.indexed) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(child: _button(spec)),
              ],
            ],
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            if (_hasChat) ...[
              IconButton.outlined(
                tooltip: 'Buka chat tiket',
                onPressed: onChat,
                style: iconKeyButton(_accent),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(child: _button(main)),
          ],
        ),
      ],
    );
  }
}

/// Riwayat tiket sebagai linimasa: terbaru di atas.
class TicketHistory extends StatelessWidget {
  const TicketHistory({super.key, required this.events});

  final List<TicketEvent> events;

  @override
  Widget build(BuildContext context) {
    final newestFirst = events.reversed.toList();
    return Column(
      children: [
        for (final (index, event) in newestFirst.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 22,
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: index == 0 ? accentBlue : Colors.white,
                          border: Border.all(
                            color: index == 0 ? accentBlue : ruleStrong,
                            width: 2,
                          ),
                        ),
                      ),
                      if (index < newestFirst.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            color: ticketLine,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: index == newestFirst.length - 1 ? 0 : 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          style: AppText.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${event.actor}, ${formatTicketDate(event.at)}',
                          style: AppText.meta,
                        ),
                        if (event.note != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: ShapeDecoration(
                              color: fieldFill,
                              shape: panelShape(
                                cut: AppCorner.small,
                                side: const BorderSide(color: ticketLine),
                              ),
                            ),
                            child: Text(event.note!, style: AppText.bodySmall),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CompleteSheet extends StatefulWidget {
  const _CompleteSheet(this.accent);

  final Color accent;

  @override
  State<_CompleteSheet> createState() => _CompleteSheetState();
}

class _CompleteSheetState extends State<_CompleteSheet> {
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Selesaikan tugas',
    subtitle: 'Pengirim dapat membuka kembali bila masalah belum beres.',
    children: [
      TextField(
        controller: _note,
        minLines: 2,
        maxLines: 4,
        style: AppText.field,
        textCapitalization: TextCapitalization.sentences,
        decoration: fieldStyle('Apa yang sudah dikerjakan?')
            .copyWith(errorText: _error),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () {
          final note = _note.text.trim();
          if (note.isEmpty) {
            setState(() => _error = 'Bagian ini wajib diisi.');
            return;
          }
          Navigator.pop(context, note);
        },
        style: primaryButton(widget.accent),
        child: const Text('Tandai selesai'),
      ),
    ],
  );
}

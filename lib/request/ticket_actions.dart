import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../shared/helpdesk_controller.dart';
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
/// (petugas atau pengadu) dan status tiket. Aksi utama selalu di kanan bawah.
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

  void _update(String event, TicketStatus status, {String? note}) => controller
      .updateTicket(ticket.id, event: event, status: status, note: note);

  Future<void> _withNote(
    BuildContext context, {
    required String action,
    required String label,
    required String event,
    required TicketStatus status,
    Color color = accentBlue,
  }) async {
    final note = await askText(
      context,
      title: action,
      label: label,
      action: action,
      actionColor: color,
    );
    if (note != null) _update(event, status, note: note);
  }

  Future<void> _reassign(BuildContext context) async {
    final name = await askText(
      context,
      title: 'Alihkan tugas',
      label: 'Nama petugas baru',
      action: 'Alihkan tugas',
      actionColor: _accent,
    );
    if (name == null) return;
    controller.updateTicket(
      ticket.id,
      event: 'Tugas dialihkan',
      assignee: name,
      note: 'Dialihkan ke $name',
    );
  }

  Future<void> _complete(BuildContext context) async {
    final note = await showSheet<String>(context, _CompleteSheet(_accent));
    if (note != null) {
      _update('Pekerjaan selesai', TicketStatus.waitingConfirm, note: note);
    }
  }

  Future<void> _confirm(BuildContext context) async {
    final rating = await showSheet<int>(context, const _RatingSheet());
    if (rating == null) return;
    controller.updateTicket(
      ticket.id,
      event: 'Dikonfirmasi selesai',
      status: TicketStatus.done,
      note: 'Penilaian $rating dari 5',
    );
  }

  List<_ActionSpec> _specs(BuildContext context) {
    _ActionSpec primary(String label, VoidCallback onPressed) =>
        (label: label, onPressed: onPressed, primary: true, color: _accent);
    _ActionSpec secondary(
      String label,
      VoidCallback onPressed, [
      Color color = accentBlue,
    ]) => (label: label, onPressed: onPressed, primary: false, color: color);

    if (isAssignedTask) {
      return switch (ticket.status) {
        TicketStatus.open => [
          secondary(
            'Tolak',
            () => _withNote(
              context,
              action: 'Tolak tiket',
              label: 'Alasan penolakan',
              event: 'Tiket ditolak',
              status: TicketStatus.rejected,
              color: danger,
            ),
            danger,
          ),
          secondary('Alihkan', () => _reassign(context), _accent),
          primary(
            'Terima tugas',
            () => _update('Tugas diterima', TicketStatus.active),
          ),
        ],
        TicketStatus.active => [
          secondary(
            'Tunda',
            () => _withNote(
              context,
              action: 'Tunda pekerjaan',
              label: 'Alasan, misalnya menunggu suku cadang',
              event: 'Pekerjaan ditunda',
              status: TicketStatus.onHold,
              color: _accent,
            ),
            _accent,
          ),
          primary('Selesaikan', () => _complete(context)),
        ],
        TicketStatus.onHold => [
          primary(
            'Lanjutkan pekerjaan',
            () => _update('Pekerjaan dilanjutkan', TicketStatus.active),
          ),
        ],
        _ => const [],
      };
    }
    return switch (ticket.status) {
      TicketStatus.open => [
        secondary(
          'Batalkan tiket',
          () => _withNote(
            context,
            action: 'Batalkan tiket',
            label: 'Alasan pembatalan',
            event: 'Tiket dibatalkan',
            status: TicketStatus.cancelled,
            color: danger,
          ),
          danger,
        ),
      ],
      TicketStatus.waitingConfirm => [
        secondary(
          'Buka kembali',
          () => _withNote(
            context,
            action: 'Buka kembali',
            label: 'Apa yang masih bermasalah?',
            event: 'Tiket dibuka kembali',
            status: TicketStatus.active,
          ),
        ),
        primary('Konfirmasi selesai', () => _confirm(context)),
      ],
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

    // Tanpa aksi lain, chat menjadi satu tombol lebar yang jelas.
    if (specs.isEmpty) {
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
            IconButton.outlined(
              tooltip: 'Buka chat tiket',
              onPressed: onChat,
              style: IconButton.styleFrom(
                foregroundColor: _accent,
                backgroundColor: Colors.white,
                side: BorderSide(color: _accent.withValues(alpha: 0.45)),
                fixedSize: const Size.square(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.field),
                ),
              ),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
            ),
            const SizedBox(width: 8),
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
                            color: index == 0
                                ? accentBlue
                                : const Color(0xffb9cfe8),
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
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${event.actor} · ${formatTicketDate(event.at)}',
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
                            decoration: BoxDecoration(
                              color: fieldFill,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: ticketLine),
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
  XFile? _photo;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    try {
      final photo = await ImagePicker().pickImage(source: ImageSource.camera);
      if (photo != null && mounted) setState(() => _photo = photo);
    } catch (_) {
      if (mounted) showMessage(context, 'Kamera tidak dapat dibuka.');
    }
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Selesaikan tugas',
    subtitle: 'Pengirim akan diminta mengonfirmasi hasilnya.',
    children: [
      TextField(
        controller: _note,
        minLines: 2,
        maxLines: 4,
        style: AppText.field,
        textCapitalization: TextCapitalization.sentences,
        decoration: fieldStyle(
          'Apa yang sudah dikerjakan?',
        ).copyWith(errorText: _error),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _takePhoto,
        style: secondaryButton(widget.accent),
        icon: const Icon(Icons.photo_camera_outlined, size: 18),
        label: Text(_photo == null ? 'Foto hasil (opsional)' : 'Ganti foto hasil'),
      ),
      if (_photo != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('Foto terpilih: ${_photo!.name}', style: AppText.meta),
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
        child: const Text('Kirim hasil pekerjaan'),
      ),
    ],
  );
}

class _RatingSheet extends StatefulWidget {
  const _RatingSheet();

  @override
  State<_RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends State<_RatingSheet> {
  static const _labels = [
    'Pilih jumlah bintang',
    'Sangat kurang',
    'Kurang',
    'Cukup',
    'Baik',
    'Sangat baik',
  ];

  int _rating = 0;

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Bagaimana penanganannya?',
    subtitle: 'Penilaian membantu unit meningkatkan layanan.',
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var star = 1; star <= 5; star++)
            IconButton(
              tooltip: '$star bintang',
              isSelected: star <= _rating,
              onPressed: () => setState(() => _rating = star),
              icon: Icon(
                star <= _rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 34,
                color: const Color(0xffc98a12),
              ),
            ),
        ],
      ),
      Text(
        _labels[_rating],
        textAlign: TextAlign.center,
        style: AppText.meta.copyWith(
          color: _rating == 0 ? muted : ink,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _rating == 0 ? null : () => Navigator.pop(context, _rating),
        style: primaryButton(),
        child: const Text('Konfirmasi selesai'),
      ),
    ],
  );
}

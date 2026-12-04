import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/ui.dart';
import 'request_model.dart';
import 'request_widgets.dart';

/// Tombol aksi sesuai peran (petugas atau pengadu) dan status tiket.
class TicketActions extends StatelessWidget {
  const TicketActions({
    super.key,
    required this.controller,
    required this.ticket,
    required this.isAssignedTask,
  });

  final HelpdeskController controller;
  final HelpdeskTicket ticket;
  final bool isAssignedTask;

  void _update(String event, TicketStatus status, {String? note}) => controller
      .updateTicket(ticket.id, event: event, status: status, note: note);

  Future<void> _withNote(
    BuildContext context, {
    required String action,
    required String label,
    required String event,
    required TicketStatus status,
  }) async {
    final note = await askText(
      context,
      title: action,
      label: label,
      action: action,
    );
    if (note != null) _update(event, status, note: note);
  }

  Future<void> _reassign(BuildContext context) async {
    final name = await askText(
      context,
      title: 'Alihkan tugas',
      label: 'Nama petugas baru',
      action: 'Alihkan tugas',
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
    final note = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) => const _CompleteSheet(),
    );
    if (note != null) {
      _update('Pekerjaan selesai', TicketStatus.waitingConfirm, note: note);
    }
  }

  Future<void> _confirm(BuildContext context) async {
    final rating = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      builder: (_) => const _RatingSheet(),
    );
    if (rating == null) return;
    controller.updateTicket(
      ticket.id,
      event: 'Dikonfirmasi selesai',
      status: TicketStatus.done,
      note: 'Penilaian $rating dari 5',
    );
  }

  Widget _primary(String label, VoidCallback onPressed) => FilledButton(
    onPressed: onPressed,
    style: compactButton(perspectiveColor(isAssignedTask)),
    child: Text(label),
  );

  Widget _secondary(
    String label,
    VoidCallback onPressed, [
    Color color = accentBlue,
  ]) => OutlinedButton(
    onPressed: onPressed,
    style: compactOutlinedButton(color),
    child: Text(label),
  );

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[];
    if (isAssignedTask) {
      switch (ticket.status) {
        case TicketStatus.open:
          actions.addAll([
            _secondary(
              'Tolak',
              () => _withNote(
                context,
                action: 'Tolak tiket',
                label: 'Alasan penolakan',
                event: 'Tiket ditolak',
                status: TicketStatus.rejected,
              ),
              danger,
            ),
            _secondary('Alihkan', () => _reassign(context)),
            _primary(
              'Terima tugas',
              () => _update('Tugas diterima', TicketStatus.active),
            ),
          ]);
        case TicketStatus.active:
          actions.addAll([
            _secondary(
              'Tunda',
              () => _withNote(
                context,
                action: 'Tunda pekerjaan',
                label: 'Alasan, misalnya menunggu suku cadang',
                event: 'Pekerjaan ditunda',
                status: TicketStatus.onHold,
              ),
            ),
            _primary('Selesaikan', () => _complete(context)),
          ]);
        case TicketStatus.onHold:
          actions.add(
            _primary(
              'Lanjutkan pekerjaan',
              () => _update('Pekerjaan dilanjutkan', TicketStatus.active),
            ),
          );
        default:
          break;
      }
    } else {
      switch (ticket.status) {
        case TicketStatus.open:
          actions.add(
            _secondary(
              'Batalkan tiket',
              () => _withNote(
                context,
                action: 'Batalkan tiket',
                label: 'Alasan pembatalan',
                event: 'Tiket dibatalkan',
                status: TicketStatus.cancelled,
              ),
              danger,
            ),
          );
        case TicketStatus.waitingConfirm:
          actions.addAll([
            _secondary(
              'Buka kembali',
              () => _withNote(
                context,
                action: 'Buka kembali',
                label: 'Apa yang masih bermasalah?',
                event: 'Tiket dibuka kembali',
                status: TicketStatus.active,
              ),
            ),
            _primary('Konfirmasi selesai', () => _confirm(context)),
          ]);
        default:
          break;
      }
    }
    return Wrap(alignment: WrapAlignment.end, spacing: 6, children: actions);
  }
}

class TicketHistory extends StatelessWidget {
  const TicketHistory({super.key, required this.events});

  final List<TicketEvent> events;

  @override
  Widget build(BuildContext context) {
    final newestFirst = events.reversed.toList();
    return Column(
      children: [
        for (final (index, event) in newestFirst.indexed)
          Padding(
            padding: EdgeInsets.only(
              bottom: index == newestFirst.length - 1 ? 0 : 14,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4, right: 12),
                  child: Icon(
                    Icons.circle,
                    size: 9,
                    color: index == 0 ? accentBlue : const Color(0xffb9cfe8),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        [
                          '${event.actor}, ${formatTicketDate(event.at)}',
                          if (event.note != null) event.note!,
                        ].join('\n'),
                        style: const TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.45,
                        ),
                      ),
                    ],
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
  const _CompleteSheet();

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
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      20 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Selesaikan tugas',
          style: TextStyle(
            color: ink,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _note,
          minLines: 2,
          maxLines: 4,
          decoration: fieldStyle('Apa yang sudah dikerjakan?')
              .copyWith(errorText: _error),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _takePhoto,
          style: secondaryButton(),
          icon: const Icon(Icons.photo_camera_outlined, size: 18),
          label: Text(_photo == null ? 'Foto hasil' : 'Ganti foto hasil'),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () {
            final note = _note.text.trim();
            if (note.isEmpty) {
              setState(() => _error = 'Bagian ini wajib diisi.');
              return;
            }
            Navigator.pop(context, note);
          },
          style: primaryButton(),
          child: const Text('Kirim hasil pekerjaan'),
        ),
      ],
    ),
  );
}

class _RatingSheet extends StatefulWidget {
  const _RatingSheet();

  @override
  State<_RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends State<_RatingSheet> {
  int _rating = 0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Bagaimana penanganannya?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: ink,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var star = 1; star <= 5; star++)
              IconButton(
                tooltip: '$star bintang',
                onPressed: () => setState(() => _rating = star),
                icon: Icon(
                  star <= _rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 32,
                  color: const Color(0xffc98a12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _rating == 0
              ? null
              : () => Navigator.pop(context, _rating),
          style: primaryButton(),
          child: const Text('Konfirmasi selesai'),
        ),
      ],
    ),
  );
}

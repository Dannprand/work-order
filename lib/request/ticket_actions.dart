import 'package:flutter/material.dart';

import '../facility/facility_forms_page.dart';
import '../facility/facility_job_sheets.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/page_transitions.dart';
import '../shared/processing_loading.dart';
import '../shared/share_file.dart';
import '../shared/ui.dart';
import 'attachment_viewer.dart';
import 'request_model.dart';
import 'request_widgets.dart';
import 'ticket_manage_sheets.dart';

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

  bool get _isMyRequest => controller.isMyRequest(ticket);

  /// Work order Building & Facility tidak punya chat.
  bool get _hasChat => !ticket.isFacility;

  /// Menu kelola (ubah, PDF, hapus) untuk staf Building & Facility.
  bool get _hasStaffMenu =>
      ticket.isFacility &&
      isAssignedTask &&
      (controller.isFacilityStaff || controller.isSuperAdmin);

  /// Menu kelola tiket (alihkan, prioritas) untuk petugas yang menangani.
  bool get _hasTicketMenu => isAssignedTask && controller.managesTicket(ticket);

  Future<void> _ticketMenu(BuildContext context) async {
    final choice = await showSheet<String>(
      context,
      SheetFrame(
        title: 'Kelola ${ticket.number}',
        children: [
          Panel(
            children: [
              if (controller.hasRoom(ticket))
                PanelRow(
                  icon: Icons.person_add_alt_outlined,
                  title: 'Tambah rekan',
                  subtitle: 'Kerjakan tiket ini bersama rekan',
                  onTap: () => Navigator.pop(context, 'add'),
                ),
              PanelRow(
                icon: Icons.swap_horiz_rounded,
                title: 'Alihkan ke rekan',
                subtitle: 'Serahkan tempat di tiket ini kepada rekan',
                onTap: () => Navigator.pop(context, 'transfer'),
              ),
              PanelRow(
                icon: Icons.flag_outlined,
                title: 'Ubah prioritas',
                subtitle: 'Saat ini: ${ticket.urgency.label}',
                onTap: () => Navigator.pop(context, 'priority'),
              ),
              if (controller.removableStaff(ticket).isNotEmpty)
                PanelRow(
                  icon: Icons.person_remove_outlined,
                  iconColor: danger,
                  title: 'Keluarkan petugas',
                  subtitle: 'Tanpa pengganti',
                  onTap: () => Navigator.pop(context, 'remove'),
                ),
            ],
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case 'add':
        final added = await showSheet<String>(
          context,
          TicketAddColleagueSheet(controller: controller, ticket: ticket),
        );
        if (added != null && context.mounted) {
          showMessage(context, '$added ikut menangani ${ticket.number}.');
        }
      case 'transfer':
        final wasMine = ticket.assigneeIds.contains(controller.userId);
        final receiver = await showSheet<String>(
          context,
          TicketTransferSheet(controller: controller, ticket: ticket),
        );
        if (receiver == null || !context.mounted) return;
        showMessage(context, 'Tiket ${ticket.number} dialihkan ke $receiver.');
        // Tempat saya sudah diserahkan: tiket bukan lagi tugas saya.
        final stillMine =
            controller
                .findTicket(ticket.key)
                ?.assigneeIds
                .contains(controller.userId) ??
            false;
        if (wasMine && !stillMine) Navigator.pop(context);
      case 'priority':
        final urgency = await showSheet<Urgency>(
          context,
          TicketPrioritySheet(controller: controller, ticket: ticket),
        );
        if (urgency != null && context.mounted) {
          showMessage(context, 'Prioritas diubah: ${urgency.label}.');
        }
      case 'remove':
        final removed = await showSheet<String>(
          context,
          TicketRemoveStaffSheet(controller: controller, ticket: ticket),
        );
        if (removed != null && context.mounted) {
          showMessage(context, '$removed dikeluarkan dari ${ticket.number}.');
        }
    }
  }

  /// Menyerahkan tiket Terbuka langsung kepada rekan. Tiketnya keluar dari
  /// antrean saya, jadi halaman detail ditutup.
  Future<void> _appoint(BuildContext context) async {
    final name = await showSheet<String>(
      context,
      TicketAddColleagueSheet(controller: controller, ticket: ticket),
    );
    if (name == null || !context.mounted) return;
    showMessage(context, '$name ditunjuk menangani ${ticket.number}.');
    Navigator.pop(context);
  }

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

  Future<void> _facilityUpdate(
    BuildContext context, {
    required String title,
    required String noteLabel,
    required String action,
    String? status,
  }) => showSheet<bool>(
    context,
    FacilityUpdateSheet(
      controller: controller,
      job: ticket,
      title: title,
      noteLabel: noteLabel,
      action: action,
      status: status,
    ),
  );

  Future<void> _withdraw(BuildContext context) async {
    final confirmed = await showSheet<bool>(
      context,
      SheetFrame(
        title: 'Tarik laporan?',
        subtitle:
            'Laporan ${ticket.number} dihapus dan tidak akan dikerjakan. '
            'Hanya bisa selama belum diambil petugas.',
        children: [
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: primaryButton(danger),
            child: const Text('Tarik laporan'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await _delete(context);
  }

  Future<void> _delete(BuildContext context) async {
    String? error;
    await ProcessingActions.run(
      context,
      () async => error = await controller.deleteFacilityJob(ticket),
    );
    if (!context.mounted) return;
    if (error != null) {
      showMessage(context, error!);
      return;
    }
    showMessage(context, 'Work order ${ticket.number} dihapus.');
    Navigator.pop(context);
  }

  Future<void> _staffMenu(BuildContext context) async {
    final choice = await showSheet<String>(
      context,
      SheetFrame(
        title: 'Kelola ${ticket.number}',
        children: [
          Panel(
            children: [
              if (ticket.facility != null)
                PanelRow(
                  icon: Icons.edit_outlined,
                  title: 'Ubah data work order',
                  onTap: () => Navigator.pop(context, 'edit'),
                ),
              PanelRow(
                icon: Icons.description_outlined,
                title: 'Formulir 007 / 008',
                subtitle: 'Laporan kerusakan dan permintaan barang/jasa',
                onTap: () => Navigator.pop(context, 'forms'),
              ),
              PanelRow(
                icon: Icons.picture_as_pdf_outlined,
                title: 'Unduh formulir 002 (PDF)',
                onTap: () => Navigator.pop(context, 'pdf'),
              ),
              PanelRow(
                icon: Icons.delete_outline_rounded,
                iconColor: danger,
                title: 'Hapus work order',
                onTap: () => Navigator.pop(context, 'delete'),
              ),
            ],
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case 'edit':
        final saved = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) =>
                FacilityJobEditPage(controller: controller, job: ticket),
          ),
        );
        if (saved == true && context.mounted) {
          showMessage(context, 'Perubahan disimpan.');
        }
      case 'forms':
        pushPage(
          context,
          FacilityFormsPage(controller: controller, job: ticket),
        );
      case 'pdf':
        await downloadAndShare(
          context,
          () => controller.facilityJobPdf(ticket),
          fallbackName: '${ticket.number}.pdf',
          mimeType: 'application/pdf',
        );
      case 'delete':
        final confirmed = await showSheet<bool>(
          context,
          SheetFrame(
            title: 'Hapus ${ticket.number}?',
            subtitle: 'Work order beserta riwayatnya dihapus permanen.',
            children: [
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: primaryButton(danger),
                child: const Text('Hapus work order'),
              ),
            ],
          ),
        );
        if (confirmed == true && context.mounted) await _delete(context);
    }
  }

  List<_ActionSpec> _facilitySpecs(BuildContext context) {
    _ActionSpec primary(String label, VoidCallback onPressed) =>
        (label: label, onPressed: onPressed, primary: true, color: _accent);
    _ActionSpec secondary(String label, VoidCallback onPressed) =>
        (label: label, onPressed: onPressed, primary: false, color: _accent);

    if (!isAssignedTask) {
      // Pelapor hanya bisa menarik laporan yang belum diambil.
      return ticket.status == TicketStatus.open
          ? [
              (
                label: 'Tarik laporan',
                onPressed: () => _withdraw(context),
                primary: false,
                color: danger,
              ),
            ]
          : const [];
    }
    final handles = controller.handlesFacilityJob(ticket);
    return switch (ticket.status) {
      // Pengirim tidak mengerjakan laporannya sendiri.
      TicketStatus.open when _isMyRequest => const [],
      TicketStatus.open => [
        primary(
          'Ambil work order',
          () => showSheet<bool>(
            context,
            FacilityTakeSheet(controller: controller, job: ticket),
          ),
        ),
      ],
      TicketStatus.active when handles => [
        secondary(
          'Kirim progres',
          () => _facilityUpdate(
            context,
            title: 'Kirim progres',
            noteLabel: 'Apa yang sudah dikerjakan?',
            action: 'Kirim progres',
          ),
        ),
        primary(
          'Selesaikan',
          () => _facilityUpdate(
            context,
            title: 'Selesaikan work order',
            noteLabel: 'Hasil pekerjaan',
            action: 'Tandai selesai',
            status: 'done',
          ),
        ),
      ],
      TicketStatus.done when handles => [
        primary(
          'Buka kembali',
          () => _facilityUpdate(
            context,
            title: 'Buka kembali',
            noteLabel: 'Apa yang masih perlu dikerjakan?',
            action: 'Buka kembali',
            status: 'in_progress',
          ),
        ),
      ],
      _ => const [],
    };
  }

  List<_ActionSpec> _specs(BuildContext context) {
    // Status peminjaman diubah lewat halaman peminjaman.
    if (ticket.isLoan) return const [];
    if (ticket.isFacility) return _facilitySpecs(context);

    _ActionSpec primary(String label, VoidCallback onPressed) =>
        (label: label, onPressed: onPressed, primary: true, color: _accent);
    _ActionSpec secondary(String label, VoidCallback onPressed) =>
        (label: label, onPressed: onPressed, primary: false, color: _accent);

    if (isAssignedTask) {
      final isMine = ticket.assigneeIds.contains(controller.userId);
      return switch (ticket.status) {
        // Pengirim tidak menangani tiketnya sendiri.
        TicketStatus.open when _isMyRequest => const [],
        TicketStatus.open => [
          if (controller.colleaguesFor(ticket).isNotEmpty)
            secondary('Tunjuk rekan', () => _appoint(context)),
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
        // Tiket penuh: server menolak petugas tambahan.
        TicketStatus.active when _isMyRequest || !controller.hasRoom(ticket) =>
          const [],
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

    final staffMenu = IconButton.outlined(
      tooltip: 'Kelola work order',
      onPressed: () => _staffMenu(context),
      style: iconKeyButton(_accent),
      icon: const Icon(Icons.more_horiz_rounded, size: 20),
    );

    if (specs.isEmpty) {
      if (_hasStaffMenu) {
        return OutlinedButton.icon(
          onPressed: () => _staffMenu(context),
          style: secondaryButton(_accent),
          icon: const Icon(Icons.more_horiz_rounded, size: 19),
          label: const Text('Kelola work order'),
        );
      }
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
              if (_hasTicketMenu) ...[
                IconButton.outlined(
                  tooltip: 'Kelola tiket',
                  onPressed: () => _ticketMenu(context),
                  style: iconKeyButton(_accent),
                  icon: const Icon(Icons.more_horiz_rounded, size: 20),
                ),
                const SizedBox(width: 8),
              ],
            ] else if (_hasStaffMenu) ...[
              staffMenu,
              const SizedBox(width: 8),
            ],
            Expanded(child: _button(main)),
          ],
        ),
      ],
    );
  }
}

/// Riwayat tiket sebagai linimasa: terbaru di atas. Awalnya hanya aktivitas
/// terbaru yang tampil; judulnya diketuk untuk membuka sisanya.
class TicketHistory extends StatefulWidget {
  const TicketHistory({super.key, required this.events});

  final List<TicketEvent> events;

  @override
  State<TicketHistory> createState() => _TicketHistoryState();
}

class _TicketHistoryState extends State<TicketHistory> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final newestFirst = widget.events.reversed
        .take(_open ? widget.events.length : 1)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(still ? Duration.zero : AppMotion.overlayIn),
        const SizedBox(height: 4),
        // AnimatedSize tidak menerima durasi nol.
        if (still)
          _timeline(newestFirst)
        else
          AnimatedSize(
            duration: AppMotion.overlayIn,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _timeline(newestFirst),
          ),
      ],
    );
  }

  Widget _header(Duration duration) {
    final title = Semantics(
      header: true,
      child: Text('Riwayat tiket', style: AppText.section),
    );
    // Satu aktivitas saja: tidak ada yang bisa dibuka.
    if (widget.events.length < 2) {
      return Padding(padding: const EdgeInsets.only(bottom: 8), child: title);
    }
    return Semantics(
      button: true,
      expanded: _open,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const ValueKey('history-toggle'),
          borderRadius: BorderRadius.circular(AppRadius.field),
          onTap: () => setState(() => _open = !_open),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                Expanded(child: title),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: duration,
                  child: Icon(Icons.expand_more_rounded, color: muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _timeline(List<TicketEvent> newestFirst) {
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
                          color: index == 0 ? accentBlue : pageSurface,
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
                        Text.rich(
                          TextSpan(
                            text: '${event.actor}, ',
                            children: [
                              TextSpan(
                                text: formatTicketDate(event.at),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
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
                                side: BorderSide(color: ticketLine),
                              ),
                            ),
                            child: Text(event.note!, style: AppText.bodySmall),
                          ),
                        ],
                        if (event.photos.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (var i = 0; i < event.photos.length; i++)
                                SizedBox.square(
                                  dimension: 56,
                                  child: PhotoTile(
                                    attachments: event.photos,
                                    index: i,
                                  ),
                                ),
                            ],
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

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

/// Satu aksi: tombol utama, atau baris di lembar "Kelola".
typedef _ActionSpec = ({
  String label,
  IconData icon,
  String? note,
  VoidCallback onPressed,
  bool primary,
  Color color,
});

/// Bilah aksi di bawah detail tiket, selalu berbentuk [opsi][aksi utama].
/// Opsi membuka lembar "Kelola" berisi chat dan semua aksi lain; bila isinya
/// cuma satu (misalnya chat), tombolnya langsung menjalankan aksi itu; bila
/// tidak ada, aksi utama selebar layar. Hanya aksi yang tersedia di server
/// yang ditampilkan.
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

  _ActionSpec _item(
    String label,
    IconData icon,
    VoidCallback onPressed, {
    String? note,
    Color? color,
    bool primary = false,
  }) => (
    label: label,
    icon: icon,
    note: note,
    onPressed: onPressed,
    primary: primary,
    color: color ?? accentBlue,
  );

  List<_ActionSpec> _ticketItems(BuildContext context) => [
    if (controller.hasRoom(ticket))
      _item(
        'Tambah rekan',
        Icons.person_add_alt_outlined,
        () => _addColleague(context),
        note: 'Kerjakan tiket ini bersama rekan',
      ),
    _item(
      'Alihkan ke rekan',
      Icons.swap_horiz_rounded,
      () => _transfer(context),
      note: 'Serahkan tempat di tiket ini kepada rekan',
    ),
    _item(
      'Ubah prioritas',
      Icons.flag_outlined,
      () => _changePriority(context),
      note: 'Saat ini: ${ticket.urgency.label}',
    ),
    if (controller.removableStaff(ticket).isNotEmpty)
      _item(
        'Keluarkan petugas',
        Icons.person_remove_outlined,
        () => _removeStaff(context),
        note: 'Tanpa pengganti',
        color: danger,
      ),
  ];

  List<_ActionSpec> _staffItems(BuildContext context) => [
    if (ticket.facility != null)
      _item(
        'Ubah data work order',
        Icons.edit_outlined,
        () => _editJob(context),
      ),
    _item(
      'Formulir 007 / 008',
      Icons.description_outlined,
      () => pushPage(
        context,
        FacilityFormsPage(controller: controller, job: ticket),
      ),
      note: 'Laporan kerusakan dan permintaan barang/jasa',
    ),
    _item(
      'Unduh formulir 002 (PDF)',
      Icons.picture_as_pdf_outlined,
      () => downloadAndShare(
        context,
        () => controller.facilityJobPdf(ticket),
        name: downloadFileName(
          'Form 002',
          details: [ticket.number],
          extension: 'pdf',
        ),
        mimeType: 'application/pdf',
      ),
    ),
    _item(
      'Hapus work order',
      Icons.delete_outline_rounded,
      () => _confirmDelete(context),
      color: danger,
    ),
  ];

  String get _menuTitle =>
      ticket.isFacility ? 'Kelola work order' : 'Kelola tiket';

  Future<void> _menu(BuildContext context, List<_ActionSpec> items) async {
    final choice = await showSheet<_ActionSpec>(
      context,
      SheetFrame(
        title: 'Kelola ${ticket.number}',
        subtitle: ticket.title,
        highlight: ticket.number,
        children: [
          Builder(
            builder: (sheetContext) => Panel(
              children: [
                for (final item in items)
                  PanelRow(
                    icon: item.icon,
                    iconColor: item.color == danger ? danger : null,
                    title: item.label,
                    subtitle: item.note,
                    onTap: () => Navigator.pop(sheetContext, item),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (context.mounted) choice?.onPressed();
  }

  Future<void> _addColleague(BuildContext context) async {
    final added = await showSheet<String>(
      context,
      TicketAddColleagueSheet(controller: controller, ticket: ticket),
    );
    if (added == null || !context.mounted) return;
    showMessage(
      context,
      '$added ikut menangani ${ticket.number}.',
      highlight: ticket.number,
    );
  }

  Future<void> _transfer(BuildContext context) async {
    final wasMine = ticket.assigneeIds.contains(controller.userId);
    final receiver = await showSheet<String>(
      context,
      TicketTransferSheet(controller: controller, ticket: ticket),
    );
    if (receiver == null || !context.mounted) return;
    showMessage(
      context,
      'Tiket ${ticket.number} dialihkan ke $receiver.',
      highlight: ticket.number,
    );
    // Tempat saya sudah diserahkan: tiket bukan lagi tugas saya.
    final stillMine =
        controller
            .findTicket(ticket.key)
            ?.assigneeIds
            .contains(controller.userId) ??
        false;
    if (wasMine && !stillMine) Navigator.pop(context);
  }

  Future<void> _changePriority(BuildContext context) async {
    final urgency = await showSheet<Urgency>(
      context,
      TicketPrioritySheet(controller: controller, ticket: ticket),
    );
    if (urgency != null && context.mounted) {
      showMessage(context, 'Prioritas diubah: ${urgency.label}.');
    }
  }

  Future<void> _removeStaff(BuildContext context) async {
    final removed = await showSheet<String>(
      context,
      TicketRemoveStaffSheet(controller: controller, ticket: ticket),
    );
    if (removed == null || !context.mounted) return;
    showMessage(
      context,
      '$removed dikeluarkan dari ${ticket.number}.',
      highlight: ticket.number,
    );
  }

  /// Menyerahkan tiket Terbuka langsung kepada rekan. Tiketnya bukan
  /// antrean lagi, jadi halaman detail ditutup.
  Future<void> _appoint(BuildContext context) async {
    final name = await showSheet<String>(
      context,
      TicketAddColleagueSheet(controller: controller, ticket: ticket),
    );
    if (name == null || !context.mounted) return;
    showMessage(
      context,
      '$name ditunjuk menangani ${ticket.number}.',
      highlight: ticket.number,
    );
    Navigator.pop(context);
  }

  Future<void> _run(
    BuildContext context,
    Future<String?> Function() action,
  ) async {
    String? error;
    await ProcessingActions.run(context, () async => error = await action());
    if (error != null && context.mounted) showError(context, error!);
  }

  Future<void> _complete(BuildContext context) async {
    final note = await showSheet<String>(
      context,
      _CompleteSheet(accentBlue, ticket.number),
    );
    if (note != null && context.mounted) {
      await _run(context, () => controller.completeTicket(ticket, note));
    }
  }

  Future<void> _reopen(BuildContext context) async {
    final note = await askText(
      context,
      title: 'Buka kembali',
      label: 'Apa yang masih bermasalah?',
      number: ticket.number,
      action: 'Buka kembali',
      actionColor: accentBlue,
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
        highlight: ticket.number,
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
      showError(context, error!);
      return;
    }
    showMessage(
      context,
      'Work order ${ticket.number} dihapus.',
      highlight: ticket.number,
    );
    Navigator.pop(context);
  }

  Future<void> _editJob(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            FacilityJobEditPage(controller: controller, job: ticket),
      ),
    );
    if (saved == true && context.mounted) {
      showMessage(context, 'Perubahan disimpan.');
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showSheet<bool>(
      context,
      SheetFrame(
        title: 'Hapus ${ticket.number}?',
        highlight: ticket.number,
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

  List<_ActionSpec> _facilitySpecs(BuildContext context) {
    _ActionSpec primary(String label, IconData icon, VoidCallback onPressed) =>
        _item(label, icon, onPressed, primary: true);

    if (!isAssignedTask) {
      // Pelapor hanya bisa menarik laporan yang belum diambil.
      return ticket.status == TicketStatus.open
          ? [
              _item(
                'Tarik laporan',
                Icons.undo_rounded,
                () => _withdraw(context),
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
          Icons.pan_tool_alt_outlined,
          () => showSheet<bool>(
            context,
            FacilityTakeSheet(controller: controller, job: ticket),
          ),
        ),
      ],
      TicketStatus.active when handles => [
        _item(
          'Kirim progres',
          Icons.post_add_rounded,
          () => _facilityUpdate(
            context,
            title: 'Kirim progres',
            noteLabel: 'Apa yang sudah dikerjakan?',
            action: 'Kirim progres',
          ),
        ),
        primary(
          'Selesaikan',
          Icons.task_alt_rounded,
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
          Icons.replay_rounded,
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

    _ActionSpec primary(String label, IconData icon, VoidCallback onPressed) =>
        _item(label, icon, onPressed, primary: true);
    _ActionSpec reopen() =>
        primary('Buka kembali', Icons.replay_rounded, () => _reopen(context));

    if (isAssignedTask) {
      final isMine = ticket.assigneeIds.contains(controller.userId);
      return switch (ticket.status) {
        // Pengirim tidak menangani tiketnya sendiri.
        TicketStatus.open when _isMyRequest => const [],
        TicketStatus.open => [
          if (controller.colleaguesFor(ticket).isNotEmpty)
            _item(
              'Tunjuk rekan',
              Icons.person_add_alt_outlined,
              () => _appoint(context),
              note: 'Serahkan tiket ini langsung kepada rekan',
            ),
          primary(
            'Ambil tugas',
            Icons.pan_tool_alt_outlined,
            () => _run(context, () => controller.takeTicket(ticket)),
          ),
        ],
        TicketStatus.active when isMine => [
          _item(
            'Lepas tugas',
            Icons.logout_rounded,
            () => _run(context, () => controller.releaseTicket(ticket)),
            note: 'Keluar dari tiket ini',
          ),
          primary(
            'Selesaikan',
            Icons.task_alt_rounded,
            () => _complete(context),
          ),
        ],
        // Tiket penuh: server menolak petugas tambahan.
        TicketStatus.active when _isMyRequest || !controller.hasRoom(ticket) =>
          const [],
        TicketStatus.active => [
          primary(
            'Ikut menangani',
            Icons.group_add_outlined,
            () => _run(context, () => controller.takeTicket(ticket)),
          ),
        ],
        TicketStatus.done => [reopen()],
        _ => const [],
      };
    }
    return switch (ticket.status) {
      TicketStatus.done => [reopen()],
      _ => const [],
    };
  }

  @override
  Widget build(BuildContext context) {
    final specs = _specs(context);
    final main = specs.where((spec) => spec.primary).firstOrNull;
    final chat = _hasChat
        ? _item(
            isAssignedTask ? 'Chat dengan pengirim' : 'Chat dengan petugas',
            Icons.chat_bubble_outline_rounded,
            onChat,
          )
        : null;
    final options = [
      ?chat,
      ...specs.where((spec) => !spec.primary),
      if (_hasTicketMenu) ..._ticketItems(context),
      if (_hasStaffMenu) ..._staffItems(context),
    ];
    final single = options.length == 1 ? options.first : null;
    final tooltip = single == null
        ? _menuTitle
        : (single.icon == Icons.chat_bubble_outline_rounded
              ? 'Buka chat tiket'
              : single.label);
    void open() =>
        single == null ? _menu(context, options) : single.onPressed();

    // Tanpa aksi utama, opsinya menjadi satu tombol lebar.
    if (main == null) {
      if (options.isEmpty) return const SizedBox.shrink();
      return OutlinedButton.icon(
        onPressed: open,
        style: secondaryButton(single?.color ?? accentBlue),
        icon: Icon(single?.icon ?? Icons.more_horiz_rounded, size: 19),
        label: Text(single?.label ?? _menuTitle),
      );
    }
    return Row(
      children: [
        if (options.isNotEmpty) ...[
          IconButton.outlined(
            tooltip: tooltip,
            onPressed: open,
            style: iconKeyButton(single?.color),
            icon: Icon(single?.icon ?? Icons.more_horiz_rounded, size: 22),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: FilledButton(
            onPressed: main.onPressed,
            style: primaryButton(main.color),
            child: Text(main.label, textAlign: TextAlign.center),
          ),
        ),
      ],
    );
  }
}

/// Riwayat aktivitas tiket sebagai linimasa: paling lama di atas. Awalnya hanya
/// aktivitas terbaru yang tampil; judulnya diketuk untuk membuka sisanya.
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
    // Urut waktu: paling lama di atas. Saat tertutup hanya yang terbaru.
    final shown = _open ? widget.events : [widget.events.last];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(still ? Duration.zero : AppMotion.overlayIn),
        const SizedBox(height: 4),
        // AnimatedSize tidak menerima durasi nol.
        if (still)
          _timeline(shown)
        else
          AnimatedSize(
            duration: AppMotion.overlayIn,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _timeline(shown),
          ),
      ],
    );
  }

  Widget _header(Duration duration) {
    final title = Semantics(
      header: true,
      child: Text('Riwayat aktivitas', style: AppText.section),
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

  Widget _timeline(List<TicketEvent> events) {
    return Column(
      children: [
        for (final (index, event) in events.indexed)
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
                          color: index == events.length - 1
                              ? accentBlue
                              : pageSurface,
                          border: Border.all(
                            color: index == events.length - 1
                                ? accentBlue
                                : ruleStrong,
                            width: 2,
                          ),
                        ),
                      ),
                      if (index < events.length - 1)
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
                      bottom: index == events.length - 1 ? 0 : 16,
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
  const _CompleteSheet(this.accent, this.number);

  final Color accent;
  final String number;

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
    subtitle: 'Nomor ${widget.number}',
    highlight: widget.number,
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

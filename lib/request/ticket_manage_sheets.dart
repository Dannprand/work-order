import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'request_model.dart';
import 'staff_picker.dart';

/// Prioritas yang bisa dipilih untuk tiket. "Pengembangan" khusus work order.
const ticketPriorities = [
  Urgency.low,
  Urgency.normal,
  Urgency.high,
  Urgency.urgent,
];

/// Aksi yang menempel di bawah lembar, dengan pesan kesalahan di atasnya
/// supaya tetap terlihat saat daftar petugas panjang.
Widget _sheetAction(
  String label,
  VoidCallback? onPressed, {
  String? error,
  Color? color,
}) => Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    if (error != null) ...[
      Text(error, style: AppText.meta.copyWith(color: danger)),
      const SizedBox(height: 10),
    ],
    FilledButton(
      onPressed: onPressed,
      style: primaryButton(color),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  ],
);

/// Mengalihkan tempat di tiket kepada rekan. Super Admin bisa memilih
/// tempat siapa yang dialihkan. Mengembalikan nama penerima bila berhasil.
class TicketTransferSheet extends StatefulWidget {
  const TicketTransferSheet({
    super.key,
    required this.controller,
    required this.ticket,
  });

  final HelpdeskController controller;
  final HelpdeskTicket ticket;

  @override
  State<TicketTransferSheet> createState() => _TicketTransferSheetState();
}

class _TicketTransferSheetState extends State<TicketTransferSheet> {
  final _note = TextEditingController();
  late final List<StaffMember> _colleagues = widget.controller.colleaguesFor(
    widget.ticket,
  );
  late final bool _isMine = widget.ticket.assigneeIds.contains(
    widget.controller.userId,
  );

  /// Pilihan "tempat siapa" hanya untuk Super Admin, dan hanya bila ada
  /// lebih dari satu kemungkinan.
  late final bool _choosesFrom =
      widget.controller.isSuperAdmin &&
      !(_isMine && widget.ticket.assignedStaff.length <= 1) &&
      widget.ticket.assignedStaff.isNotEmpty;

  late StaffMember? _from = _isMine || widget.ticket.assignedStaff.isEmpty
      ? null
      : widget.ticket.assignedStaff.first;
  StaffMember? _to;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final to = _to;
    if (to == null) {
      setState(() => _error = 'Pilih rekan penerima.');
      return;
    }
    final note = _note.text.trim();
    String? error;
    await ProcessingActions.run(
      context,
      () async => error = await widget.controller.transferTicket(
        widget.ticket,
        to: to,
        from: _from,
        note: note.isEmpty ? null : note,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, to.name);
    } else {
      setState(() => _error = error);
    }
  }

  Widget _section(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(label, style: AppText.label),
  );

  @override
  Widget build(BuildContext context) {
    final userId = widget.controller.userId;
    return SheetFrame(
      title: 'Alihkan tiket',
      subtitle: _isMine
          ? 'Tempat Anda di ${widget.ticket.number} diserahkan kepada rekan.'
          : 'Tempat petugas di ${widget.ticket.number} diserahkan kepada '
                'rekan lain.',
      highlight: widget.ticket.number,
      surfaceKey: const ValueKey('ticket-transfer-sheet'),
      // Nama disebut di tombol, karena pilihan bisa tersembunyi oleh
      // pencarian.
      footer: _sheetAction(
        _to == null ? 'Alihkan tiket' : 'Alihkan ke ${_to!.name}',
        _colleagues.isEmpty ? null : _save,
        error: _error,
      ),
      children: [
        if (_choosesFrom) ...[
          _section('Tempat yang dialihkan'),
          StaffPicker(
            keyPrefix: 'transfer-from',
            people: widget.ticket.assignedStaff,
            selected:
                _from ??
                widget.ticket.assignedStaff
                    .where((person) => person.id == userId)
                    .firstOrNull,
            ownId: userId,
            onSelected: (person) => setState(() {
              _from = person;
              _error = null;
            }),
          ),
          const SizedBox(height: 16),
        ],
        _section('Alihkan ke'),
        if (_colleagues.isEmpty)
          Text(
            'Belum ada rekan di unit ini yang bisa menerima tiket.',
            style: AppText.meta,
          )
        else
          StaffPicker(
            keyPrefix: 'transfer-person',
            searchable: true,
            people: _colleagues,
            selected: _to,
            onSelected: (person) => setState(() {
              _to = person;
              _error = null;
            }),
          ),
        const SizedBox(height: 16),
        TextField(
          controller: _note,
          minLines: 2,
          maxLines: 4,
          style: AppText.field,
          textCapitalization: TextCapitalization.sentences,
          decoration: fieldStyle('Catatan untuk rekan (opsional)'),
        ),
      ],
    );
  }
}

/// Menunjuk rekan pada tiket Terbuka, atau menambahnya sebagai petugas
/// berikutnya. Mengembalikan nama rekan bila berhasil.
class TicketAddColleagueSheet extends StatefulWidget {
  const TicketAddColleagueSheet({
    super.key,
    required this.controller,
    required this.ticket,
  });

  final HelpdeskController controller;
  final HelpdeskTicket ticket;

  @override
  State<TicketAddColleagueSheet> createState() =>
      _TicketAddColleagueSheetState();
}

class _TicketAddColleagueSheetState extends State<TicketAddColleagueSheet> {
  late final List<StaffMember> _colleagues = widget.controller.colleaguesFor(
    widget.ticket,
  );
  late final bool _isOpen = widget.ticket.status == TicketStatus.open;
  StaffMember? _selected;
  String? _error;

  Future<void> _save() async {
    final colleague = _selected;
    if (colleague == null) {
      setState(() => _error = 'Pilih satu rekan.');
      return;
    }
    String? error;
    await ProcessingActions.run(
      context,
      () async => error = await widget.controller.addColleague(
        widget.ticket,
        colleague,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, colleague.name);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: _isOpen ? 'Tunjuk rekan' : 'Tambah rekan',
    subtitle: _isOpen
        ? 'Rekan langsung menangani ${widget.ticket.number}.'
        : 'Rekan ikut menangani ${widget.ticket.number}.',
    highlight: widget.ticket.number,
    footer: _sheetAction(
      switch ((_isOpen, _selected?.name)) {
        (true, null) => 'Tunjuk',
        (true, final name) => 'Tunjuk $name',
        (false, null) => 'Tambahkan',
        (false, final name) => 'Tambahkan $name',
      },
      _colleagues.isEmpty ? null : _save,
      error: _error,
    ),
    children: [
      if (_colleagues.isEmpty)
        Text('Belum ada rekan lain di unit ini.', style: AppText.meta)
      else
        StaffPicker(
          keyPrefix: 'add-person',
          searchable: true,
          people: _colleagues,
          selected: _selected,
          onSelected: (person) => setState(() {
            _selected = person;
            _error = null;
          }),
        ),
    ],
  );
}

/// Mengeluarkan satu petugas tanpa pengganti (Super Admin). Mengembalikan
/// nama petugas bila berhasil.
class TicketRemoveStaffSheet extends StatefulWidget {
  const TicketRemoveStaffSheet({
    super.key,
    required this.controller,
    required this.ticket,
  });

  final HelpdeskController controller;
  final HelpdeskTicket ticket;

  @override
  State<TicketRemoveStaffSheet> createState() => _TicketRemoveStaffSheetState();
}

class _TicketRemoveStaffSheetState extends State<TicketRemoveStaffSheet> {
  late final List<StaffMember> _people = widget.controller.removableStaff(
    widget.ticket,
  );
  late StaffMember? _selected = _people.length == 1 ? _people.first : null;
  String? _error;

  Future<void> _save() async {
    final person = _selected;
    if (person == null) {
      setState(() => _error = 'Pilih satu petugas.');
      return;
    }
    String? error;
    await ProcessingActions.run(
      context,
      () async =>
          error = await widget.controller.removeStaff(widget.ticket, person),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, person.name);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Keluarkan petugas',
    subtitle: widget.ticket.assigneeIds.length == 1
        ? 'Tidak ada petugas lain, jadi ${widget.ticket.number} kembali '
              'Terbuka.'
        : 'Petugas lain tetap menangani ${widget.ticket.number}.',
    highlight: widget.ticket.number,
    footer: _sheetAction('Keluarkan', _save, error: _error, color: danger),
    children: [
      StaffPicker(
        keyPrefix: 'remove-person',
        people: _people,
        selected: _selected,
        onSelected: (person) => setState(() {
          _selected = person;
          _error = null;
        }),
      ),
    ],
  );
}

/// Mengubah prioritas tiket. Mengembalikan prioritas baru bila berhasil.
class TicketPrioritySheet extends StatefulWidget {
  const TicketPrioritySheet({
    super.key,
    required this.controller,
    required this.ticket,
  });

  final HelpdeskController controller;
  final HelpdeskTicket ticket;

  @override
  State<TicketPrioritySheet> createState() => _TicketPrioritySheetState();
}

class _TicketPrioritySheetState extends State<TicketPrioritySheet> {
  late Urgency _value = widget.ticket.urgency;
  String? _error;

  Future<void> _save() async {
    if (_value == widget.ticket.urgency) {
      Navigator.pop(context);
      return;
    }
    String? error;
    await ProcessingActions.run(
      context,
      () async => error = await widget.controller.setTicketPriority(
        widget.ticket,
        _value,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, _value);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: 'Ubah prioritas',
    subtitle:
        'Nomor ${widget.ticket.number}. '
        'Saat ini: ${widget.ticket.urgency.label}.',
    highlight: widget.ticket.number,
    surfaceKey: const ValueKey('ticket-priority-sheet'),
    children: [
      AppDropdownField<Urgency>(
        key: const ValueKey('priority-field'),
        label: 'Prioritas',
        items: ticketPriorities,
        initialValue: _value,
        itemLabel: (urgency) => urgency.label,
        onChanged: (urgency) => setState(() {
          _value = urgency ?? _value;
          _error = null;
        }),
      ),
      if (_error != null) ...[
        const SizedBox(height: 10),
        Text(_error!, style: AppText.meta.copyWith(color: danger)),
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _save,
        style: primaryButton(),
        child: const Text('Simpan prioritas'),
      ),
    ],
  );
}

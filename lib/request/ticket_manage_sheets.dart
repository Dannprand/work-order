import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'request_model.dart';

/// Prioritas yang bisa dipilih untuk tiket. "Pengembangan" khusus work order.
const ticketPriorities = [
  Urgency.low,
  Urgency.normal,
  Urgency.high,
  Urgency.urgent,
];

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

  Widget _choices(
    List<StaffMember> people,
    StaffMember? selected,
    ValueChanged<StaffMember> onSelected, {
    String Function(StaffMember)? labelOf,
  }) => Wrap(
    spacing: 8,
    runSpacing: 0,
    children: [
      for (final person in people)
        FilterChoiceChip(
          key: ValueKey('transfer-person-${person.id}'),
          label: labelOf?.call(person) ?? person.name,
          selected: selected?.id == person.id,
          onSelected: () => setState(() {
            onSelected(person);
            _error = null;
          }),
        ),
    ],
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
      surfaceKey: const ValueKey('ticket-transfer-sheet'),
      children: [
        if (_choosesFrom) ...[
          _section('Tempat yang dialihkan'),
          _choices(
            widget.ticket.assignedStaff,
            _from ??
                widget.ticket.assignedStaff
                    .where((person) => person.id == userId)
                    .firstOrNull,
            (person) => _from = person,
            labelOf: (person) =>
                person.id == userId ? '${person.name} (saya)' : person.name,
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
          _choices(_colleagues, _to, (person) => _to = person),
        const SizedBox(height: 16),
        TextField(
          controller: _note,
          minLines: 2,
          maxLines: 4,
          style: AppText.field,
          textCapitalization: TextCapitalization.sentences,
          decoration: fieldStyle('Catatan untuk rekan (opsional)'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: AppText.meta.copyWith(color: danger)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _colleagues.isEmpty ? null : _save,
          style: primaryButton(),
          child: const Text('Alihkan tiket'),
        ),
      ],
    );
  }
}

/// Menambah rekan sebagai petugas kedua dan seterusnya. Mengembalikan nama
/// rekan bila berhasil.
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
    title: 'Tambah rekan',
    subtitle: 'Rekan ikut menangani ${widget.ticket.number}.',
    children: [
      if (_colleagues.isEmpty)
        Text('Belum ada rekan lain di unit ini.', style: AppText.meta)
      else
        Wrap(
          spacing: 8,
          children: [
            for (final person in _colleagues)
              FilterChoiceChip(
                key: ValueKey('add-person-${person.id}'),
                label: person.name,
                selected: _selected?.id == person.id,
                onSelected: () => setState(() {
                  _selected = person;
                  _error = null;
                }),
              ),
          ],
        ),
      if (_error != null) ...[
        const SizedBox(height: 10),
        Text(_error!, style: AppText.meta.copyWith(color: danger)),
      ],
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _colleagues.isEmpty ? null : _save,
        style: primaryButton(),
        child: const Text('Tambahkan'),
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
    subtitle: 'Saat ini: ${widget.ticket.urgency.label}',
    surfaceKey: const ValueKey('ticket-priority-sheet'),
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 0,
        children: [
          for (final urgency in ticketPriorities)
            FilterChoiceChip(
              key: ValueKey('priority-${urgency.name}'),
              label: urgency.label,
              selected: _value == urgency,
              onSelected: () => setState(() {
                _value = urgency;
                _error = null;
              }),
            ),
        ],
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

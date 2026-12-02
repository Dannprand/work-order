import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import 'ticket_model.dart';
import 'ticket_summary.dart';
import 'ticket_widgets.dart';

class TicketPage extends StatelessWidget {
  const TicketPage({
    super.key,
    required this.controller,
    required this.onNavigate,
    this.initialFilter,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;
  final TicketStatus? initialFilter;

  @override
  Widget build(BuildContext context) => _TicketListPage(
    controller: controller,
    onNavigate: onNavigate,
    initialFilter: initialFilter,
  );
}

class _TicketListPage extends StatefulWidget {
  const _TicketListPage({
    required this.controller,
    required this.onNavigate,
    this.initialFilter,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;
  final TicketStatus? initialFilter;

  @override
  State<_TicketListPage> createState() => _TicketListPageState();
}

class _TicketListPageState extends State<_TicketListPage> {
  late TicketStatus? _filter = widget.initialFilter;

  Future<void> _createRequest() async {
    final request = await showCreateRequestDialog(context);
    if (!mounted || request == null) return;
    widget.controller.addRequest(request);
    setState(() => _filter = null);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, child) => HelpdeskPageFrame(
      title: 'Tiket Saya',
      selectedTab: 1,
      controller: widget.controller,
      onNavigate: widget.onNavigate,
      onCreateTicket: _createRequest,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 16),
        children: [
          const _TicketPurposeBanner(),
          const SizedBox(height: 10),
          TicketSummary(
            total: widget.controller.requests.length,
            counts: widget.controller.requestCounts,
            label: 'Total tiket',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final status in [null, ...TicketStatus.values])
                ChoiceChip(
                  showCheckmark: false,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (status != null) ...[
                        Icon(Icons.circle, size: 6, color: status.color),
                        const SizedBox(width: 4),
                      ],
                      Flexible(child: Text(status?.label ?? 'Semua')),
                    ],
                  ),
                  selected: _filter == status,
                  onSelected: (_) => setState(() => _filter = status),
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xffbdd8f5),
                  side: BorderSide(
                    color: _filter == status
                        ? const Color(0xff5793d1)
                        : ticketLine,
                  ),
                  shape: const StadiumBorder(),
                  labelStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (final ticket in widget.controller.requests)
            if (_filter == null || ticket.status == _filter)
              TicketRow(ticket: ticket, showDetails: true),
          if (!widget.controller.requests.any(
            (ticket) => _filter == null || ticket.status == _filter,
          ))
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Belum ada tiket.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: muted),
              ),
            ),
        ],
      ),
    ),
  );
}

class _TicketPurposeBanner extends StatelessWidget {
  const _TicketPurposeBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xff2f70b6),
      borderRadius: BorderRadius.circular(16),
    ),
    child: const Row(
      children: [
        Icon(Icons.outbox_rounded, color: Colors.white, size: 21),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TIKET SAYA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
              Text(
                'Tiket yang saya ajukan ke petugas lain',
                style: TextStyle(color: Colors.white, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<TicketRequest?> showCreateRequestDialog(BuildContext context) async {
  final formKey = GlobalKey<FormState>();
  const departments = [
    'Teknologi Informasi',
    'Teknik & Fasilitas',
    'Administrasi',
    'Keuangan',
  ];
  var department = departments.first;
  var title = '';
  var assignee = '';

  return showDialog<TicketRequest>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        scrollable: true,
        titlePadding: const EdgeInsets.fromLTRB(20, 12, 12, 6),
        contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        title: Row(
          children: [
            const Expanded(
              child: Text(
                'Tiket baru',
                style: TextStyle(
                  fontSize: 17,
                  color: ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Tutup',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, size: 20, color: muted),
            ),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            children: [
              TextFormField(
                autofocus: true,
                maxLength: 120,
                style: const TextStyle(fontSize: 13, color: ink),
                decoration: _requestInputDecoration('Tugas yang diminta'),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Isi tugas yang diminta.'
                    : null,
                onSaved: (value) => title = value?.trim() ?? '',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: department,
                isExpanded: true,
                decoration: _requestInputDecoration('Departemen tujuan'),
                items: [
                  for (final item in departments)
                    DropdownMenuItem(value: item, child: Text(item)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => department = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                maxLength: 80,
                style: const TextStyle(fontSize: 13, color: ink),
                decoration: _requestInputDecoration('Petugas yang dituju'),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Isi nama petugas.'
                    : null,
                onSaved: (value) => assignee = value?.trim() ?? '',
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              Navigator.pop(context, (
                title: title,
                department: department,
                assignee: assignee,
              ));
            },
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: ink,
              side: const BorderSide(color: ticketLine),
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text('Kirim tiket'),
          ),
        ],
      ),
    ),
  );
}

InputDecoration _requestInputDecoration(String label) => InputDecoration(
  labelText: label,
  counterText: '',
  labelStyle: const TextStyle(fontSize: 12, color: muted),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: ticketLine),
  ),
);

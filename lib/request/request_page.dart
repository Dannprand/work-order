import 'package:flutter/material.dart';

import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import 'request_detail_page.dart';
import 'request_model.dart';
import 'request_summary.dart';
import 'request_widgets.dart';

enum RequestPageMode { created, assigned }

class RequestPage extends StatelessWidget {
  const RequestPage({
    super.key,
    required this.controller,
    required this.onNavigate,
    required this.mode,
    this.initialFilter,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;
  final RequestPageMode mode;
  final TicketStatus? initialFilter;

  @override
  Widget build(BuildContext context) => _RequestListPage(
    controller: controller,
    onNavigate: onNavigate,
    mode: mode,
    initialFilter: initialFilter,
  );
}

class _RequestListPage extends StatefulWidget {
  const _RequestListPage({
    required this.controller,
    required this.onNavigate,
    required this.mode,
    this.initialFilter,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;
  final RequestPageMode mode;
  final TicketStatus? initialFilter;

  @override
  State<_RequestListPage> createState() => _RequestListPageState();
}

class _RequestListPageState extends State<_RequestListPage> {
  late TicketStatus? _filter = widget.initialFilter;

  bool get _isAssigned => widget.mode == RequestPageMode.assigned;

  List<HelpdeskTicket> get _tickets => _isAssigned
      ? widget.controller.assignedTickets
      : widget.controller.requests;

  Map<TicketStatus, int> get _counts => _isAssigned
      ? widget.controller.assignedCounts
      : widget.controller.requestCounts;

  Future<void> _createRequest() async {
    final request = await showCreateRequestDialog(context);
    if (!mounted || request == null) return;
    widget.controller.addRequest(request);
    setState(() => _filter = null);
  }

  void _openTicket(HelpdeskTicket ticket) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            RequestDetailPage(ticket: ticket, isAssignedTask: _isAssigned),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, child) {
      final visibleTickets = _tickets.where(
        (ticket) => _filter == null || ticket.status == _filter,
      );
      return HelpdeskPageFrame(
        title: _isAssigned ? 'Tugas Saya' : 'Tiket Saya',
        selectedTab: _isAssigned ? 2 : 1,
        controller: widget.controller,
        onNavigate: widget.onNavigate,
        onCreateTicket: _isAssigned ? null : _createRequest,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 16),
          children: [
            _RequestBanner(isAssigned: _isAssigned),
            const SizedBox(height: 10),
            RequestSummary(
              total: _tickets.length,
              counts: _counts,
              label: _isAssigned ? 'Total tugas' : 'Total tiket',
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
                    selectedColor: _isAssigned
                        ? const Color(0xffd5e8ff)
                        : const Color(0xffbdd8f5),
                    side: BorderSide(
                      color: _filter == status
                          ? _isAssigned
                                ? const Color(0xff8eb8ea)
                                : const Color(0xff5793d1)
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
            for (final ticket in visibleTickets)
              RequestRow(
                ticket: ticket,
                showDetails: true,
                assignedView: _isAssigned,
                onTap: () => _openTicket(ticket),
              ),
            if (visibleTickets.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  _isAssigned
                      ? 'Belum ada tugas untuk Anda.'
                      : 'Belum ada tiket.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _RequestBanner extends StatelessWidget {
  const _RequestBanner({required this.isAssigned});

  final bool isAssigned;

  @override
  Widget build(BuildContext context) {
    final background = isAssigned
        ? const Color(0xff103469)
        : const Color(0xff2f70b6);
    final heading = isAssigned ? 'TUGAS UNTUK SAYA' : 'TIKET SAYA';
    final description = isAssigned
        ? 'Tiket dari departemen lain yang perlu saya kerjakan'
        : 'Tiket yang saya ajukan ke petugas lain';
    final icon = isAssigned
        ? Icons.assignment_turned_in_rounded
        : Icons.outbox_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  heading,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  description,
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
  var description = '';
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
              TextFormField(
                minLines: 3,
                maxLines: 5,
                maxLength: 500,
                style: const TextStyle(fontSize: 13, color: ink),
                decoration: _requestInputDecoration('Deskripsi keluhan'),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Jelaskan keluhan atau kebutuhan tiket.'
                    : null,
                onSaved: (value) => description = value?.trim() ?? '',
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
                description: description,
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

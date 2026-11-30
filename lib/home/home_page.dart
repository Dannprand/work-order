import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../shared/branding.dart';
import 'notifications_page.dart';
import 'profile_page.dart';

const _ink = Color(0xff152c4a);
const _muted = Color(0xff4c6380);
const _line = Color(0xffdeebf8);
const _pageInset = 22.0;
const _surface = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: _line)),
);

enum _Status {
  open('Terbuka', Icons.inbox_outlined, Color(0xff1654b4), Color(0xffe8f2ff)),
  active(
    'Diproses',
    Icons.schedule_rounded,
    Color(0xff885517),
    Color(0xfffff2da),
  ),
  done('Selesai', Icons.check_rounded, Color(0xff166455), Color(0xffdff5ed));

  const _Status(this.label, this.icon, this.color, this.tint);

  final String label;
  final IconData icon;
  final Color color;
  final Color tint;
}

typedef _Ticket = ({String title, _Status status, int id});

const _samples = <_Ticket>[
  (id: 3, title: 'Printer administrasi offline', status: _Status.active),
  (id: 2, title: 'Pemeriksaan AC ruang tunggu', status: _Status.open),
  (id: 1, title: 'Penggantian keyboard', status: _Status.done),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.email, required this.onSignOut});

  final String email;
  final VoidCallback onSignOut;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  _Status? _filter;
  bool _isNavigating = false;
  late final _profile = <ProfileAttribute, String>{
    ProfileAttribute.name: 'Staf Helpdesk',
    ProfileAttribute.email: widget.email,
  };
  final _tickets = [..._samples];
  final _notifications = ValueNotifier<List<HelpdeskNotification>>([
    (
      id: 3,
      title: 'Tiket sedang diproses',
      description: _ticketDescription(_samples[0]),
      read: false,
    ),
    (
      id: 1,
      title: 'Tiket selesai',
      description: _ticketDescription(_samples[2]),
      read: false,
    ),
  ]);

  @override
  void dispose() {
    _notifications.dispose();
    super.dispose();
  }

  Future<void> _withNavigationLoading(VoidCallback open) async {
    if (_isNavigating) return;
    setState(() => _isNavigating = true);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    setState(() => _isNavigating = false);
    open();
  }

  Future<void> _navigate(
    int destination, {
    _Status? filter,
    bool setFilter = false,
  }) async {
    if (_isNavigating) return;
    if (destination == _tab) {
      if (setFilter) setState(() => _filter = filter);
      return;
    }

    await _withNavigationLoading(() {
      setState(() {
        _tab = destination;
        if (setFilter) _filter = filter;
      });
    });
  }

  Future<void> _openNotifications() => _withNavigationLoading(() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NotificationsPage(
          notifications: _notifications,
          onRead: (id) => _notifications.value = [
            for (final item in _notifications.value)
              if (id == null || item.id == id)
                (
                  id: item.id,
                  title: item.title,
                  description: item.description,
                  read: true,
                )
              else
                item,
          ],
        ),
      ),
    );
  });

  Future<void> _createTicket() async {
    String title = '';
    final key = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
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
                  color: _ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Tutup',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, size: 20, color: _muted),
            ),
          ],
        ),
        content: Form(
          key: key,
          child: TextFormField(
            autofocus: true,
            maxLength: 120,
            style: const TextStyle(fontSize: 13, color: _ink),
            decoration: InputDecoration(
              labelText: 'Ringkasan',
              counterText: '',
              labelStyle: const TextStyle(fontSize: 12, color: _muted),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: _line),
              ),
            ),
            validator: (value) =>
                (value?.trim().isEmpty ?? true) ? 'Isi ringkasan.' : null,
            onChanged: (value) => title = value.trim(),
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(context, title);
            },
            style: _ticketButtonStyle(context),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;

    final ticket = (
      id: _tickets.first.id + 1,
      title: result,
      status: _Status.open,
    );
    setState(() => _tickets.insert(0, ticket));
    _notifications.value = [
      (
        id: ticket.id,
        title: 'Tiket berhasil dibuat',
        description: _ticketDescription(ticket),
        read: false,
      ),
      ..._notifications.value,
    ];
    await _navigate(1, setFilter: true);
  }

  @override
  Widget build(BuildContext context) {
    final counts = {for (final status in _Status.values) status: 0};
    for (final ticket in _tickets) {
      counts.update(ticket.status, (count) => count + 1);
    }

    final content = switch (_tab) {
      0 => _dashboard(counts),
      1 => _ticketList(counts),
      _ => [
        ProfilePage(
          attributes: _profile,
          onUpdate: (attribute, value) =>
              setState(() => _profile[attribute] = value),
          onSignOut: widget.onSignOut,
        ),
      ],
    };

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(decoration: helpdeskBackground),
          ExcludeSemantics(
            excluding: _isNavigating,
            child: ExcludeFocus(
              excluding: _isNavigating,
              child: SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      children: [
                        _Header(
                          title: const [
                            'Beranda',
                            'Tiket saya',
                            'Profil',
                          ][_tab],
                          action: ValueListenableBuilder(
                            valueListenable: _notifications,
                            builder: (context, items, child) {
                              final unread = items
                                  .where((item) => !item.read)
                                  .length;
                              return IconButton.filled(
                                tooltip: 'Notifikasi',
                                onPressed: _openNotifications,
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: blue,
                                ),
                                icon: Badge.count(
                                  count: unread,
                                  isLabelVisible: unread > 0,
                                  child: const Icon(
                                    Icons.notifications_none_rounded,
                                    size: 22,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Expanded(
                          child: ListView(
                            key: ValueKey(_tab),
                            padding: const EdgeInsets.fromLTRB(
                              _pageInset,
                              8,
                              _pageInset,
                              16,
                            ),
                            children: content,
                          ),
                        ),
                        if (_tab != 2)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: _pageInset,
                              bottom: 6,
                            ),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: _createTicket,
                                style: _ticketButtonStyle(context),
                                icon: const Icon(Icons.add_rounded, size: 17),
                                label: const Text('Buat tiket'),
                              ),
                            ),
                          ),
                        _navigationBar(context),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_isNavigating)
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: const AbsorbPointer(
                child: ColoredBox(
                  color: Color(0x447cb6f3),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: blue,
                        semanticsLabel: 'Memuat halaman',
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _dashboard(Map<_Status, int> counts) => [
    _Overview(total: _tickets.length, completed: counts[_Status.done]!),
    const SizedBox(height: 12),
    Row(
      children: [
        for (final status in [_Status.open, _Status.active]) ...[
          if (status == _Status.active) const SizedBox(width: 10),
          Expanded(
            child: _StatusTile(
              status: status,
              count: counts[status]!,
              onTap: () => _navigate(1, filter: status, setFilter: true),
            ),
          ),
        ],
      ],
    ),
    const SizedBox(height: 14),
    Row(
      children: [
        const Expanded(
          child: Text(
            'Tiket terbaru',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: () => _navigate(1, setFilter: true),
          icon: const Icon(Icons.arrow_forward_rounded, size: 14),
          iconAlignment: IconAlignment.end,
          label: const Text('Lihat semua', style: TextStyle(fontSize: 11)),
        ),
      ],
    ),
    DecoratedBox(
      decoration: _surface,
      child: Column(
        children: [
          for (final (index, ticket) in _tickets.take(3).indexed) ...[
            if (index > 0)
              const Divider(height: 1, indent: 55, endIndent: 12, color: _line),
            _TicketRow(ticket: ticket, grouped: true),
          ],
        ],
      ),
    ),
  ];

  List<Widget> _ticketList(Map<_Status, int> counts) {
    final visible = _tickets.where(
      (ticket) => _filter == null || ticket.status == _filter,
    );
    return [
      _TicketSummary(total: _tickets.length, counts: counts),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        children: [
          for (final status in [null, ..._Status.values])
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
              selectedColor: const Color(0xffd9ebff),
              side: BorderSide(
                color: _filter == status ? const Color(0xffadcff7) : _line,
              ),
              shape: const StadiumBorder(),
              labelStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
        ],
      ),
      const SizedBox(height: 6),
      if (visible.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Text(
            'Belum ada tiket.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: _muted),
          ),
        ),
      ...visible.map((ticket) => _TicketRow(ticket: ticket)),
    ];
  }

  Widget _navigationBar(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(_pageInset, 0, _pageInset, 8),
    child: Material(
      color: Colors.white,
      elevation: 4,
      shadowColor: const Color(0x223d6b9e),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => Theme.of(context).textTheme.labelSmall?.copyWith(
              color: states.contains(WidgetState.selected) ? blue : _muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        child: NavigationBar(
          height: 62,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xffdceeff),
          indicatorShape: const CircleBorder(),
          selectedIndex: _tab,
          onDestinationSelected: _navigate,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, size: 20),
              selectedIcon: Icon(Icons.home_rounded, color: blue, size: 20),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.confirmation_number_outlined, size: 20),
              selectedIcon: Icon(
                Icons.confirmation_number_rounded,
                color: blue,
                size: 20,
              ),
              label: 'Tiket',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded, size: 20),
              selectedIcon: Icon(Icons.person_rounded, color: blue, size: 20),
              label: 'Profil',
            ),
          ],
        ),
      ),
    ),
  );
}

String _ticketDescription(_Ticket ticket) =>
    'WO-${ticket.id.toString().padLeft(4, '0')} · ${ticket.title}';

ButtonStyle _ticketButtonStyle(BuildContext context) =>
    OutlinedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      side: const BorderSide(color: _line),
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      textStyle: Theme.of(context).textTheme.labelMedium,
    );

class _Header extends StatelessWidget {
  const _Header({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(_pageInset, 20, _pageInset, 14),
    child: Row(
      children: [
        const AppLogo(size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ciputra Hospital',
                style: TextStyle(color: _muted, fontSize: 10),
              ),
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 19,
                  height: 1.16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        ?action,
      ],
    ),
  );
}

class _Overview extends StatelessWidget {
  const _Overview({required this.total, required this.completed});

  final int total;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : completed / total;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      decoration: _surface.copyWith(borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.confirmation_number_outlined,
                      size: 15,
                      color: blue,
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Tiket aktif',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  '${total - completed}',
                  style: const TextStyle(
                    fontSize: 32,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'dari $total tiket',
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Column(
              children: [
                SizedBox.square(
                  dimension: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 5,
                        strokeCap: StrokeCap.round,
                        backgroundColor: const Color(0xffdce9fb),
                        color: blue,
                        semanticsLabel: 'Tiket selesai',
                      ),
                      Center(
                        child: Text(
                          '${(progress * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Selesai',
                  style: TextStyle(fontSize: 10, color: _muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.status,
    required this.count,
    required this.onTap,
  });

  final _Status status;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(18)),
      side: BorderSide(color: _line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StatusIcon(status: status),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 17,
                  color: _muted,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 22,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              status.label,
              style: const TextStyle(fontSize: 11, color: _muted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TicketSummary extends StatelessWidget {
  const _TicketSummary({required this.total, required this.counts});

  final int total;
  final Map<_Status, int> counts;

  @override
  Widget build(BuildContext context) => Container(
    decoration: _surface,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Total tiket',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
            ),
            Text(
              '$total',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          label: [
            for (final status in _Status.values)
              '${counts[status]} tiket ${status.label.toLowerCase()}',
          ].join(', '),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 3,
                children: [
                  for (final status in _Status.values)
                    if (counts[status]! > 0)
                      Expanded(
                        flex: counts[status]!,
                        child: ColoredBox(color: status.color),
                      ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status});

  final _Status status;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 32,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: status.tint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(status.icon, size: 17, color: status.color),
    ),
  );
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({required this.ticket, this.grouped = false});

  final _Ticket ticket;
  final bool grouped;

  @override
  Widget build(BuildContext context) => Container(
    margin: grouped ? EdgeInsets.zero : const EdgeInsets.only(bottom: 7),
    padding: grouped ? const EdgeInsets.all(12) : const EdgeInsets.all(10),
    decoration: grouped ? null : _surface,
    child: Row(
      children: [
        _StatusIcon(status: ticket.status),
        const SizedBox(width: 9),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ticket.title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              Text(
                'WO-${ticket.id.toString().padLeft(4, '0')}',
                style: const TextStyle(fontSize: 10, color: _muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ticket.status.tint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                ticket.status.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: ticket.status.color,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

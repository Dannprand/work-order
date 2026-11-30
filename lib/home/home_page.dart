import 'package:flutter/material.dart';

import '../shared/branding.dart';

typedef Ticket = ({String title, String status, int id});
const samples = <Ticket>[
  (id: 3, title: 'Printer administrasi offline', status: 'Diproses'),
  (id: 2, title: 'Pemeriksaan AC ruang tunggu', status: 'Terbuka'),
  (id: 1, title: 'Penggantian keyboard', status: 'Selesai'),
];

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.email, required this.onSignOut});

  final String email;
  final VoidCallback onSignOut;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  String filter = 'Semua';
  final tickets = [...samples];
  static const tabs = ['Beranda', 'Tiket', 'Profil'];

  Future<void> createTicket() async {
    String title = '';
    final key = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buat tiket'),
        content: Form(
          key: key,
          child: TextFormField(
            autofocus: true,
            maxLength: 120,
            decoration: const InputDecoration(labelText: 'Ringkasan kendala'),
            validator: (s) =>
                s == null || s.trim().isEmpty ? 'Isi ringkasan kendala.' : null,
            onChanged: (s) => title = s.trim(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(ctx, title);
            },
            child: const Text('Buat tiket'),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      tickets.insert(0, (
        id: tickets.first.id + 1,
        title: result,
        status: 'Terbuka',
      ));
      tab = 1;
      filter = 'Semua';
    });
  }

  Widget ticketRow(Ticket t) => Card(
    color: Colors.white,
    elevation: 0,
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: mist,
        child: Icon(Icons.confirmation_number_outlined, color: blue),
      ),
      title: Text(t.title),
      subtitle: Text('WO-${t.id.toString().padLeft(4, '0')}  ·  ${t.status}'),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final content = switch (tab) {
      0 => [
        brandBanner(
          'Beranda',
          '${tickets.where((t) => t.status != 'Selesai').length} tiket aktif dalam pemantauan',
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: createTicket,
          icon: const Icon(Icons.add),
          label: const Text('Buat tiket'),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Tiket terbaru',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => setState(() => tab = 1),
              child: const Text('Lihat semua'),
            ),
          ],
        ),
        ...tickets.take(3).map(ticketRow),
      ],
      1 => [
        pageHeading('Tiket saya'),
        const SizedBox(height: 16),
        Wrap(
          spacing: 6,
          children: [
            for (final s in ['Semua', 'Terbuka', 'Diproses', 'Selesai'])
              ChoiceChip(
                label: Text(s),
                selected: filter == s,
                onSelected: (_) => setState(() => filter = s),
              ),
          ],
        ),
        const SizedBox(height: 12),
        ...tickets
            .where((t) => filter == 'Semua' || t.status == filter)
            .map(ticketRow),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: createTicket,
          icon: const Icon(Icons.add),
          label: const Text('Buat tiket'),
        ),
      ],
      _ => [
        brandBanner('Profil', 'Akun staf rumah sakit'),
        const SizedBox(height: 18),
        Card(
          child: ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Email akun'),
            subtitle: Text(widget.email),
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton(
          onPressed: widget.onSignOut,
          child: const Text('Keluar'),
        ),
      ],
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: ListView(
              key: ValueKey(tab),
              padding: const EdgeInsets.all(22),
              children: content,
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          for (final (i, icon) in [
            Icons.home_outlined,
            Icons.confirmation_number_outlined,
            Icons.person_outline,
          ].indexed)
            NavigationDestination(icon: Icon(icon), label: tabs[i]),
        ],
      ),
    );
  }
}

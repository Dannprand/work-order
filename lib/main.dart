import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

const navy = Color(0xff103469);
const blue = Color(0xff135dca);
const mist = Color(0xffeff5fb);
const whiteMark = 'assets/images/helpdesk-white.png';

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Ciputra Hospital Helpdesk',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
      scaffoldBackgroundColor: mist,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    home: const Desk(),
  );
}

typedef Ticket = ({String title, String status, int id});
const samples = <Ticket>[
  (id: 3, title: 'Printer administrasi offline', status: 'Diproses'),
  (id: 2, title: 'Pemeriksaan AC ruang tunggu', status: 'Terbuka'),
  (id: 1, title: 'Penggantian keyboard', status: 'Selesai'),
];

class Desk extends StatefulWidget {
  const Desk({super.key});
  @override
  State<Desk> createState() => _DeskState();
}

class _DeskState extends State<Desk> {
  final email = TextEditingController();
  final password = TextEditingController();
  final form = GlobalKey<FormState>();
  bool inside = false, hidden = true;
  int tab = 0;
  String user = '', filter = 'Semua';
  final tickets = [...samples];
  static const tabs = ['Beranda', 'Tiket', 'Profil'];
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void enter(String address) {
    FocusManager.instance.primaryFocus?.unfocus();
    password.clear();
    setState(() {
      user = address;
      inside = true;
    });
  }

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

  Widget heading(String s) => Text(
    s,
    style: const TextStyle(
      fontSize: 30,
      height: 1.15,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.2,
      color: navy,
    ),
  );
  Widget hero(String title, String subtitle) => Container(
    padding: const EdgeInsets.all(26),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff124397), Color(0xff237de1), Color(0xff40b8de)],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Image.asset(whiteMark, width: 38),
            const SizedBox(width: 10),
            const Text(
              'Ciputra Hospital',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 34),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 34,
            fontWeight: FontWeight.bold,
            letterSpacing: -1.3,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.white, height: 1.5),
        ),
      ],
    ),
  );

  List<Widget> login() => [
    hero('Helpdesk', 'Pusat layanan work order internal'),
    const SizedBox(height: 32),
    heading('Masuk'),
    const SizedBox(height: 16),
    Form(
      key: form,
      child: Column(
        children: [
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email kerja',
              prefixIcon: Icon(Icons.alternate_email),
            ),
            validator: (s) =>
                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s?.trim() ?? '')
                ? null
                : 'Masukkan alamat email yang valid.',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: password,
            obscureText: hidden,
            decoration: InputDecoration(
              labelText: 'Kata sandi demo',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: hidden
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                icon: Icon(
                  hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => hidden = !hidden),
              ),
            ),
            validator: (s) =>
                s == null || s.isEmpty ? 'Isi kata sandi contoh.' : null,
          ),
        ],
      ),
    ),
    const SizedBox(height: 20),
    FilledButton(
      onPressed: () {
        if (form.currentState!.validate()) enter(email.text.trim());
      },
      child: const Text('Masuk'),
    ),
    TextButton(
      onPressed: () => enter('staf@example.com'),
      child: const Text('Jelajahi akun demo'),
    ),
    const Text('Demo lokal. Gunakan data contoh.', textAlign: TextAlign.center),
  ];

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
    final content = !inside
        ? login()
        : switch (tab) {
            0 => [
              hero(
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tiket terbaru',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                  TextButton(
                    onPressed: () => setState(() => tab = 1),
                    child: const Text('Lihat semua'),
                  ),
                ],
              ),
              ...tickets.take(3).map(ticketRow),
            ],
            1 => [
              heading('Tiket saya'),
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
              hero('Profil', 'Akun staf rumah sakit'),
              const SizedBox(height: 18),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Email akun demo'),
                  subtitle: Text(user),
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: () => setState(() {
                  inside = false;
                  tab = 0;
                  hidden = true;
                  filter = 'Semua';
                  email.clear();
                  tickets
                    ..clear()
                    ..addAll(samples);
                }),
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
              key: ValueKey((inside, tab)),
              shrinkWrap: !inside,
              padding: const EdgeInsets.all(22),
              children: content,
            ),
          ),
        ),
      ),
      bottomNavigationBar: inside
          ? NavigationBar(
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
            )
          : null,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/api/token_store.dart';
import 'package:helpdesk/loan/loan_pages.dart';
import 'package:helpdesk/main.dart';
import 'package:helpdesk/more/more_pages.dart';
import 'package:helpdesk/request/request_detail_page.dart';
import 'package:helpdesk/request/request_widgets.dart';
import 'package:helpdesk/services/service_pages.dart';
import 'package:helpdesk/shared/animated_splash_screen.dart';
import 'package:helpdesk/shared/branding.dart';
import 'package:helpdesk/shared/helpdesk_controller.dart';
import 'package:helpdesk/shared/processing_loading.dart';
import 'package:helpdesk/home/home_page.dart';
import 'package:lottie/lottie.dart';

import 'fake_backend.dart';

Future<void> _pumpProcessing(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

/// Tanggal tampilan dari waktu UTC server, mengikuti zona waktu mesin test.
String _shown(String iso) => formatTicketDate(DateTime.parse(iso));

/// Controller yang sudah masuk dan memuat data dari [backend].
Future<HelpdeskController> _signedIn(FakeBackend backend) async {
  final api = backend.client();
  await api.login(FakeBackend.nik, FakeBackend.password);
  final controller = HelpdeskController(api: api, user: backend.user);
  await controller.refresh();
  return controller;
}

/// Halaman tunggal dengan ProcessingActions yang langsung menjalankan aksi.
Widget _withProcessing(Widget home) => ProcessingActions(
  runWithLoading: (operation) async => operation(),
  child: MaterialApp(home: home),
);

Future<void> _login(WidgetTester tester) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, FakeBackend.nik);
  await tester.enterText(fields.last, FakeBackend.password);
  await tester.ensureVisible(find.text('Masuk'));
  await tester.tap(find.text('Masuk'));
  await _pumpProcessing(tester);
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Color? _filterColor(WidgetTester tester) =>
    (tester
                .widget<Container>(
                  find.byKey(const ValueKey('request-filter-button')),
                )
                .decoration!
            as BoxDecoration)
        .color;

void main() {
  group('Sesi tersimpan', () {
    Future<void> openApp(WidgetTester tester, TokenStore store) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(MyApp(api: FakeBackend().client(store: store)));
      await tester.pumpAndSettle();
    }

    testWidgets('Token yang masih berlaku langsung membuka beranda', (
      tester,
    ) async {
      await openApp(
        tester,
        MemoryTokenStore((token: FakeBackend.token, user: FakeBackend().user)),
      );
      expect(find.text('Masuk'), findsNothing);
      expect(find.byKey(const ValueKey('home-unit-ICT')), findsOneWidget);
    });

    testWidgets('Token kedaluwarsa dihapus dan kembali ke Login', (
      tester,
    ) async {
      final store = MemoryTokenStore((
        token: 'expired',
        user: FakeBackend().user,
      ));
      await openApp(tester, store);
      expect(find.text('Masuk'), findsOneWidget);
      expect(await store.read(), isNull);
    });

    testWidgets('Login menyimpan sesi dan Keluar menghapusnya', (tester) async {
      final store = MemoryTokenStore();
      await openApp(tester, store);
      await _login(tester);
      expect((await store.read())?.token, FakeBackend.token);

      await _openTab(tester, 'Profil');
      await tester.scrollUntilVisible(
        find.text('Keluar'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await _pumpProcessing(tester);
      expect(find.text('Masuk'), findsOneWidget);
      expect(await store.read(), isNull);
    });
  });

  testWidgets('Splash transitions to the next page', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedSplashScreen(
          nextPage: const Scaffold(
            key: ValueKey('splash-next-page'),
            body: Text('Halaman berikutnya'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('animated-splash-screen')), findsNothing);
    expect(find.byKey(const ValueKey('splash-next-page')), findsOneWidget);
  });

  testWidgets('Ukuran teks aplikasi sedikit diperkecil', (tester) async {
    await tester.pumpWidget(MyApp(api: FakeBackend().client()));
    final textScaler = MediaQuery.textScalerOf(
      tester.element(find.text('Ciputra Hospital Helpdesk')),
    );
    expect(textScaler.scale(20), closeTo(19, 0.001));
  });

  testWidgets('Login, daftar tiket, buat tiket dan chat memakai server', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.runAsync(
      () =>
          AssetLottie('assets/animations/Help desk - transparent.lottie')
              .load(),
    );
    final backend = FakeBackend();
    await tester.pumpWidget(MyApp(api: backend.client()));
    expect(
      find.byKey(const ValueKey('animated-splash-screen')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('splash-logo')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('animated-splash-screen')), findsNothing);
    expect(
      tester.getSize(find.byType(CurvedHeader)).height,
      closeTo(tester.getSize(find.byType(Scaffold)).height / 2, 1),
    );
    final illustration = tester.widget<RawLottie>(find.byType(RawLottie));
    expect(
      illustration.composition?.duration.inMilliseconds,
      closeTo(3000, 50),
    );
    expect(find.text('Version 1.0.0'), findsOneWidget);

    // Validasi dan galat login.
    final submit = find.text('Masuk');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Isi NIK Anda.'), findsOneWidget);
    expect(find.text('Isi kata sandi.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, FakeBackend.nik);
    await tester.enterText(fields.last, 'kata-sandi-salah');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await _pumpProcessing(tester);
    expect(
      find.text('NIK atau kata sandi salah, atau akun tidak aktif.'),
      findsOneWidget,
    );

    await tester.enterText(fields.last, FakeBackend.password);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('processing-loading-screen')),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await _pumpProcessing(tester);

    // Beranda: unit dari metadata, termasuk Building & Facility.
    expect(find.byKey(const ValueKey('home-unit-ICT')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('home-unit-Building & Facility')),
      findsOneWidget,
    );
    expect(find.byTooltip('Notifikasi'), findsOneWidget);
    // Belum ada endpoint notifikasi, jadi tidak ada tanda belum dibaca.
    expect(
      find.byKey(const ValueKey('notification-unread-indicator')),
      findsNothing,
    );
    expect(find.widgetWithText(FilledButton, 'Buat tiket'), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-status-open')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-status-open')));
    await tester.pumpAndSettle();
    expect(find.text('Tugas saya'), findsOneWidget);
    expect(find.text('WO-0103'), findsOneWidget);
    expect(find.text('WO-0104'), findsNothing);
    expect(_filterColor(tester), const Color(0xff2c337b));

    await _openTab(tester, 'Beranda');
    final navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.indicatorColor, Colors.transparent);
    expect(navigation.height, 56);
    expect(navigation.destinations, hasLength(4));

    // Tiket saya: tiket dan laporan Building & Facility dari /my-requests.
    await _openTab(tester, 'Tiket');
    expect(find.text('Tiket saya'), findsOneWidget);
    expect(find.text('Tiket yang saya ajukan ke petugas lain'), findsOneWidget);
    expect(
      tester
          .widget<SliverPersistentHeader>(find.byType(SliverPersistentHeader))
          .pinned,
      isTrue,
    );
    expect(find.text(_shown('2026-12-02T02:15:00Z')), findsOneWidget);
    final requestCard = find.byKey(const ValueKey('request-card-3'));
    expectOnlyStatusIcons(requestCard);
    final requestCardShape =
        tester.widget<Material>(requestCard).shape! as RoundedRectangleBorder;
    expect(requestCardShape.side, BorderSide.none);
    expect(
      requestCardShape.borderRadius,
      const BorderRadius.all(Radius.circular(18)),
    );
    expect(
      find.byKey(const ValueKey('request-card-facility-2')),
      findsOneWidget,
    );
    expect(find.text('BF-0002'), findsOneWidget);

    final requestSearch = find.byKey(const ValueKey('request-search-field'));
    await tester.enterText(requestSearch, 'Budi Santoso');
    await tester.pumpAndSettle();
    expect(find.text('Printer administrasi offline'), findsOneWidget);
    expect(find.text('AC ruang tunggu tidak dingin'), findsNothing);
    await tester.enterText(requestSearch, '');

    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    expect(find.text('Kategori komplain'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Selesai'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(_filterColor(tester), const Color(0xff3e4999));
    expect(find.text('Penggantian keyboard'), findsOneWidget);
    expect(find.text('Printer administrasi offline'), findsNothing);

    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua').first);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Building & Facility'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('AC ruang tunggu tidak dingin'), findsOneWidget);
    expect(find.text('Printer administrasi offline'), findsNothing);

    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua').first);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua').last);
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    // Buat tiket: kategori dari metadata, dikirim ke POST /tickets.
    final createButton = find.widgetWithText(FilledButton, 'Buat tiket');
    final createButtonPosition = tester.getTopLeft(createButton);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(createButton), createButtonPosition);
    await tester.tap(createButton);
    await tester.pumpAndSettle();
    expect(find.text('Pilih layanan'), findsOneWidget);
    expect(find.text('Laporkan kerusakan'), findsOneWidget);
    await tester.tap(find.text('Printer'));
    await tester.pumpAndSettle();
    Future<void> fill(String label, String value) async {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }

    await tester.tap(find.text('Tinjau tiket'));
    await tester.pumpAndSettle();
    expect(find.text('Bagian ini wajib diisi.'), findsNWidgets(2));
    await fill('Judul singkat', 'Lampu ruang tunggu');
    await fill(
      'Deskripsi',
      'Lampu berkedip dan perlu diperiksa sebelum jam operasional.',
    );
    await tester.tap(find.text('Tinjau tiket'));
    await tester.pumpAndSettle();
    expect(find.text('ICT'), findsOneWidget);
    await tester.tap(find.text('Kirim tiket'));
    await _pumpProcessing(tester);
    expect(find.text('Tiket terkirim'), findsOneWidget);
    expect(find.text('WO-0200'), findsOneWidget);
    expect(backend.tickets[200]!['description_html'], contains('<p>Lampu'));
    await tester.tap(find.text('Lihat tiket saya'));
    await tester.pumpAndSettle();
    expect(find.text('Lampu ruang tunggu'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('request-card-200')),
        matching: find.text('Petugas: Belum ditunjuk'),
      ),
      findsOneWidget,
    );
    expect(find.text('Departemen tujuan: ICT'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Lampu ruang tunggu'));
    await tester.pumpAndSettle();
    expect(find.text('Detail'), findsOneWidget);
    expect(
      find.text('Lampu berkedip dan perlu diperiksa sebelum jam operasional.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Belum ada gambar terlampir.'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('0 gambar'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Chat dengan petugas'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Chat dengan petugas'));
    await tester.pumpAndSettle();
    expect(find.text('Chat'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('chat-contact-card')),
        matching: find.text('Belum ditunjuk'),
      ),
      findsOneWidget,
    );
    expect(find.text('WO-0200'), findsOneWidget);
    expect(find.text('Belum ada pesan'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Saya tunggu kabarnya.');
    await tester.tap(find.byTooltip('Kirim pesan'));
    await tester.pumpAndSettle();
    expect(find.text('Saya tunggu kabarnya.'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(backend.messages[200], hasLength(1));
    final requestBubble = tester.widget<Container>(
      find.byKey(const ValueKey('outgoing-chat-bubble')),
    );
    expect(
      (requestBubble.decoration! as BoxDecoration).color,
      const Color(0xff3e4999),
    );
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    // Tugas saya: detail dari server, lampiran gambar dan riwayat.
    await _openTab(tester, 'Tugas');
    expect(
      find.text('Tiket dari departemen lain yang perlu saya kerjakan'),
      findsOneWidget,
    );
    expect(find.text(_shown('2026-12-02T01:05:00Z')), findsOneWidget);
    expect(find.text('Pengirim: Kartika Putri'), findsOneWidget);
    expect(find.text('Departemen asal: Sumber Daya Manusia'), findsOneWidget);
    expectOnlyStatusIcons(find.byKey(const ValueKey('request-card-104')));
    expect(find.text('Lampu ruang tunggu'), findsNothing);
    final taskSearch = find.byKey(const ValueKey('request-search-field'));
    await tester.enterText(taskSearch, 'Kartika Putri');
    await tester.pumpAndSettle();
    expect(find.text('Siapkan akses aplikasi untuk staf baru'), findsOneWidget);
    expect(find.text('Periksa koneksi komputer ruang rapat'), findsNothing);
    await tester.enterText(taskSearch, '');
    await tester.tap(find.text('Siapkan akses aplikasi untuk staf baru'));
    await tester.pumpAndSettle();
    expect(find.text('Tugas untuk saya'), findsOneWidget);
    expect(find.text('Mendesak'), findsOneWidget);
    expect(find.text('SIMRS'), findsOneWidget);
    expect(find.text('formulir.pdf'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tugas diambil'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Saya tangani.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('layar-login.png'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('3 gambar'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('attachment-image')),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('pesan-galat.png'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('attachment-image')));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('2 / 3 gambar'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup lampiran'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Buka chat tiket'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('chat-contact-card')),
        matching: find.text('Kartika Putri'),
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'Akun sudah dibuat.');
    await tester.tap(find.byTooltip('Kirim pesan'));
    await tester.pumpAndSettle();
    final taskBubble = tester.widget<Container>(
      find.byKey(const ValueKey('outgoing-chat-bubble')),
    );
    expect(
      (taskBubble.decoration! as BoxDecoration).color,
      const Color(0xff2c337b),
    );
  });

  testWidgets('Chat memuat pesan server dan menandai pesan saya', (
    tester,
  ) async {
    final controller = await _signedIn(FakeBackend());
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: RequestDetailPage(
          controller: controller,
          ticket: controller.findTicket('ticket-3')!,
          isAssignedTask: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tinggi'), findsOneWidget);
    await tester.tap(find.text('Chat dengan petugas'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, printer sedang saya periksa.'), findsOneWidget);
    expect(find.byKey(const ValueKey('incoming-chat-bubble')), findsOneWidget);
    expect(find.byKey(const ValueKey('outgoing-chat-bubble')), findsOneWidget);
  });

  testWidgets(
    'Beranda merangkum enam tugas terbaru dan menampilkan Semua tugas jika ada lebih',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 1600);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<int> showHome(FakeBackend backend) async {
        final controller = await _signedIn(backend);
        addTearDown(controller.dispose);
        var selected = -1;
        await tester.pumpWidget(
          MaterialApp(
            home: HomePage(
              controller: controller,
              onNavigate: (destination, {filter}) => selected = destination,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();
        if (find.text('Semua tugas').evaluate().isNotEmpty) {
          await tester.tap(find.text('Semua tugas'));
        }
        return selected;
      }

      expect(await showHome(FakeBackend()), -1);
      expect(find.text('Aplikasi'), findsOneWidget);
      expect(find.text('Jaringan'), findsOneWidget);
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('latest-assignment-list')))
            .dy,
        greaterThan(tester.getBottomLeft(find.text('Tugas terbaru')).dy),
      );
      expect(find.text('Pengirim: Andi Wijaya'), findsOneWidget);
      expect(find.text('Departemen asal: Administrasi'), findsOneWidget);
      expectOnlyStatusIcons(
        find.byKey(const ValueKey('latest-assignment-list')),
      );
      final overview = find.byKey(const ValueKey('assigned-task-overview'));
      expect(
        find.descendant(
          of: overview,
          matching: find.byKey(const ValueKey('assigned-task-date-heading')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: overview, matching: find.text('2')),
        findsOneWidget,
      );

      expect(await showHome(FakeBackend(extraAssigned: 5)), 2);
      for (final id in [104, 105, 106, 107, 108, 109]) {
        expect(
          find.text('WO-${id.toString().padLeft(4, '0')}'),
          findsOneWidget,
        );
      }
      expect(find.text('WO-0103'), findsNothing);
      expect(
        find.descendant(of: overview, matching: find.text('7')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('home-status-open')),
          matching: find.text('4'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('home-status-active')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('Pemohon tidak melihat ringkasan dan daftar tugas', (
    tester,
  ) async {
    final controller = await _signedIn(FakeBackend(role: 'requester'));
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(controller: controller, onNavigate: (_, {filter}) {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('assigned-task-overview')), findsNothing);
    expect(find.text('Tugas terbaru'), findsNothing);
    expect(controller.assignedTickets, isEmpty);
  });

  testWidgets('Pengguna mengubah email lewat server dan keluar', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final backend = FakeBackend();
    await tester.pumpWidget(MyApp(api: backend.client()));
    await tester.pumpAndSettle();
    await _login(tester);
    await _openTab(tester, 'Profil');
    expect(find.text('Staf Helpdesk'), findsWidgets);
    expect(find.text('ICT'), findsOneWidget);
    expect(find.text('Staf'), findsOneWidget);

    // Nama dikelola server, jadi tidak bisa diubah.
    await tester.tap(find.text('Nama lengkap'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-edit-sheet')), findsNothing);

    await tester.tap(find.text('Email profil'));
    await tester.pumpAndSettle();
    final editSheet = tester.widget<Container>(
      find.byKey(const ValueKey('profile-edit-sheet')),
    );
    expect(
      (editSheet.decoration! as BoxDecoration).borderRadius,
      const BorderRadius.vertical(top: Radius.circular(20)),
    );
    final emailField = find.byKey(const ValueKey('profile-edit-field'));
    final passwordField = find.byKey(const ValueKey('profile-password-field'));
    await tester.enterText(emailField, 'email-salah');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
    expect(find.text('Isi kata sandi Anda.'), findsOneWidget);

    await tester.enterText(emailField, 'baru@example.com');
    await tester.enterText(passwordField, 'salah');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi salah.'), findsOneWidget);

    await tester.enterText(passwordField, FakeBackend.password);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-edit-sheet')), findsNothing);
    expect(find.text('Email berhasil diperbarui.'), findsOneWidget);
    expect(find.text('baru@example.com'), findsOneWidget);
    expect(backend.user['email'], 'baru@example.com');

    await tester.scrollUntilVisible(
      find.text('Keluar'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await _pumpProcessing(tester);
    expect(find.text('NIK'), findsOneWidget);
  });

  testWidgets('Petugas mengambil, menyelesaikan dan membuka kembali tugas', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final backend = FakeBackend();
    // Aksi memakai overlay proses dari sesi, jadi dibuka lewat aplikasi.
    await tester.pumpWidget(MyApp(api: backend.client()));
    await tester.pumpAndSettle();
    await _login(tester);
    await _openTab(tester, 'Tugas');
    await tester.tap(find.text('Periksa koneksi komputer ruang rapat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ambil tugas'));
    await _pumpProcessing(tester);
    expect(backend.tickets[103]!['status'], 'in_progress');
    expect(find.text('Diproses'), findsWidgets);
    expect(find.text('Lepas tugas'), findsOneWidget);

    await tester.tap(find.text('Selesaikan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Bagian ini wajib diisi.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Kabel sudah diganti');
    await tester.tap(find.text('Tandai selesai'));
    await _pumpProcessing(tester);
    expect(backend.tickets[103]!['status'], 'complete');
    expect(find.text('Status: Selesai'), findsOneWidget);
    expect(find.text('Kabel sudah diganti'), findsOneWidget);

    await tester.tap(find.text('Buka kembali'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Masih putus');
    // Tombol kedua adalah tombol di lembar isian, di atas bilah aksi.
    await tester.tap(find.widgetWithText(FilledButton, 'Buka kembali').last);
    await _pumpProcessing(tester);
    expect(backend.tickets[103]!['status'], 'in_progress');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Laporan Building & Facility wajib berfoto', (tester) async {
    final controller = await _signedIn(FakeBackend());
    addTearDown(controller.dispose);
    final facility = controller.serviceUnits.firstWhere((u) => u.isFacility);
    await tester.pumpWidget(
      MaterialApp(
        home: ServiceFormPage(
          controller: controller,
          unit: facility,
          service: facility.services.single,
        ),
      ),
    );
    expect(find.text('Judul singkat'), findsNothing);
    await tester.tap(find.text('Tinjau laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Bagian ini wajib diisi.'), findsOneWidget);
    expect(find.text('Tambahkan minimal satu foto.'), findsOneWidget);
  });

  testWidgets('Pemohon memilih barang tersedia lalu mengajukan peminjaman', (
    tester,
  ) async {
    final backend = FakeBackend(role: 'requester');
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(LoanCatalogPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    // Hanya barang tersedia, dan tanpa menu pengelolaan staf IT.
    expect(find.byKey(const ValueKey('loan-asset-1')), findsNothing);
    expect(find.byKey(const ValueKey('loan-asset-4')), findsNothing);
    expect(find.text('Kelola peminjaman'), findsNothing);
    expect(find.text('Pilih barang yang akan dipinjam'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('loan-asset-2')));
    await tester.tap(find.byKey(const ValueKey('loan-asset-3')));
    await tester.pump();
    await tester.tap(find.text('Ajukan peminjaman (2 barang)'));
    await tester.pumpAndSettle();

    final submit = find.widgetWithText(FilledButton, 'Ajukan peminjaman');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Bagian ini wajib diisi.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Seminar perawat');
    await tester.tap(submit);
    await tester.pumpAndSettle();

    final created = backend.loans.values.last;
    expect(created['purpose'], 'Seminar perawat');
    expect(created['status'], 'pending');
    expect(find.text('Peminjaman saya'), findsOneWidget);
    expect(find.text('Proyektor Epson, Laptop Dell Latitude'), findsOneWidget);
    expect(find.text('Menunggu persetujuan'), findsOneWidget);

    // Tunggu snackbar hilang agar tidak menutupi bilah aksi.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Peminjam hanya bisa membatalkan; serah terima dilakukan staf IT.
    await tester.tap(find.text('Proyektor Epson, Laptop Dell Latitude'));
    await tester.pumpAndSettle();
    expect(find.text('Serahkan barang'), findsNothing);
    await tester.tap(find.text('Batalkan peminjaman'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Acara ditunda');
    await tester.tap(find.widgetWithText(FilledButton, 'Batalkan peminjaman'));
    await tester.pumpAndSettle();
    expect(created['status'], 'cancelled');
    expect(find.text('Dibatalkan'), findsOneWidget);
  });

  testWidgets('Staf IT menyetujui dan menerima pengembalian barang rusak', (
    tester,
  ) async {
    final backend = FakeBackend();
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    expect(controller.isItStaff, isTrue);
    expect(controller.loans, hasLength(2));
    expect(controller.myLoans.map((loan) => loan.id), [50]);

    await tester.pumpWidget(
      _withProcessing(LoanDetailPage(controller: controller, id: 51)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kartika Putri'), findsOneWidget);
    expect(find.text('Serahkan barang'), findsOneWidget);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    expect(backend.loans[51]!['status'], 'approved');
    expect(backend.assets[2]!['status'], 'reserved');
    expect(find.text('Siap diambil'), findsOneWidget);

    await tester.pumpWidget(
      _withProcessing(LoanDetailPage(controller: controller, id: 50)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terima pengembalian'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('loan-condition-1')),
        matching: find.text('Rusak'),
      ),
    );
    await tester.tap(find.text('Konfirmasi pengembalian'));
    await tester.pumpAndSettle();
    expect(backend.loans[50]!['status'], 'returned');
    expect(backend.assets[1]!['status'], 'maintenance');
    expect(find.text('Dikembalikan'), findsWidgets);
    expect(find.text('Rusak'), findsOneWidget);
    expect(find.text('Terima pengembalian'), findsNothing);
  });

  testWidgets('Staf IT menandai barang dalam perawatan', (tester) async {
    final backend = FakeBackend();
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(AssetInventoryPage(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dipinjam Staf Helpdesk'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('inventory-asset-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai dalam perawatan'));
    await tester.pumpAndSettle();
    expect(backend.assets[3]!['status'], 'maintenance');
    expect(find.text('Perawatan (2)'), findsOneWidget);
  });

  testWidgets('Halaman tambahan tampil tanpa overflow di layar kecil', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final controller = await _signedIn(FakeBackend());
    addTearDown(controller.dispose);
    final assets = await controller.loadAssets();

    final pages = <Widget>[
      ServiceCatalogPage(controller: controller),
      for (final unit in controller.serviceUnits)
        for (final service in unit.services)
          if (!service.isLoan)
            ServiceFormPage(
              controller: controller,
              unit: unit,
              service: service,
            ),
      LoanCatalogPage(controller: controller),
      Scaffold(
        body: LoanFormPage(controller: controller, assets: assets),
      ),
      MyLoansPage(controller: controller),
      LoanManagePage(controller: controller),
      AssetInventoryPage(controller: controller),
      LoanDetailPage(controller: controller, id: 50),
      LoanDetailPage(controller: controller, id: 51),
      const FaqPage(),
      const AboutHelpdeskPage(),
      for (final key in ['ticket-3', 'facility-2'])
        RequestDetailPage(
          controller: controller,
          ticket: controller.findTicket(key)!,
          isAssignedTask: false,
        ),
      RequestDetailPage(
        controller: controller,
        ticket: controller.findTicket('ticket-104')!,
        isAssignedTask: true,
      ),
    ];
    for (final (index, page) in pages.indexed) {
      await tester.pumpWidget(MaterialApp(key: ValueKey(index), home: page));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: '$index ${page.runtimeType}',
      );
    }
  });
}

/// Kartu tiket tidak memakai ikon dekoratif: satu-satunya ikon yang boleh ada
/// adalah ikon status, satu per StatusTag.
void expectOnlyStatusIcons(Finder card) {
  final statusTags = find.descendant(
    of: card,
    matching: find.byType(StatusTag),
  );
  final statusIcons = find.descendant(
    of: statusTags,
    matching: find.byType(Icon),
  );
  final allIcons = find.descendant(of: card, matching: find.byType(Icon));
  expect(statusTags, findsWidgets);
  expect(
    allIcons.evaluate().length,
    statusIcons.evaluate().length,
    reason: 'Hanya ikon status yang boleh muncul di kartu tiket.',
  );
  expect(statusIcons.evaluate().length, statusTags.evaluate().length);
}

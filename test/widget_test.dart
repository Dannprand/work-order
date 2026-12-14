import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/api/api_client.dart';
import 'package:helpdesk/api/token_store.dart';
import 'package:helpdesk/home/home_page.dart';
import 'package:helpdesk/loan/loan_model.dart';
import 'package:helpdesk/loan/loan_pages.dart';
import 'package:helpdesk/more/more_pages.dart';
import 'package:helpdesk/request/request_detail_page.dart';
import 'package:helpdesk/services/service_model.dart';
import 'package:helpdesk/services/service_pages.dart';
import 'package:helpdesk/main.dart';
import 'package:helpdesk/request/request_model.dart';
import 'package:helpdesk/request/request_widgets.dart';
import 'package:helpdesk/shared/animated_splash_screen.dart';
import 'package:helpdesk/shared/branding.dart';
import 'package:helpdesk/shared/helpdesk_controller.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lottie/lottie.dart';

const _testNik = '2026000';
/// Bentuk `user` mengikuti respons login server sungguhan.
const _testUser = {
  'id': 1,
  'name': 'Staf Helpdesk',
  'username': _testNik,
  'email': 'demo@example.com',
  'email_verified_at': null,
  'created_at': '2026-12-01T02:00:00.000000Z',
  'updated_at': '2026-12-01T02:00:00.000000Z',
  'department_id': 3,
  'role': 'staff',
  'is_active': true,
  'notify_requests': true,
  'dbuser_id': 624,
  'department': {
    'id': 3,
    'name': 'Teknologi Informasi',
    'accepts_tickets': true,
    'created_at': '2026-12-01T02:00:00.000000Z',
    'updated_at': '2026-12-01T02:00:00.000000Z',
  },
};

/// Server palsu: hanya NIK [_testNik] dengan sandi `1` yang bisa masuk, dan
/// hanya token `test-token` yang dianggap masih berlaku.
ApiClient _fakeApi({TokenStore? store}) => ApiClient(
  tokenStore: store ?? MemoryTokenStore(),
  httpClient: MockClient((request) async {
    if (request.url.path.endsWith('/api/v1/me')) {
      return request.headers['Authorization'] == 'Bearer test-token'
          ? http.Response(jsonEncode(_testUser), 200)
          : http.Response(jsonEncode({'message': 'Unauthenticated.'}), 401);
    }
    if (request.url.path.endsWith('/api/v1/login')) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['username'] == _testNik && body['password'] == '1') {
        return http.Response(
          jsonEncode({'token': 'test-token', 'user': _testUser}),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          // Sama dengan balasan server sungguhan.
          'message': 'Incorrect employee ID (NIK) or password, or the account is inactive.',
          'errors': {
            'username': [
              'Incorrect employee ID (NIK) or password, or the account is inactive.',
            ],
          },
        }),
        422,
      );
    }
    return http.Response('', 204);
  }),
);

Future<void> _pumpProcessing(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

void main() {
  group('Sesi tersimpan', () {
    Future<void> openApp(WidgetTester tester, TokenStore store) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(MyApp(api: _fakeApi(store: store)));
      await tester.pumpAndSettle();
    }

    testWidgets('Token yang masih berlaku langsung membuka beranda', (
      tester,
    ) async {
      await openApp(
        tester,
        MemoryTokenStore((token: 'test-token', user: _testUser)),
      );
      expect(find.text('Masuk'), findsNothing);
      expect(
        find.byKey(const ValueKey('home-unit-Teknologi Informasi')),
        findsOneWidget,
      );
    });

    testWidgets('Token kedaluwarsa dihapus dan kembali ke Login', (
      tester,
    ) async {
      final store = MemoryTokenStore((token: 'expired', user: _testUser));
      await openApp(tester, store);
      expect(find.text('Masuk'), findsOneWidget);
      expect(await store.read(), isNull);
    });

    testWidgets('Login menyimpan sesi dan Keluar menghapusnya', (tester) async {
      final store = MemoryTokenStore();
      await openApp(tester, store);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, _testNik);
      await tester.enterText(fields.last, '1');
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await _pumpProcessing(tester);
      expect((await store.read())?.token, 'test-token');

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Profil'),
        ),
      );
      await tester.pumpAndSettle();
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
    await tester.pumpWidget(MyApp(api: _fakeApi()));
    final textScaler = MediaQuery.textScalerOf(
      tester.element(find.text('Ciputra Hospital Helpdesk')),
    );
    expect(textScaler.scale(20), closeTo(19, 0.001));
  });

  testWidgets('Form login memvalidasi input dan membuka beranda', (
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
    await tester.pumpWidget(MyApp(api: _fakeApi()));
    expect(
      find.byKey(const ValueKey('animated-splash-screen')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('splash-logo')), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Hero && widget.tag == 'helpdesk-logo',
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('animated-splash-screen')), findsNothing);
    expect(
      tester.getSize(find.byType(CurvedHeader)).height,
      closeTo(tester.getSize(find.byType(Scaffold)).height / 2, 1),
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Hero && widget.tag == 'helpdesk-logo',
      ),
      findsOneWidget,
    );
    final illustration = tester.widget<RawLottie>(find.byType(RawLottie));
    expect(
      illustration.composition?.duration.inMilliseconds,
      closeTo(3000, 50),
    );
    expect(tester.widget<Lottie>(find.byType(Lottie)).repeat, isTrue);
    expect(find.text('Version 1.0.0'), findsOneWidget);

    final submit = find.text('Masuk');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Isi NIK Anda.'), findsOneWidget);
    expect(find.text('Isi kata sandi.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.ensureVisible(fields.first);
    await tester.enterText(fields.first, _testNik);
    await tester.ensureVisible(fields.last);
    await tester.enterText(fields.last, 'kata-sandi-salah');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    // Login yang gagal tetap melewati overlay proses karena menunggu server.
    await _pumpProcessing(tester);
    expect(
      find.text('NIK atau kata sandi salah, atau akun tidak aktif.'),
      findsOneWidget,
    );
    expect(find.text('Tiket terbaru'), findsNothing);

    await tester.enterText(fields.last, '1');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('processing-loading-screen')),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('processing-loading-screen')),
        matching: find.byType(FadeTransition),
      ),
      findsWidgets,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('processing-loading-screen')),
        matching: find.byType(RotationTransition),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('loading-logo')), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('loading-logo')),
        matching: find.byType(RotationTransition),
      ),
      findsNothing,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await _pumpProcessing(tester);
    expect(
      find.byKey(const ValueKey('home-unit-Teknologi Informasi')),
      findsOneWidget,
    );
    expect(find.byTooltip('Notifikasi'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('notification-unread-indicator')),
      findsOneWidget,
    );
    expect(find.byType(Badge), findsNothing);
    // Beranda membuat tiket lewat pilihan unit; tombol melayang hanya di
    // tab Tiket agar tidak menutupi isi Beranda.
    expect(find.widgetWithText(FilledButton, 'Buat tiket'), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-status-open')),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('home-status-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-status-open')));
    await tester.pumpAndSettle();
    expect(find.text('Tugas saya'), findsOneWidget);
    expect(find.text('WO-0103'), findsOneWidget);
    expect(find.text('WO-0104'), findsNothing);
    final activeFilter = tester.widget<Container>(
      find.byKey(const ValueKey('request-filter-button')),
    );
    expect(
      (activeFilter.decoration! as BoxDecoration).color,
      const Color(0xff2c337b),
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Beranda'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('home-unit-Teknologi Informasi')),
      findsOneWidget,
    );

    final navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.indicatorColor, Colors.transparent);
    expect(navigation.height, 56);
    expect(tester.getSize(find.byType(NavigationBar)).height, 56);
    expect(navigation.destinations, hasLength(4));
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Tiket'),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Tiket'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tiket saya'), findsOneWidget);
    expect(find.text('Tiket yang saya ajukan ke petugas lain'), findsOneWidget);
    final stickyHeader = tester.widget<SliverPersistentHeader>(
      find.byType(SliverPersistentHeader),
    );
    expect(stickyHeader.pinned, isTrue);
    expect(find.text('02 Desember 2026, 09:15'), findsOneWidget);
    final requestCard = find.byKey(const ValueKey('request-card-3'));
    expectOnlyStatusIcons(requestCard);
    final requestCardShape =
        tester.widget<Material>(requestCard).shape! as RoundedRectangleBorder;
    expect(requestCardShape.side, BorderSide.none);
    expect(
      requestCardShape.borderRadius,
      const BorderRadius.all(Radius.circular(18)),
    );

    final requestSearch = find.byKey(const ValueKey('request-search-field'));
    await tester.enterText(requestSearch, 'Budi Santoso');
    await tester.pumpAndSettle();
    expect(find.text('Printer administrasi offline'), findsOneWidget);
    expect(find.text('Pemeriksaan AC ruang tunggu'), findsNothing);
    await tester.enterText(requestSearch, '');

    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    expect(find.text('Kategori komplain'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Selesai'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(
      (tester
                  .widget<Container>(
                    find.byKey(const ValueKey('request-filter-button')),
                  )
                  .decoration!
              as BoxDecoration)
          .color,
      const Color(0xff3e4999),
    );
    expect(find.text('Penggantian keyboard'), findsOneWidget);
    expect(find.text('Printer administrasi offline'), findsNothing);

    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua').first);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Printer'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(
      (tester
                  .widget<Container>(
                    find.byKey(const ValueKey('request-filter-button')),
                  )
                  .decoration!
              as BoxDecoration)
          .color,
      const Color(0xff3e4999),
    );
    expect(find.text('Printer administrasi offline'), findsOneWidget);
    expect(find.text('Pemeriksaan AC ruang tunggu'), findsNothing);

    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua').first);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua').last);
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    final createButton = find.widgetWithText(FilledButton, 'Buat tiket');
    final createButtonPosition = tester.getTopLeft(createButton);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(createButton), createButtonPosition);
    await tester.tap(createButton);
    await tester.pumpAndSettle();
    expect(find.text('Pilih layanan'), findsOneWidget);
    await tester.tap(find.text('Komputer dan printer'));
    await tester.pumpAndSettle();
    Future<void> fill(String label, String value) async {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }

    await tester.tap(find.text('Tinjau tiket'));
    await tester.pumpAndSettle();
    expect(find.text('Bagian ini wajib diisi.'), findsNWidgets(3));
    await fill('Judul singkat', 'Lampu ruang tunggu');
    await fill(
      'Deskripsi',
      'Lampu berkedip dan perlu diperiksa sebelum jam operasional.',
    );
    await fill('Lantai dan ruangan', 'Lantai 1, ruang tunggu');
    await tester.tap(find.text('Tinjau tiket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim tiket'));
    await _pumpProcessing(tester);
    expect(find.text('Tiket terkirim'), findsOneWidget);
    await tester.tap(find.text('Lihat tiket saya'));
    await tester.pumpAndSettle();
    expect(find.text('Lampu ruang tunggu'), findsOneWidget);
    expect(find.text('Petugas: Belum ditunjuk'), findsOneWidget);
    expect(
      find.text('Departemen tujuan: Teknologi Informasi'),
      findsAtLeastNWidgets(1),
    );
    expect(
      find.byKey(const ValueKey('notification-unread-indicator')),
      findsOneWidget,
    );

    await tester.tap(find.text('Lampu ruang tunggu'));
    await tester.pumpAndSettle();
    expect(find.text('Detail'), findsOneWidget);
    expect(find.text('Tiket saya'), findsOneWidget);
    expect(
      find.text('Lampu berkedip dan perlu diperiksa sebelum jam operasional.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Departemen tujuan'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Departemen tujuan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Belum ada gambar terlampir.'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('0 gambar'), findsOneWidget);
    expect(find.text('Belum ada gambar terlampir.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byTooltip('Buka chat tiket'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Buka chat tiket'));
    await tester.pumpAndSettle();
    expect(find.text('Chat'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('chat-contact-card')),
        matching: find.text('Belum ditunjuk'),
      ),
      findsOneWidget,
    );
    expect(find.text('WO-0004'), findsOneWidget);
    // Daftar chat terbalik menempel pada pesan terbaru; pemisah tanggal
    // berada di atas dan dicapai dengan menggulir.
    await tester.scrollUntilVisible(
      find.text('Hari ini'),
      120,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Hari ini'), findsOneWidget);
    expect(
      find.text(
        'Halo, saya sudah mengirimkan foto untuk tiket ini. Mohon kabari jika ada pembaruan.',
      ),
      findsOneWidget,
    );
    final requestBubble = tester.widget<Container>(
      find.byKey(const ValueKey('outgoing-chat-bubble')).first,
    );
    expect(
      (requestBubble.decoration! as BoxDecoration).color,
      const Color(0xff3e4999),
    );
    await tester.enterText(find.byType(TextField), 'Saya akan cek sekarang.');
    await tester.tap(find.byTooltip('Kirim pesan'));
    await _pumpProcessing(tester);
    expect(find.text('Saya akan cek sekarang.'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Notifikasi'), findsOneWidget);
    final notificationAppBar = tester.widget<SliverAppBar>(
      find.byKey(const ValueKey('notifications-sliver-app-bar')),
    );
    expect(notificationAppBar.pinned, isTrue);
    expect(notificationAppBar.floating, isTrue);
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    final markAll = find.text('Tandai semua dibaca');
    expect(
      tester.getTopLeft(markAll).dy,
      greaterThan(tester.getBottomLeft(find.text('Tiket selesai')).dy),
    );
    await tester.tap(find.text('Tiket berhasil dibuat'));
    await _pumpProcessing(tester);
    expect(find.text('Detail'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Tiket saya'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('notification-unread-indicator')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();
    await tester.tap(markAll);
    await _pumpProcessing(tester);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('notification-unread-indicator')),
      findsNothing,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Tugas'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tugas saya'), findsOneWidget);
    expect(
      find.text('Tiket dari departemen lain yang perlu saya kerjakan'),
      findsOneWidget,
    );
    expect(find.text('02 Desember 2026, 08:05'), findsOneWidget);
    expect(find.text('Pengirim: Kartika Putri'), findsOneWidget);
    final taskCard = find.byKey(const ValueKey('request-card-104'));
    expectOnlyStatusIcons(taskCard);
    final taskCardShape =
        tester.widget<Material>(taskCard).shape! as RoundedRectangleBorder;
    expect(taskCardShape.side, BorderSide.none);
    expect(
      taskCardShape.borderRadius,
      const BorderRadius.all(Radius.circular(18)),
    );
    expect(find.text('Lampu ruang tunggu'), findsNothing);
    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Aplikasi'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(
      (tester
                  .widget<Container>(
                    find.byKey(const ValueKey('request-filter-button')),
                  )
                  .decoration!
              as BoxDecoration)
          .color,
      const Color(0xff2c337b),
    );
    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua').first);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua').last);
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    final taskSearch = find.byKey(const ValueKey('request-search-field'));
    await tester.enterText(taskSearch, 'Kartika Putri');
    await tester.pumpAndSettle();
    expect(find.text('Siapkan akses aplikasi untuk staf baru'), findsOneWidget);
    expect(find.text('Periksa koneksi komputer ruang rapat'), findsNothing);
    await tester.enterText(taskSearch, '');
    await tester.tap(find.text('Siapkan akses aplikasi untuk staf baru'));
    await tester.pumpAndSettle();
    expect(find.text('Detail'), findsOneWidget);
    expect(find.text('Tugas untuk saya'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pengirim'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Pengirim'), findsOneWidget);
    const epsonDescription =
        'Tidak dapat mencetak dokumen. Mohon periksa koneksi dan kondisi tinta.';
    const hpDescription =
        'Hasil cetak terlihat buram. Mohon periksa toner dan unit cetak.';
    const thermalDescription =
        'Cetakan terputus-putus. Mohon periksa kertas dan kepala printer.';
    await tester.scrollUntilVisible(
      find.text(epsonDescription),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('3 gambar'), findsOneWidget);
    expect(find.text(epsonDescription), findsOneWidget);
    expect(find.text('Printer Epson'), findsNothing);
    await tester.drag(
      find.byKey(const ValueKey('attachment-image')),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text(hpDescription), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('attachment-image')),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text(thermalDescription), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('attachment-image')));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('3 / 3 gambar'), findsOneWidget);
    expect(find.text('Printer thermal'), findsNothing);
    await tester.drag(find.byType(PageView), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text(hpDescription), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup lampiran'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Buka chat tiket'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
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
    final taskBubble = tester.widget<Container>(
      find.byKey(const ValueKey('outgoing-chat-bubble')).first,
    );
    expect(
      (taskBubble.decoration! as BoxDecoration).color,
      const Color(0xff2c337b),
    );
  });

  testWidgets(
    'Beranda merangkum enam tugas terbaru dan menampilkan Semua tugas jika ada lebih',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 1600);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = HelpdeskController(email: 'demo@example.com');
      addTearDown(controller.dispose);
      var selectedDestination = -1;

      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            controller: controller,
            onNavigate: (destination, {filter}) {
              selectedDestination = destination;
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.text('Semua tugas'), findsNothing);
      expect(find.text('Printer'), findsOneWidget);
      expect(find.text('Network'), findsOneWidget);
      expect(find.text('Aplikasi'), findsOneWidget);
      expect(find.text('Atur ulang printer ruang keuangan'), findsNothing);
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('latest-assignment-list')))
            .dy,
        greaterThan(tester.getBottomLeft(find.text('Tugas terbaru')).dy),
      );
      expect(find.text('WO-0102'), findsOneWidget);
      expect(find.text('Pengirim: Maya Lestari'), findsOneWidget);
      expect(find.text('Departemen asal: Keuangan'), findsOneWidget);
      expect(find.text('30 November 2026, 10:40'), findsOneWidget);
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
        find.descendant(of: overview, matching: find.text('3')),
        findsOneWidget,
      );
      for (final status in ['Terbuka', 'Diproses', 'Selesai']) {
        expect(
          find.descendant(of: overview, matching: find.text(status)),
          findsOneWidget,
        );
      }

      for (var index = 1; index <= 4; index++) {
        controller.assignedTickets.insert(
          0,
          HelpdeskTicket(
            id: 104 + index,
            title: 'Tugas uji $index',
            description: 'Deskripsi tugas uji $index',
            status: index.isEven ? TicketStatus.active : TicketStatus.open,
            department: 'Teknologi Informasi',
            assignee: 'Staf Helpdesk',
            requestedBy: 'Pengirim uji $index',
            createdAt: DateTime(2026, 12, 2, 8, index),
            attachments: const [],
          ),
        );
      }
      controller.notifyListeners();
      await tester.pumpAndSettle();

      for (final id in [103, 104, 105, 106, 107, 108]) {
        expect(
          find.text('WO-${id.toString().padLeft(4, '0')}'),
          findsOneWidget,
        );
      }
      expect(find.text('WO-0102'), findsNothing);
      expect(find.text('Tugas uji 1'), findsNothing);
      expect(find.text('Semua tugas'), findsOneWidget);
      expect(
        find.descendant(of: overview, matching: find.text('7')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('home-status-open')),
          matching: find.text('3'),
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

      await tester.tap(find.text('Semua tugas'));
      expect(selectedDestination, 2);
    },
  );

  testWidgets('Pengguna dapat mengedit profil dan keluar setelah masuk', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(MyApp(api: _fakeApi()));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, _testNik);
    await tester.enterText(fields.last, '1');
    final submit = find.text('Masuk');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await _pumpProcessing(tester);
    expect(
      find.byKey(const ValueKey('home-unit-Teknologi Informasi')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Notifikasi'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nama lengkap'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    final editSheet = tester.widget<Container>(
      find.byKey(const ValueKey('profile-edit-sheet')),
    );
    expect(
      (editSheet.decoration! as BoxDecoration).borderRadius,
      const BorderRadius.vertical(top: Radius.circular(20)),
    );
    await tester.enterText(find.byType(TextFormField), 'Sari Putri');
    await tester.tap(find.text('Simpan'));
    await _pumpProcessing(tester);
    expect(find.text('Sari Putri'), findsNWidgets(2));

    await tester.tap(find.text('Email profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'email-salah');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Beranda'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sari Putri'), findsNWidgets(2));
    await tester.scrollUntilVisible(
      find.text('Keluar'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await _pumpProcessing(tester);
    expect(find.text('NIK'), findsOneWidget);
  });

  testWidgets('Petugas memproses tugas dan pengadu menerima status', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);
    final controller = HelpdeskController(email: 'demo@example.com');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: RequestDetailPage(
          controller: controller,
          ticket: controller.findTicket(103)!,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.tap(find.text('Terima tugas'));
    await tester.pumpAndSettle();
    expect(controller.findTicket(103)!.status, TicketStatus.active);
    await tester.tap(find.text('Tunda'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Menunggu kabel baru');
    await tester.tap(find.widgetWithText(FilledButton, 'Tunda pekerjaan'));
    await tester.pumpAndSettle();
    expect(controller.findTicket(103)!.status, TicketStatus.onHold);
    await tester.tap(find.text('Lanjutkan pekerjaan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesaikan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Kabel sudah diganti');
    await tester.tap(find.text('Kirim hasil pekerjaan'));
    await tester.pumpAndSettle();
    expect(controller.findTicket(103)!.status, TicketStatus.waitingConfirm);
    expect(tester.takeException(), isNull);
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
    final controller = HelpdeskController(email: 'demo@example.com');
    addTearDown(controller.dispose);

    final pages = <Widget>[
      ServiceCatalogPage(controller: controller),
      for (final unit in serviceUnits)
        for (final service in unit.services)
          if (!service.isLoan) ServiceFormPage(unit: unit, service: service),
      LoanCatalogPage(controller: controller),
      LoanItemPage(controller: controller, item: loanItems.first),
      Scaffold(
        body: LoanFormPage(controller: controller, item: loanItems.first),
      ),
      MyLoansPage(controller: controller),
      LoanDetailPage(controller: controller, id: 2),
      LoanDetailPage(controller: controller, id: 1),
      const FaqPage(),
      const NotificationSettingsPage(),
      const AboutHelpdeskPage(),
      const StatePreviewPage(),
      RequestDetailPage(
        controller: controller,
        ticket: controller.findTicket(3)!,
        isAssignedTask: false,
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

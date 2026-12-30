import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/admin/admin_model.dart';
import 'package:helpdesk/admin/admin_pages.dart';
import 'package:helpdesk/api/api_client.dart' show ApiException;
import 'package:helpdesk/api/token_store.dart';
import 'package:helpdesk/api/api_mapping.dart' show dashboardFromJson;
import 'package:helpdesk/auth/account_pages.dart';
import 'package:helpdesk/home/dashboard_section.dart';
import 'package:helpdesk/facility/facility_form_model.dart';
import 'package:helpdesk/facility/facility_forms_page.dart';
import 'package:helpdesk/facility/facility_job_sheets.dart';
import 'package:helpdesk/facility/facility_jobs_page.dart';
import 'package:helpdesk/inventory/facility_inventory_pages.dart';
import 'package:helpdesk/loan/loan_pages.dart';
import 'package:helpdesk/loan/loan_tab_page.dart';
import 'package:helpdesk/main.dart';
import 'package:helpdesk/profile/profile_page.dart';
import 'package:helpdesk/shared/theme_setting.dart';
import 'package:helpdesk/more/more_pages.dart';
import 'package:helpdesk/request/request_chat_page.dart';
import 'package:helpdesk/request/request_detail_page.dart';
import 'package:helpdesk/request/request_model.dart';
import 'package:helpdesk/request/request_page.dart';
import 'package:helpdesk/request/request_page_shell.dart' show BackCircleButton;
import 'package:helpdesk/request/ticket_manage_sheets.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:helpdesk/request/request_widgets.dart';
import 'package:helpdesk/services/service_pages.dart';
import 'package:helpdesk/shared/animated_splash_screen.dart';
import 'package:helpdesk/shared/design_system.dart';
import 'package:helpdesk/shared/helpdesk_controller.dart';
import 'package:helpdesk/shared/processing_loading.dart';
import 'package:helpdesk/shared/share_file.dart';
import 'package:helpdesk/shared/ui.dart'
    show
        RecordCard,
        AddButton,
        AppDropdownField,
        AppMultiDropdownField,
        CountBadge,
        HighlightText,
        pushPage;
import 'package:helpdesk/home/home_page.dart';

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

/// Membuka [page] di atas halaman awal agar pop setelah hapus teruji.
Future<void> _pushFrom(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(
    _withProcessing(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => pushPage(context, page),
            child: const Text('Halaman awal'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Halaman awal'));
  await tester.pumpAndSettle();
}

/// Badge jumlah [count] untuk benda [label].
Finder _badge(int count, String label) => find.byWidgetPredicate(
  (widget) =>
      widget is CountBadge && widget.count == count && widget.label == label,
);

/// Membuka lembar "Kelola" lewat tombol opsi di bilah aksi.
Future<void> _openOptions(
  WidgetTester tester, [
  String menu = 'Kelola tiket',
]) async {
  await tester.tap(find.byTooltip(menu));
  await tester.pumpAndSettle();
}

Future<void> _closeSheet(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Tutup'));
  await tester.pumpAndSettle();
}

/// Kalimat [text] yang menandai [number] sebagai label.
Finder _marked(String text, String number) => find.byWidgetPredicate(
  (w) => w is HighlightText && w.text == text && w.highlight == number,
);

/// Membuka dropdown berlabel [label] di form lalu memilih [option].
Future<void> _choose(WidgetTester tester, String label, String option) async {
  final field = find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is AppDropdownField),
  );
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void _tallView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 1600);
  addTearDown(tester.view.reset);
}

Future<void> _login(WidgetTester tester) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, FakeBackend.nik);
  await tester.enterText(fields.last, FakeBackend.password);
  await tester.ensureVisible(find.text('Masuk'));
  await tester.tap(find.text('Masuk'));
  await _pumpProcessing(tester);
}

/// Menggulir [finder] ke layar (misalnya di lembar filter yang tinggi),
/// lalu mengetuknya.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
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
  testWidgets('Sakelar mode gelap di Profil disimpan dan bisa ikut HP lagi', (
    tester,
  ) async {
    _tallView(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    final store = MemoryThemeStore();
    await tester.pumpWidget(
      MyApp(api: FakeBackend().client(), themeStore: store),
    );
    await tester.pumpAndSettle();
    await _login(tester);
    await _openTab(tester, 'Profil');

    // Warna tab aktif ada di ikonnya; kapsul tidak punya pil penanda.
    Color? navColor() =>
        ((tester
                            .widget<NavigationBar>(find.byType(NavigationBar))
                            .destinations
                            .first
                        as NavigationDestination)
                    .selectedIcon!
                as Icon)
            .color;
    expect(navColor(), AppPalette.light.blue);

    await _tapVisible(tester, find.byKey(const ValueKey('theme-switch')));
    await tester.pumpAndSettle();
    expect(store.mode, ThemeMode.dark);
    expect(navColor(), AppPalette.dark.blue);

    await _tapVisible(tester, find.text('Ikuti pengaturan HP'));
    await tester.pumpAndSettle();
    expect(store.mode, ThemeMode.system);
    expect(navColor(), AppPalette.light.blue);
  });

  testWidgets('Pilihan tema tersimpan dipakai saat dibuka lagi', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      MyApp(
        api: FakeBackend().client(),
        themeStore: MemoryThemeStore(ThemeMode.dark),
      ),
    );
    await tester.pumpAndSettle();
    expect(palette, AppPalette.dark);
  });

  testWidgets('Tema mengikuti HP dan berganti tanpa kehilangan halaman', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(MyApp(api: FakeBackend().client()));
    await tester.pumpAndSettle();
    await _login(tester);
    await _openTab(tester, 'Tiket');

    // Warna tab aktif ada di ikonnya; kapsul tidak punya pil penanda.
    Color? navColor() =>
        ((tester
                            .widget<NavigationBar>(find.byType(NavigationBar))
                            .destinations
                            .first
                        as NavigationDestination)
                    .selectedIcon!
                as Icon)
            .color;
    expect(navColor(), AppPalette.light.blue);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(navColor(), AppPalette.dark.blue);
    expect(find.text('Tiket saya'), findsWidgets);

    for (final tab in ['Beranda', 'Tugas ICT', 'Pinjam', 'Profil']) {
      await _openTab(tester, tab);
      expect(tester.takeException(), isNull, reason: tab);
    }
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(navColor(), AppPalette.light.blue);
  });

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
      expect(find.byKey(const ValueKey('create-menu')), findsOneWidget);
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
      await tester.pumpAndSettle();
      // Batal menutup dialog tanpa keluar.
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('confirm-dialog')), findsNothing);
      expect((await store.read())?.token, FakeBackend.token);

      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, keluar'));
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

  testWidgets('Tiket saya: terbaru di atas, urutan dan filter tanggal', (
    tester,
  ) async {
    _tallView(tester);
    await tester.pumpWidget(MyApp(api: FakeBackend().client()));
    await tester.pumpAndSettle();
    await _login(tester);
    await _openTab(tester, 'Tiket');
    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    final filter = find.byTooltip('Filter status dan kategori');

    // Bawaan: terbaru (2 Des) di atas yang lama (30 Nov).
    expect(
      top('Printer administrasi offline'),
      lessThan(top('Penggantian keyboard')),
    );

    await tester.tap(filter);
    await tester.pumpAndSettle();
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('filter-order-oldest')),
    );
    await _tapVisible(tester, find.byKey(const ValueKey('filter-apply')));
    await tester.pumpAndSettle();
    expect(
      top('Printer administrasi offline'),
      greaterThan(top('Penggantian keyboard')),
    );
    // Urutan bukan filter: tombol filter tidak menyala.
    expect(_filterColor(tester), pageSurface);

    // Tiket contoh dibuat jauh sebelum hari ini.
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.widgetWithText(ChoiceChip, 'Hari ini'));
    await _tapVisible(tester, find.byKey(const ValueKey('filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada yang cocok'), findsOneWidget);
    expect(_filterColor(tester), blue);

    await tester.tap(find.text('Hapus filter').last);
    await tester.pumpAndSettle();
    expect(find.text('Penggantian keyboard'), findsOneWidget);
    expect(
      top('Printer administrasi offline'),
      lessThan(top('Penggantian keyboard')),
    );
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

    final backend = FakeBackend();
    await tester.pumpWidget(MyApp(api: backend.client()));
    expect(
      find.byKey(const ValueKey('animated-splash-screen')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('splash-logo')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('animated-splash-screen')), findsNothing);
    // Header biru bergelombang berisi logo di atas, form mengisi sisanya.
    expect(find.byKey(const ValueKey('auth-hero')), findsOneWidget);
    expect(find.byKey(const ValueKey('auth-logo')), findsOneWidget);
    final hero = tester.getRect(find.byKey(const ValueKey('auth-hero')));
    expect(hero.width, 360);
    expect(hero.top, 0);
    final sheet = tester.getRect(find.byKey(const ValueKey('auth-sheet')));
    expect(sheet.top, closeTo(hero.bottom, 0.5));
    expect(sheet.bottom, 640);
    expect(find.text('Version 1.0.0'), findsOneWidget);

    // Validasi dan kesalahan login.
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
    expect(find.text('NIK atau kata sandi salah'), findsOneWidget);
    expect(find.text('Kesalahan server'), findsNothing);

    await tester.enterText(fields.last, FakeBackend.password);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('processing-loading-screen')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('processing-loading-screen')),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsNothing,
    );
    await _pumpProcessing(tester);

    // Beranda: tombol plus membuka pilihan unit dari metadata, termasuk
    // Building & Facility.
    expect(find.byKey(const ValueKey('create-unit-ICT')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('create-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('create-unit-ICT')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('create-unit-Building & Facility')),
      findsOneWidget,
    );
    expect(find.text('Pinjam barang'), findsOneWidget);
    // Tombol kembali menutup menu, bukan aplikasi.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('create-unit-ICT')), findsNothing);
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
    // Judul halaman dan label tab memakai nama unit.
    expect(find.text('Tugas ICT'), findsNWidgets(2));
    expect(find.text('WO-0103'), findsOneWidget);
    expect(find.text('WO-0105'), findsNothing);
    expect(_filterColor(tester), navy);

    await _openTab(tester, 'Beranda');
    final navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.indicatorColor, Colors.transparent);
    expect(navigation.height, 64);
    // Tab kelima, Pinjam, untuk semua pengguna.
    expect(navigation.destinations, hasLength(5));

    // Tiket saya: tiket dan laporan Building & Facility dari /my-requests.
    await _openTab(tester, 'Tiket');
    expect(find.text('Tiket saya'), findsOneWidget);
    // Kartu ringkasan hanya di Beranda; status disaring lewat tombol filter.
    expect(find.text('Total tiket'), findsNothing);
    expect(
      tester
          .widget<SliverPersistentHeader>(find.byType(SliverPersistentHeader))
          .pinned,
      isTrue,
    );
    expect(find.text(_shown('2026-12-02T02:15:00Z')), findsOneWidget);
    final requestCard = find.byKey(const ValueKey('request-card-3'));
    expectOnlyStatusIcons(requestCard);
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
    // Jumlah hanya ada di kelompok "Tampilkan" daftar tugas.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('filter-status-done')),
        matching: find.text('1'),
      ),
      findsNothing,
    );
    await _tapVisible(tester, find.byKey(const ValueKey('filter-status-done')));
    await _tapVisible(tester, find.byKey(const ValueKey('filter-apply')));
    await tester.pumpAndSettle();
    expect(_filterColor(tester), blue);
    expect(find.text('Penggantian keyboard'), findsOneWidget);
    expect(find.text('Printer administrasi offline'), findsNothing);

    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.byKey(const ValueKey('filter-status-all')));
    await _tapVisible(
      tester,
      find.widgetWithText(ChoiceChip, 'Building & Facility'),
    );
    await _tapVisible(tester, find.byKey(const ValueKey('filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('AC ruang tunggu tidak dingin'), findsOneWidget);
    expect(find.text('Printer administrasi offline'), findsNothing);

    await tester.tap(find.byTooltip('Filter status dan kategori'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.byKey(const ValueKey('filter-status-all')));
    await _tapVisible(tester, find.widgetWithText(ChoiceChip, 'Semua').last);
    await _tapVisible(tester, find.byKey(const ValueKey('filter-apply')));
    await tester.pumpAndSettle();

    // Buat tiket: kategori dari metadata, dikirim ke POST /tickets.
    // Tombol plus sama dengan Beranda dan tetap di tempat saat digulir.
    final createButton = find.byKey(const ValueKey('create-menu'));
    final createButtonPosition = tester.getTopLeft(createButton);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(createButton), createButtonPosition);
    Future<void> openUnit(String unit) async {
      await tester.tap(createButton);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('create-unit-$unit')));
      await tester.pumpAndSettle();
      expect(find.text('Pilih layanan'), findsOneWidget);
    }

    await openUnit('Building & Facility');
    expect(find.text('Laporkan kerusakan'), findsOneWidget);
    await tester.tap(find.byType(BackCircleButton));
    await tester.pumpAndSettle();
    await openUnit('ICT');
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
        matching: find.text('Belum ditunjuk'),
      ),
      findsOneWidget,
    );
    for (final text in ['Petugas', 'Departemen tujuan', 'ICT']) {
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('request-card-200')),
          matching: find.text(text),
        ),
        findsOneWidget,
        reason: text,
      );
    }

    // Header tersemat bisa menutupi kartu; geser kartu ke tengah dulu.
    await tester.ensureVisible(find.text('Lampu ruang tunggu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lampu ruang tunggu'));
    await tester.pumpAndSettle();
    expect(find.text('Detail'), findsOneWidget);
    expect(
      find.text('Lampu berkedip dan perlu diperiksa sebelum jam operasional.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.byIcon(Icons.image_outlined),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(_badge(0, 'gambar'), findsOneWidget);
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
    expect((requestBubble.decoration! as BoxDecoration).color, blue);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    // Tugas saya: detail dari server, lampiran gambar dan riwayat.
    await _openTab(tester, 'Tugas ICT');
    expect(find.text('Total tugas'), findsNothing);
    expect(find.text(_shown('2026-12-02T01:05:00Z')), findsOneWidget);
    for (final text in [
      'WO-0104',
      'Pengirim',
      'Kartika Putri',
      'Sumber Daya Manusia',
      'Petugas',
      'Staf Helpdesk',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('request-card-104')),
          matching: find.text(text),
        ),
        findsOneWidget,
        reason: text,
      );
    }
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
    expect(_badge(3, 'gambar'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('attachment-image')),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('pesan-kesalahan.png'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('attachment-image')));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('2 / 3 gambar'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup lampiran'));
    await tester.pumpAndSettle();
    await _openOptions(tester);
    await tester.tap(find.text('Chat dengan pengirim'));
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
    expect((taskBubble.decoration! as BoxDecoration).color, navy);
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

  testWidgets('Chat memuat pesan lama per 50 saat digulir ke atas', (
    tester,
  ) async {
    final backend = FakeBackend();
    final start = DateTime.now().toUtc().subtract(const Duration(hours: 3));
    backend.messages[3] = [
      for (var id = 1; id <= 120; id++)
        {
          'id': id,
          'user': {'id': id.isEven ? 1 : 7, 'name': 'Pengirim'},
          'body': 'Pesan $id',
          'body_html': null,
          'attachments': [],
          'created_at': start.add(Duration(minutes: id)).toIso8601String(),
        },
    ];
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: RequestChatPage(
          controller: controller,
          ticket: controller.findTicket('ticket-3')!,
          isAssignedTask: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pesan 120'), findsOneWidget);
    expect(backend.messageRequests, [null]);

    final list = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    // Gulir ke atas sampai pesan pertama; pesan lama dimuat di tengah jalan.
    await tester.scrollUntilVisible(
      find.text('Pesan 1'),
      // Daftar terbalik: maju berarti ke pesan yang lebih lama.
      600,
      scrollable: list,
      maxScrolls: 200,
    );
    expect(find.text('Pesan 1'), findsOneWidget);
    expect(backend.messageRequests, [null, 71, 21]);
    // Semua sudah dimuat: tombol tidak ada lagi.
    expect(find.text('Muat pesan sebelumnya'), findsNothing);
  });

  testWidgets(
    'Beranda merangkum lima tugas terbaru dan menampilkan Semua tugas jika ada lebih',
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
      for (final title in [
        'Siapkan akses aplikasi untuk staf baru',
        'Periksa koneksi komputer ruang rapat',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('latest-assignment-list')))
            .dy,
        greaterThan(tester.getBottomLeft(find.text('Tugas ICT').first).dy),
      );
      expect(find.text('Andi Wijaya'), findsOneWidget);
      expect(find.text('Administrasi'), findsOneWidget);
      // Tiket saya: departemen tujuannya tertulis di kartu.
      expect(find.text('Departemen tujuan'), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(TicketCard),
          matching: find.text('Building & Facility'),
        ),
        findsOneWidget,
      );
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
      for (final id in [104, 106, 107, 108, 109]) {
        expect(
          find.text('WO-${id.toString().padLeft(4, '0')}'),
          findsOneWidget,
        );
      }
      expect(find.text('WO-0103'), findsNothing);
      expect(find.text('WO-0105'), findsNothing);
      expect(find.textContaining('terbaru dari'), findsNothing);
      expect(find.text('Semua tugas'), findsOneWidget);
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

  testWidgets('Beranda staf: statistik unit lalu statistik miliknya sendiri', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 5000);
    addTearDown(tester.view.reset);
    final controller = await _signedIn(FakeBackend());
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          controller: controller,
          onNavigate: (destination, {filter}) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final unit = find.byKey(const ValueKey('dashboard-section'));
    final mine = find.byKey(const ValueKey('my-statistics'));
    expect(unit, findsOneWidget);
    expect(mine, findsOneWidget);
    expect(
      tester.getTopLeft(mine).dy,
      greaterThan(tester.getBottomLeft(unit).dy),
    );
    for (final text in ['Peminjaman saya', 'Departemen tujuan tiket']) {
      expect(
        find.descendant(of: mine, matching: find.text(text)),
        findsOneWidget,
      );
    }
    expect(find.text('Tiket per bulan'), findsNothing);
  });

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
    expect(find.textContaining('Belum ada tugas'), findsNothing);
    expect(controller.assignedTickets, isEmpty);
  });

  testWidgets('Pemohon: ringkasan di Beranda, tanpa tab tugas, tombol plus', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final backend = FakeBackend(role: 'requester');
    await tester.pumpWidget(MyApp(api: backend.client()));
    await tester.pumpAndSettle();
    await _login(tester);

    List<String> tabs() => [
      for (final label in ['Beranda', 'Tiket', 'Tugas', 'Pinjam', 'Profil'])
        if (find
            .descendant(
              of: find.byType(NavigationBar),
              matching: find.textContaining(label),
            )
            .evaluate()
            .isNotEmpty)
          label,
    ];
    expect(tabs(), ['Beranda', 'Tiket', 'Pinjam', 'Profil']);

    // Tiga tiket contoh milik pemohon: satu per status.
    expect(find.byKey(const ValueKey('my-ticket-overview')), findsOneWidget);
    for (final status in ['open', 'active', 'done']) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('home-status-$status')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    }
    expect(backend.dashboardRequests, isEmpty);
    final addStyle = tester.getRect(find.byType(AddButton));

    // Statistik di bawah berisi milik sendiri, bukan statistik unit.
    await tester.tap(find.byTooltip('Lihat statistik'));
    await tester.pumpAndSettle();
    expect(find.text('Statistik saya').hitTestable(), findsOneWidget);
    expect(find.text('Departemen tujuan tiket'), findsOneWidget);
    expect(find.byKey(const ValueKey('my-loan-ring')), findsOneWidget);
    expect(find.text('Tiket per bulan'), findsNothing);
    expect(find.byKey(const ValueKey('dashboard-section')), findsNothing);

    await _tapVisible(tester, find.byKey(const ValueKey('home-status-done')));
    await tester.pumpAndSettle();
    expect(find.text('Tiket saya'), findsOneWidget);
    expect(find.text('Penggantian keyboard'), findsOneWidget);
    expect(find.text('Printer administrasi offline'), findsNothing);

    // Indeks bilah bergeser tanpa tab tugas; Pinjam tetap membuka Pinjam.
    await _openTab(tester, 'Pinjam');
    expect(find.byKey(const ValueKey('loan-borrow-card')), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    // Tombol yang sama, di tempat yang sama dengan Beranda.
    expect(tester.getRect(find.byType(AddButton)), addStyle);
    await tester.tap(find.byKey(const ValueKey('loan-add')));
    await tester.pumpAndSettle();
    expect(find.text('Pilih barang yang akan dipinjam'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await _openTab(tester, 'Profil');
    // Angka tiket, tugas, dan pinjaman ada di tabnya masing-masing.
    expect(find.text('Informasi pribadi'), findsOneWidget);
    expect(find.text('Tiket berjalan'), findsNothing);
    expect(tester.takeException(), isNull);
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
    final editSheet = tester.widget<ClipRSuperellipse>(
      find.ancestor(
        of: find.byKey(const ValueKey('profile-edit-sheet')),
        matching: find.byType(ClipRSuperellipse),
      ),
    );
    expect(
      editSheet.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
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
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, keluar'));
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
    await _openTab(tester, 'Tugas ICT');
    await tester.tap(find.text('Periksa koneksi komputer ruang rapat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ambil tugas'));
    await _pumpProcessing(tester);
    expect(backend.tickets[103]!['status'], 'in_progress');
    expect(find.text('Diproses'), findsWidgets);
    await _openOptions(tester);
    expect(find.text('Lepas tugas'), findsOneWidget);
    await _closeSheet(tester);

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

  testWidgets('Laporan Building & Facility wajib berlokasi dan berfoto', (
    tester,
  ) async {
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
    // Deskripsi, ruangan, dan lantai.
    expect(find.text('Bagian ini wajib diisi.'), findsNWidgets(3));
    expect(find.text('Tambahkan minimal satu foto.'), findsOneWidget);
  });

  testWidgets('Foto di form dan halaman tinjau bisa diperbesar', (
    tester,
  ) async {
    _tallView(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const picker = MethodChannel('plugins.flutter.io/image_picker');
    final messenger = tester.binding.defaultBinaryMessenger;
    // Berkas sungguhan, karena foto dibaca dari penyimpanan HP.
    final icon = File('assets/images/helpdesk_logo_icon.png').absolute.path;
    messenger.setMockMethodCallHandler(picker, (_) async => [icon, icon]);
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));
    final controller = await _signedIn(FakeBackend());
    addTearDown(controller.dispose);
    final facility = controller.serviceUnits.firstWhere((u) => u.isFacility);
    await tester.pumpWidget(
      _withProcessing(
        ServiceFormPage(
          controller: controller,
          unit: facility,
          service: facility.services.single,
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in ['Deskripsi', 'Ruangan', 'Lantai']) {
      await tester.enterText(
        find.widgetWithText(TextFormField, label),
        'Isian $label',
      );
    }
    await tester.tap(find.byKey(const ValueKey('pick-request-images')));
    await tester.pumpAndSettle();
    // Di form pun foto bisa diperbesar sebelum ditinjau.
    final formPhoto = find.byTooltip('Perbesar gambar 1');
    await tester.ensureVisible(formPhoto);
    await tester.tap(formPhoto);
    await tester.pumpAndSettle();
    expect(find.text('1 / 2 gambar'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup lampiran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tinjau laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Kirim laporan'), findsOneWidget);
    expect(_badge(2, 'gambar'), findsOneWidget);
    final shown = find.byKey(const ValueKey('attachment-image-content'));
    // Pembacaan berkas berjalan di luar waktu semu tes.
    for (var i = 0; i < 50 && shown.evaluate().length < 2; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
    }
    expect(shown, findsNWidgets(2));

    await tester.tap(find.byTooltip('Perbesar gambar 2'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2 gambar'), findsOneWidget);
    final viewer = find.byType(InteractiveViewer);
    final zoom = tester
        .widget<InteractiveViewer>(viewer)
        .transformationController!;

    // Cubit untuk memperbesar; geseran sesudahnya tidak berpindah foto.
    final center = tester.getCenter(viewer);
    final left = await tester.startGesture(center - const Offset(40, 0));
    final right = await tester.startGesture(center + const Offset(40, 0));
    await left.moveBy(const Offset(-80, 0));
    await right.moveBy(const Offset(80, 0));
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(zoom.value.getMaxScaleOnAxis(), greaterThan(1.5));
    await tester.drag(viewer, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2 gambar'), findsOneWidget);

    zoom.value = Matrix4.identity();
    await tester.drag(viewer, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2 gambar'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup lampiran'));
    await tester.pumpAndSettle();
    expect(find.text('Kirim laporan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Foto progres dan serah terima bisa diperbesar sebelum dikirim', (
    tester,
  ) async {
    _tallView(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const picker = MethodChannel('plugins.flutter.io/image_picker');
    final messenger = tester.binding.defaultBinaryMessenger;
    final icon = File('assets/images/helpdesk_logo_icon.png').absolute.path;
    messenger.setMockMethodCallHandler(
      picker,
      (call) async => call.method == 'pickImage' ? icon : [icon, icon],
    );
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));

    Future<void> openAndClose(String tooltip, String count) async {
      // Menekan tepat di tengah foto tidak boleh mengenai tombol hapus.
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      expect(find.text(count), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup lampiran'));
      await tester.pumpAndSettle();
    }

    final facility = await _signedIn(FakeBackend(departmentId: 8));
    addTearDown(facility.dispose);
    await tester.pumpWidget(
      _withProcessing(
        RequestDetailPage(
          controller: facility,
          ticket: facility.findTicket('facility-6')!,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _openOptions(tester, 'Kelola work order');
    await tester.tap(find.text('Kirim progres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    await openAndClose('Perbesar gambar 2', '2 / 2 gambar');
    await tester.tap(find.byTooltip('Hapus foto 2'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hapus foto 2'), findsNothing);
    expect(find.byTooltip('Hapus foto 1'), findsOneWidget);

    final it = await _signedIn(FakeBackend());
    addTearDown(it.dispose);
    // Buang layar tadi beserta lembar progres yang masih terbuka.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _withProcessing(LoanDetailPage(controller: it, id: 51)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Foto serah terima'), findsNothing);
    await tester.tap(find.text('Serahkan barang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Foto peminjam'));
    await tester.pumpAndSettle();
    await openAndClose('Perbesar gambar 1', '1 / 1 gambar');
    // Foto dibaca dari berkas sungguhan, di luar waktu semu tes.
    await tester.tap(find.text('Konfirmasi serah terima'));
    final card = find.text('Foto serah terima');
    for (var i = 0; i < 50 && card.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pumpAndSettle();
    expect(find.text('Dipinjam'), findsWidgets);
    expect(card, findsOneWidget);
    expect(
      find.byKey(const ValueKey('attachment-image-content')),
      findsOneWidget,
    );
    await openAndClose('Perbesar gambar 1', '1 / 1 gambar');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Foto serah terima tidak tampil untuk peminjam', (tester) async {
    final backend = FakeBackend(role: 'requester');
    backend.loans[50]!['handover_photo_id'] = 77;
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(LoanDetailPage(controller: controller, id: 50)),
    );
    await tester.pumpAndSettle();
    expect(controller.findLoan(50)!.handoverPhoto, isNotNull);
    expect(find.text('Pelatihan staf baru'), findsOneWidget);
    expect(find.text('Foto serah terima'), findsNothing);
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
    // Jumlah barang terpilih tampil sebagai badge di tombol.
    expect(_badge(2, 'barang'), findsOneWidget);
    await tester.tap(find.text('Ajukan peminjaman'));
    await tester.pumpAndSettle();

    // Tombol di katalog bertulisan sama; yang di lembar isian paling atas.
    final submit = find.widgetWithText(FilledButton, 'Ajukan peminjaman').last;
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
    expect(find.text('Menunggu'), findsOneWidget);

    // Tunggu pop-up hilang dulu.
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
    await _choose(tester, 'Kondisi barang', 'Rusak');
    await tester.tap(find.text('Konfirmasi pengembalian'));
    await tester.pumpAndSettle();
    expect(backend.loans[50]!['status'], 'returned');
    expect(backend.assets[1]!['status'], 'maintenance');
    expect(find.text('Dikembalikan'), findsWidgets);
    expect(find.text('Rusak'), findsOneWidget);
    expect(find.text('Terima pengembalian'), findsNothing);
  });

  testWidgets('Staf IT menyaring peminjaman lewat tombol filter', (
    tester,
  ) async {
    _tallView(tester);
    final controller = await _signedIn(FakeBackend());
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(
        LoanTabPage(controller: controller, onNavigate: (_, {filter}) {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoanCard), findsNWidgets(2));
    // Kartu per barang: nama dari server, jumlah siap dari total unit.
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label ==
                'Laptop Dell Latitude: 1 dari 1 unit siap dipinjam',
      ),
      findsOneWidget,
    );
    expect(find.text('dari 1 unit dimiliki'), findsWidgets);

    await tester.tap(find.byTooltip('Filter status peminjaman'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.widgetWithText(ChoiceChip, 'Menunggu'));
    // Ringkasan stok dari /assets ikut tampil di tab.
    expect(find.byKey(const ValueKey('loan-stock-card')), findsOneWidget);
    await _tapVisible(tester, find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('Filter: Menunggu'), findsOneWidget);
    expect(find.byType(LoanCard), findsOneWidget);
  });

  testWidgets(
    'Tab Pinjam: pengguna biasa hanya melihat pinjaman dan stok siap',
    (tester) async {
      _tallView(tester);
      final controller = await _signedIn(FakeBackend(departmentId: 3));
      addTearDown(controller.dispose);
      expect(controller.isItStaff, isFalse);
      expect(controller.isFacilityStaff, isFalse);
      await tester.pumpWidget(
        _withProcessing(
          LoanTabPage(controller: controller, onNavigate: (_, {filter}) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).destinations,
        hasLength(5),
      );
      // Tanpa grafik stok dan pengelolaan; hanya ajakan, pinjaman, barang siap.
      expect(find.byKey(const ValueKey('loan-borrow-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('loan-stock-card')), findsNothing);
      expect(find.byTooltip('Filter status peminjaman'), findsNothing);
      expect(find.text('Pinjaman saya'), findsOneWidget);
      expect(find.text('Siap dipinjam'), findsOneWidget);
      // Dikelompokkan menurut nama barang dari server, bukan jenis tebakan.
      expect(find.text('Proyektor Epson'), findsOneWidget);
    },
  );

  testWidgets('Tab Pinjam staf B&F: ringkasan inventaris unit sendiri', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend(departmentId: 8);
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(
        LoanTabPage(controller: controller, onNavigate: (_, {filter}) {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('facility-stock-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('loan-stock-card')), findsNothing);
    expect(find.text('dari 3'), findsOneWidget);
    // Jumlah per perusahaan dari server; yang kosong tidak ditampilkan.
    expect(find.text('3 barang'), findsOneWidget);
    expect(find.text('IVF'), findsNothing);
    // Barang ICT tetap bisa dipinjam dan pinjaman sendiri tetap terlihat.
    expect(find.text('Pinjam barang ICT'), findsOneWidget);
    expect(find.text('Pinjaman saya yang berjalan'), findsOneWidget);

    // Baris rusak menyaring daftar; ringkasannya tetap seluruh inventaris.
    await tester.tap(find.byKey(const ValueKey('facility-damaged')));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RecordCard &&
            '${widget.cardKey}'.contains('facility-asset-'),
      ),
      findsOneWidget,
    );
    expect(find.text('AC Split 2 PK'), findsOneWidget);
    expect(find.text('dari 3'), findsOneWidget);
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

    await tester.ensureVisible(find.byKey(const ValueKey('inventory-asset-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('inventory-asset-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai dalam perawatan'));
    await tester.pumpAndSettle();
    expect(backend.assets[3]!['status'], 'maintenance');
    await tester.tap(find.byTooltip('Filter status barang'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.widgetWithText(ChoiceChip, 'Perawatan'));
    await _tapVisible(tester, find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('inventory-asset-3')), findsOneWidget);
    expect(find.text('Dipinjam Staf Helpdesk'), findsNothing);
  });

  testWidgets('Staf IT menambah barang; kode ganda ditolak server', (
    tester,
  ) async {
    final backend = FakeBackend();
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(AssetInventoryPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah barang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan barang'));
    await tester.pumpAndSettle();
    expect(find.text('Bagian ini wajib diisi.'), findsNWidgets(2));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'IT-002');
    await tester.enterText(fields.at(1), 'Tablet Samsung');
    await tester.tap(find.text('Simpan barang'));
    await tester.pumpAndSettle();
    expect(find.text('Kode sudah dipakai.'), findsOneWidget);

    await tester.enterText(fields.at(0), 'IT-010');
    await tester.tap(find.text('Simpan barang'));
    await tester.pumpAndSettle();
    expect(
      backend.assets.values.where((asset) => asset['code'] == 'IT-010'),
      hasLength(1),
    );
    // Daftar dimuat ulang; barang baru ada di akhir daftar.
    await tester.pump(const Duration(seconds: 5));
    await tester.scrollUntilVisible(
      find.text('Tablet Samsung'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Tablet Samsung'), findsOneWidget);
  });

  testWidgets('Staf Building & Facility mengelola inventaris', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1400);
    addTearDown(tester.view.reset);
    final backend = FakeBackend(departmentId: 8);
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    expect(controller.isFacilityStaff, isTrue);
    expect(controller.isItStaff, isFalse);
    await tester.pumpWidget(
      _withProcessing(FacilityInventoryPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    // Ekspor berupa tombol bulat sejajar dan sebesar tombol filter.
    final exportButton = tester.getRect(find.byTooltip('Ekspor CSV'));
    final filterButton = tester.getRect(find.byTooltip('Filter inventaris'));
    expect(exportButton.size, filterButton.size);
    expect(exportButton.center.dy, filterButton.center.dy);

    // Halaman pertama, lalu muat sisanya.
    expect(find.byType(RecordCard), findsNWidgets(2));
    expect(find.textContaining('Menampilkan'), findsNothing);
    await tester.tap(find.text('Muat lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Genset 500 kVA'), findsOneWidget);
    expect(find.text('Muat lagi'), findsNothing);

    // Kondisi disaring dari lembar filter; daftar dimuat ulang dari server
    // dan tombol filter ditandai aktif.
    await tester.tap(find.byTooltip('Filter inventaris'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.widgetWithText(ChoiceChip, 'Rusak'));
    await _tapVisible(tester, find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('AC Split 2 PK'), findsOneWidget);
    expect(find.text('AC Split 1.5 PK'), findsNothing);
    expect(
      (tester
                  .widget<Container>(
                    find.byKey(const ValueKey('facility-filter-button')),
                  )
                  .decoration!
              as BoxDecoration)
          .color,
      accentBlue,
    );
    await tester.tap(find.byTooltip('Filter inventaris'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Atur ulang'));
    await tester.pumpAndSettle();

    // Tambah: nomor inventaris ganda ditolak, lalu diperbaiki.
    await tester.tap(find.text('Tambah barang'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'BF/CLM/AC/001');
    await tester.enterText(fields.at(1), 'Kipas angin');
    await tester.tap(find.text('Simpan barang'));
    await tester.pumpAndSettle();
    expect(find.text('Nomor inventaris sudah dipakai.'), findsOneWidget);
    await tester.enterText(fields.at(0), 'BF/CLM/FAN/001');
    await tester.tap(find.text('Simpan barang'));
    await tester.pumpAndSettle();
    final added = backend.facilityAssets.values.last;
    expect(added['name'], 'Kipas angin');
    expect(added['company'], 'CLM');
    expect(added['condition'], 'good');

    // Tunggu pop-up hilang dulu.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Ubah kondisi menjadi Dihapuskan.
    await tester.tap(find.text('AC Split 1.5 PK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah data'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Baik'));
    await tester.tap(find.text('Baik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dihapuskan').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(backend.facilityAssets[1]!['condition'], 'disposed');
    expect(backend.facilityAssets[1]!['brand'], 'Panasonic');
    expect(find.text('Dihapuskan'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Hapus barang.
    await tester.tap(find.text('Hapus barang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus barang').last);
    await tester.pumpAndSettle();
    expect(backend.facilityAssets.containsKey(1), isFalse);
    expect(find.text('Inventaris Building & Facility'), findsOneWidget);
  });

  testWidgets('Inventaris Building & Facility ditolak untuk unit lain', (
    tester,
  ) async {
    final controller = await _signedIn(FakeBackend());
    addTearDown(controller.dispose);
    expect(controller.isFacilityStaff, isFalse);
    await tester.pumpWidget(
      MaterialApp(home: FacilityInventoryPage(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Inventaris gagal dimuat'), findsOneWidget);
  });

  testWidgets('Petugas B&F mengambil, mengirim progres, dan menyelesaikan', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend(departmentId: 8);
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    // Tugas saya: yang terbuka dan yang sedang saya kerjakan. Laporan
    // sendiri (id 2) dan yang selesai dikerjakan orang lain tidak.
    expect(
      controller.assignedTickets.where((t) => t.isFacility).map((t) => t.id),
      unorderedEquals([5, 6]),
    );

    await tester.pumpWidget(
      _withProcessing(
        RequestDetailPage(
          controller: controller,
          ticket: controller.findTicket('facility-5')!,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil work order'));
    await tester.pumpAndSettle();

    final take = find.text('Ambil dan mulai kerjakan');
    await tester.tap(take);
    await tester.pumpAndSettle();
    expect(find.text('Bagian ini wajib diisi.'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('facility-take-sheet')),
        matching: find.widgetWithText(TextFormField, 'Catatan awal'),
      ),
      'Ganti lampu sore ini.',
    );
    await tester.tap(take);
    await tester.pumpAndSettle();
    expect(find.text('Pilih skala pekerjaan.'), findsOneWidget);

    await _choose(tester, 'Jenis pekerjaan', 'Corrective');
    await _choose(tester, 'Skala', 'Kecil');
    // Lingkup boleh diketik bebas atau dipilih dari panahnya.
    await tester.tap(find.byTooltip('Pilihan lingkup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listrik').last);
    await tester.pumpAndSettle();
    await tester.tap(take);
    await tester.pumpAndSettle();
    final job = backend.jobs[5]!;
    expect(job['status'], 'in_progress');
    expect(job['job_type'], 'Corrective');
    expect(job['scale'], 'minor');
    expect(job['scope'], 'Listrik');
    expect(find.text('Tugas diambil'), findsOneWidget);
    expect(find.text('Ganti lampu sore ini.'), findsOneWidget);

    await tester.tap(find.text('Selesaikan'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('facility-update-sheet')),
        matching: find.byType(TextFormField),
      ),
      'Lampu sudah diganti.',
    );
    await tester.tap(find.text('Tandai selesai'));
    await tester.pumpAndSettle();
    expect(job['status'], 'done');
    expect(find.text('Status: Selesai'), findsOneWidget);
    expect(find.text('Buka kembali'), findsOneWidget);
    // Riwayat hanya menampilkan aktivitas terbaru sampai judulnya diketuk.
    final toggle = find.byKey(const ValueKey('history-toggle'));
    expect(find.text('Tugas diambil'), findsNothing);
    await _tapVisible(tester, toggle);
    await tester.pumpAndSettle();
    expect(find.text('Status: Selesai'), findsOneWidget);
    expect(find.text('Tugas diambil'), findsOneWidget);
    expect(find.text('Laporan dibuat'), findsOneWidget);
    await _tapVisible(tester, toggle);
    await tester.pumpAndSettle();
    expect(find.text('Tugas diambil'), findsNothing);
    // Ketiga langkah memakai satu warna: warna status saat ini.
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CircleAvatar &&
            widget.backgroundColor == vivid(TicketStatus.done.color),
      ),
      findsNWidgets(3),
    );
  });

  testWidgets('Staf B&F mengubah data dan melihat foto progres', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend(departmentId: 8);
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(
        RequestDetailPage(
          controller: controller,
          ticket: controller.findTicket('facility-6')!,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kabel diganti sebagian.'), findsOneWidget);
    await _openOptions(tester, 'Kelola work order');
    expect(find.text('Kirim progres'), findsOneWidget);
    await _closeSheet(tester);

    // Foto progres di riwayat bisa diperbesar.
    final historyPhoto = find.byTooltip('Perbesar gambar 1');
    await tester.ensureVisible(historyPhoto);
    await tester.tap(historyPhoto);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('progres.png'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup lampiran'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Kelola work order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah data work order'));
    await tester.pumpAndSettle();
    final description = find.widgetWithText(TextFormField, 'Deskripsi');
    await tester.enterText(description, '');
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(find.text('Bagian ini wajib diisi.'), findsOneWidget);
    await tester.enterText(description, 'Stop kontak ruang perawat longgar');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Analisis (opsional)'),
      'Kabel aus',
    );
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    final job = backend.jobs[6]!;
    expect(job['analysis'], 'Kabel aus');
    expect(job['status'], 'in_progress');
    expect(job['opened_at'], '2026-12-03T01:00:00.000000Z');
    expect(job['scope'], 'Listrik');
    expect(find.text('Kabel aus'), findsOneWidget);
  });

  test('Nama berkas unduhan seragam dan tanpa garis miring', () {
    final today = DateTime.now().toIso8601String().split('T').first;
    expect(
      downloadFileName(
        'Form 002',
        details: ['BF/20261217/0006'],
        extension: 'pdf',
      ),
      'Form 002 BF-20261217-0006 $today.pdf',
    );
  });

  testWidgets('Profil Building: daftar lengkap dan ekspor dengan keterangan', (
    tester,
  ) async {
    _tallView(tester);
    final controller = await _signedIn(FakeBackend(departmentId: 8));
    addTearDown(controller.dispose);
    Widget tasks(HelpdeskController controller) => _withProcessing(
      RequestPage(
        controller: controller,
        onNavigate: (_, {filter}) {},
        mode: RequestPageMode.assigned,
      ),
    );
    final setting = ThemeSetting(MemoryThemeStore());
    addTearDown(setting.dispose);
    Widget profile(HelpdeskController controller) => ThemeScope(
      setting: setting,
      child: _withProcessing(
        ProfilePage(
          controller: controller,
          onNavigate: (_, {filter}) {},
          onSignOut: () {},
        ),
      ),
    );
    await tester.pumpWidget(tasks(controller));
    await tester.pumpAndSettle();
    expect(find.text('Semua work order'), findsNothing);
    await tester.pumpWidget(profile(controller));
    await tester.pumpAndSettle();
    // Ekspor ada di dalam halaman "Semua work order".
    expect(find.byTooltip('Ekspor CSV'), findsNothing);
    await tester.tap(find.text('Semua work order'));
    await tester.pumpAndSettle();
    expect(find.byType(TicketCard), findsNWidgets(4));
    await tester.tap(find.byTooltip('Ekspor CSV'));
    await tester.pumpAndSettle();
    expect(find.text('Semua tanggal, sejak awal'), findsOneWidget);
    expect(find.text('4 work order'), findsOneWidget);
    await _choose(tester, 'Status', 'Selesai');
    expect(find.text('1 work order'), findsOneWidget);
    final today = DateTime.now().toIso8601String().split('T').first;
    expect(find.text('Work Order Building Selesai $today.csv'), findsOneWidget);
    expect(find.text('Unduh CSV'), findsOneWidget);

    // Staf ICT tidak punya daftar work order, jadi juga tanpa ekspornya.
    final it = await _signedIn(FakeBackend());
    addTearDown(it.dispose);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(tasks(it));
    await tester.pumpAndSettle();
    expect(find.text('Semua work order'), findsNothing);
    await tester.pumpWidget(profile(it));
    await tester.pumpAndSettle();
    expect(find.text('Lainnya'), findsOneWidget);
    expect(find.text('Semua work order'), findsNothing);
  });

  testWidgets('Semua work order: saring, buka, dan hapus', (tester) async {
    _tallView(tester);
    final backend = FakeBackend(departmentId: 8);
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(FacilityJobsPage(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TicketCard), findsNWidgets(4));

    await tester.tap(find.byTooltip('Filter work order'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.widgetWithText(ChoiceChip, 'Selesai'));
    await _tapVisible(tester, find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.byType(TicketCard), findsNWidgets(1));
    await tester.tap(find.text('Pintu gudang macet'));
    await tester.pumpAndSettle();

    // Bukan petugasnya: tidak bisa membuka kembali, tetapi bisa mengelola.
    expect(find.text('Buka kembali'), findsNothing);
    await tester.tap(find.text('Kelola work order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus work order'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus work order'));
    await tester.pumpAndSettle();
    expect(backend.jobs.containsKey(7), isFalse);
    expect(find.text('Tidak ada work order'), findsOneWidget);
  });

  testWidgets('Pelapor menarik laporan yang belum diambil', (tester) async {
    final backend = FakeBackend();
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await _pushFrom(
      tester,
      RequestDetailPage(
        controller: controller,
        ticket: controller.findTicket('facility-2')!,
        isAssignedTask: false,
      ),
    );
    expect(find.text('Kelola work order'), findsNothing);
    await tester.tap(find.text('Tarik laporan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Tarik laporan'));
    await tester.pumpAndSettle();
    expect(backend.jobs.containsKey(2), isFalse);
    expect(controller.findTicket('facility-2'), isNull);
    expect(find.text('Halaman awal'), findsOneWidget);
  });

  testWidgets('Staf B&F membuat formulir 008 dari isian awal server', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend(departmentId: 8);
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(
        FacilityFormsPage(
          controller: controller,
          job: controller.findTicket('facility-6')!,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('facility-form-1')), findsOneWidget);

    await tester.tap(find.text('Buat formulir'));
    await tester.pumpAndSettle();
    expect(_marked('Isian awal diambil dari BF-0006.', 'BF-0006'), findsOne);
    await tester.tap(
      find.widgetWithText(FilledButton, 'Form 008 · Laporan kerusakan'),
    );
    await tester.pumpAndSettle();
    // Isian awal dari server.
    expect(find.text('Andi Wijaya'), findsOneWidget);
    expect(find.text('Stop kontak ruang perawat longgar'), findsOneWidget);

    final save = find.text('Simpan formulir');
    final location = find.widgetWithText(TextFormField, 'Lokasi');
    await tester.enterText(location, '');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Bagian ini wajib diisi.'), findsOneWidget);
    await tester.enterText(location, 'Koridor');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Pilih unit.'), findsOneWidget);
    await _choose(tester, 'Unit', 'ENG');

    await tester.ensureVisible(find.text('Tambah barang'));
    await tester.tap(find.text('Tambah barang'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Jumlah'), '2 m');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Nama barang wajib diisi.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama barang'),
      'Kabel NYM',
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    final created = backend.facilityForms.values.last;
    expect(created['job_id'], 6);
    expect(created['type'], 'damage');
    final data = created['data'] as Map;
    expect(data['unit'], 'ENG');
    expect(data['chronology'], 'Stop kontak ruang perawat longgar');
    expect(data['items'], [
      {'name': 'Kabel NYM', 'spec': '', 'qty': '2 m', 'extra': ''},
    ]);
    expect(find.text('Form 008 · Laporan kerusakan'), findsNWidgets(2));
  });

  testWidgets('Mengubah formulir menjaga isian lain, lalu menghapusnya', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend(departmentId: 8);
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(
        FacilityFormsPage(
          controller: controller,
          job: controller.findTicket('facility-6')!,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('facility-form-1')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kabel aus'),
      'Kabel aus dan longgar',
    );
    await tester.pumpAndSettle();
    final boxes = find.byType(AppMultiDropdownField<int>);
    await tester.ensureVisible(boxes);
    await tester.pumpAndSettle();
    await tester.tap(boxes);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lampiran 2'));
    await tester.pumpAndSettle();
    expect(find.text('Lampiran 1, Lampiran 2'), findsOneWidget);
    await tester.tap(boxes);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan formulir'));
    await tester.pumpAndSettle();
    final data = backend.facilityForms[1]!['data'] as Map;
    expect(data['analysis'], 'Kabel aus dan longgar');
    expect(data['attachments'], [0, 1]);
    expect(data['signature_note'], 'dipertahankan');
    expect((data['items'] as List).single['name'], 'Stop kontak');

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('facility-form-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus formulir'));
    await tester.pumpAndSettle();
    expect(backend.facilityForms, isEmpty);
    expect(find.text('Belum ada formulir'), findsOneWidget);
  });

  group('Super Admin', () {
    Finder field(String label) => find.widgetWithText(TextFormField, label);

    Future<void> press(WidgetTester tester, Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await _pumpProcessing(tester);
    }

    Future<HelpdeskController> openAdmin(
      WidgetTester tester,
      FakeBackend backend,
      Widget Function(HelpdeskController) page,
    ) async {
      _tallView(tester);
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);
      await _pushFrom(tester, page(controller));
      return controller;
    }

    testWidgets('menyaring dan menambah pengguna', (tester) async {
      final backend = FakeBackend(role: 'super_admin');
      await openAdmin(
        tester,
        backend,
        (controller) => UsersPage(controller: controller),
      );
      expect(find.byType(RecordCard), findsNWidgets(5));
      // Peran dan status hanya ada di lembar filter, tidak di halaman.
      expect(find.byKey(const ValueKey('user-role-staff')), findsNothing);
      Future<void> openFilter() async {
        await tester.tap(find.byTooltip('Filter peran dan status'));
        await tester.pumpAndSettle();
      }

      await openFilter();
      expect(find.widgetWithText(ChoiceChip, 'Staf'), findsOneWidget);
      await _tapVisible(tester, find.byKey(const ValueKey('user-role-staff')));
      await _tapVisible(tester, find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('admin-user-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-user-20')), findsNothing);
      await openFilter();
      await _tapVisible(tester, find.text('Atur ulang'));
      await _tapVisible(
        tester,
        find.byKey(const ValueKey('user-status-inactive')),
      );
      await _tapVisible(tester, find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('admin-user-30')), findsOneWidget);
      expect(find.text('Nonaktif'), findsWidgets);
      expect(find.byKey(const ValueKey('admin-user-2')), findsNothing);

      await tester.tap(find.text('Tambah pengguna'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Nama lengkap'), 'Dewi Anggraini');
      await tester.enterText(field('NIK'), '2026002');
      await _choose(tester, 'Peran', 'Staf');
      await tester.enterText(field('Kata sandi awal'), 'sementara1');
      final save = find.widgetWithText(FilledButton, 'Tambah pengguna');
      await press(tester, save);
      expect(find.text('Staf harus punya departemen.'), findsOneWidget);

      // Staf hanya bisa di unit yang menerima tiket: Keuangan tidak ada.
      await tester.ensureVisible(find.text('Departemen'));
      await tester.tap(find.text('Departemen'));
      await tester.pumpAndSettle();
      expect(find.text('Keuangan'), findsNothing);
      await tester.tap(find.text('ICT').last);
      await tester.pumpAndSettle();
      await press(tester, save);
      expect(find.text('NIK sudah dipakai.'), findsOneWidget);

      await tester.enterText(field('NIK'), '2026040');
      await press(tester, save);
      expect(find.text('Pengguna Dewi Anggraini ditambahkan.'), findsOneWidget);
      final created = backend.adminUsers.values.last;
      expect(created['username'], '2026040');
      expect(created['role'], 'staff');
      expect(created['department_id'], 1);
      expect(created['email'], isNull);
      expect(created['is_active'], isTrue);
    });

    testWidgets('mengubah, menonaktifkan dan menghapus pengguna', (
      tester,
    ) async {
      final backend = FakeBackend(role: 'super_admin');
      await openAdmin(
        tester,
        backend,
        (controller) => UsersPage(controller: controller),
      );

      // Hanya isian yang berubah yang dikirim.
      await tester.tap(find.byKey(const ValueKey('admin-user-20')));
      await tester.pumpAndSettle();
      await tester.enterText(field('Nama lengkap'), 'Kartika P.');
      await press(tester, find.text('Simpan perubahan'));
      expect(backend.lastUserPatch, {'name': 'Kartika P.'});
      expect(find.text('Perubahan disimpan.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Punya riwayat: tidak bisa dihapus, cukup dinonaktifkan.
      await tester.tap(find.byKey(const ValueKey('admin-user-20')));
      await tester.pumpAndSettle();
      await press(
        tester,
        find.widgetWithText(OutlinedButton, 'Hapus pengguna'),
      );
      await press(tester, find.widgetWithText(FilledButton, 'Hapus pengguna'));
      expect(find.textContaining('tidak bisa dihapus'), findsOneWidget);
      expect(backend.adminUsers, contains(20));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('user-form-active')),
      );
      await tester.tap(find.byKey(const ValueKey('user-form-active')));
      await tester.pumpAndSettle();
      await press(tester, find.text('Simpan perubahan'));
      expect(backend.lastUserPatch, {'is_active': false});
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Akun sendiri: peran dan status terkunci, tanpa tombol hapus.
      await tester.tap(find.byKey(const ValueKey('admin-user-1')));
      await tester.pumpAndSettle();
      expect(
        find.text('Peran dan status akun sendiri tidak bisa diubah.'),
        findsOneWidget,
      );
      expect(find.text('Hapus pengguna'), findsNothing);
      await tester.tap(find.byType(BackCircleButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('admin-user-30')));
      await tester.pumpAndSettle();
      await press(
        tester,
        find.widgetWithText(OutlinedButton, 'Hapus pengguna'),
      );
      await press(tester, find.widgetWithText(FilledButton, 'Hapus pengguna'));
      expect(find.text('Pengguna Akun Lama dihapus.'), findsOneWidget);
      expect(backend.adminUsers, isNot(contains(30)));
      expect(find.byKey(const ValueKey('admin-user-30')), findsNothing);
    });

    testWidgets('mengelola departemen', (tester) async {
      final backend = FakeBackend(role: 'super_admin');
      await openAdmin(
        tester,
        backend,
        (controller) => DepartmentsPage(controller: controller),
      );
      expect(find.byType(RecordCard), findsNWidgets(8));
      await press(tester, find.text('Muat lagi'));
      expect(find.byType(RecordCard), findsNWidgets(10));

      // ICT tidak bisa diganti namanya.
      await tester.tap(find.byKey(const ValueKey('admin-department-1')));
      await tester.pumpAndSettle();
      expect(
        find.text('Unit inti aplikasi: namanya tidak bisa diubah.'),
        findsOneWidget,
      );
      expect(find.text('Simpan nama'), findsNothing);
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tambah departemen'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Nama departemen'), 'Keuangan');
      final add = find.widgetWithText(FilledButton, 'Tambah departemen');
      await press(tester, add.last);
      expect(find.text('Nama departemen sudah ada.'), findsOneWidget);
      await tester.enterText(field('Nama departemen'), 'Radiologi');
      await press(tester, add.last);
      expect(find.text('Departemen Radiologi ditambahkan.'), findsOneWidget);
      expect(
        backend.departmentRows.values.map((d) => d['name']),
        contains('Radiologi'),
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('admin-department-21')));
      await tester.pumpAndSettle();
      await tester.enterText(field('Nama departemen'), 'Farmasi');
      await press(tester, find.text('Simpan nama'));
      expect(backend.departmentRows[21]!['name'], 'Farmasi');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Masih punya pengguna: ditolak dengan penjelasan di lembar.
      await tester.tap(find.byKey(const ValueKey('admin-department-3')));
      await tester.pumpAndSettle();
      await press(tester, find.text('Hapus departemen'));
      expect(find.textContaining('masih punya pengguna'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('admin-department-22')));
      await tester.pumpAndSettle();
      await press(tester, find.text('Hapus departemen'));
      expect(backend.departmentRows, isNot(contains(22)));
      expect(find.byKey(const ValueKey('admin-department-22')), findsNothing);
    });

    test('hanya Super Admin yang bisa memuat pengguna', () async {
      final controller = await _signedIn(FakeBackend());
      addTearDown(controller.dispose);
      expect(controller.isSuperAdmin, isFalse);
      await expectLater(
        controller.loadUsers((
          query: null,
          role: null,
          status: UserStatusFilter.all,
        )),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 403)),
      );
    });
  });

  group('Statistik di Beranda', () {
    Finder inSection(String text) => find.descendant(
      of: find.byKey(const ValueKey('dashboard-section')),
      matching: find.text(text),
    );

    Future<void> pumpSection(
      WidgetTester tester,
      HelpdeskController controller,
    ) async {
      _tallView(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        _withProcessing(
          Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [DashboardSection(controller: controller)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('staf IT melihat angka unit, volume dan peminjaman', (
      tester,
    ) async {
      final backend = FakeBackend();
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);
      await pumpSection(tester, controller);

      // Statistik selalu hari ini saja.
      final now = DateTime.now();
      String day(DateTime d) =>
          '${d.year}-${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
      expect(backend.dashboardRequests.single, {
        'from': day(now),
        'to': day(now),
      });
      expect(inSection('Statistik unit'), findsOneWidget);
      expect(inSection('19'), findsOneWidget); // `total` dari server
      expect(inSection('Status tiket'), findsOneWidget);
      expect(inSection('Belum diambil'), findsOneWidget);
      for (final (status, count) in [
        ('Terbuka', '4'),
        ('Diproses', '3'),
        ('Selesai', '12'),
      ]) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey('ring-$status')),
            matching: find.text(count),
          ),
          findsOneWidget,
        );
      }
      expect(inSection('Menunggu'), findsOneWidget);
      expect(inSection('Hari ini'), findsOneWidget);
      expect(inSection('Barang ICT'), findsOneWidget);
      expect(inSection('Tersedia'), findsOneWidget);
      expect(inSection('Work order Building & Facility'), findsOneWidget);
      expect(inSection('Masuk hari ini'), findsOneWidget);

      // Jam tersibuk tertulis; ketuk batang jam 09 untuk membaca angkanya.
      expect(inSection('Paling ramai pukul 08.00: 5 tiket'), findsOneWidget);
      final chart = find.byKey(const ValueKey('dashboard-hour-chart'));
      final box = tester.getRect(chart);
      await tester.tapAt(box.topLeft + Offset(box.width * 9.5 / 24, 60));
      await tester.pumpAndSettle();
      expect(inSection('Pukul 09.00: 2 tiket'), findsOneWidget);
    });

    testWidgets('staf Building & Facility melihat work order dan inventaris', (
      tester,
    ) async {
      final controller = await _signedIn(FakeBackend(departmentId: 8));
      addTearDown(controller.dispose);
      await pumpSection(tester, controller);

      expect(inSection('Statistik work order'), findsOneWidget);
      expect(inSection('Status work order'), findsOneWidget);
      expect(inSection('Kondisi inventaris'), findsOneWidget);
      expect(inSection('Baik'), findsOneWidget);
      expect(inSection('Rusak'), findsOneWidget);
      expect(inSection('Peminjaman barang'), findsNothing);
      expect(find.byKey(const ValueKey('dashboard-hour-chart')), findsNothing);
    });

    test('pemohon tidak memuat statistik', () async {
      final backend = FakeBackend(role: 'requester');
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);
      await controller.loadDashboard();
      expect(backend.dashboardRequests, isEmpty);
      expect(controller.dashboard, isNull);
    });

    test('bentuk balasan lain tetap terbaca', () {
      final stats = dashboardFromJson({
        'data': {
          'counts': [
            {'status': 'open', 'count': 2},
            {'status': 'complete', 'total': 5},
          ],
          'open_tickets': 3,
          'tickets_per_day': {'2026-12-02': 4, '2026-12-01': 1},
          'loans': {'pending': 1, 'due_soon': 2},
        },
      });
      expect(stats.isFacility, isFalse);
      // Status yang tidak disebut server dihitung nol.
      expect(stats.statusCounts, {
        TicketStatus.open: 2,
        TicketStatus.active: 0,
        TicketStatus.done: 5,
      });
      expect(stats.untaken, 3);
      expect(stats.myTasks, isNull);
      // Tanpa rincian per jam, grafiknya tidak ditampilkan.
      expect(stats.hours, isEmpty);
      // Kunci yang belum diterjemahkan tetap ditampilkan.
      expect(stats.loans, [
        (label: 'Menunggu', value: 1),
        (label: 'due soon', value: 2),
      ]);
      expect(dashboardFromJson(const {}).isEmpty, isTrue);
    });
  });

  group('Akun baru dan lupa kata sandi', () {
    Future<void> openLogin(WidgetTester tester, FakeBackend backend) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      _tallView(tester);
      await tester.pumpWidget(MyApp(api: backend.client()));
      await tester.pumpAndSettle();
    }

    Finder field(String label) => find.widgetWithText(TextFormField, label);

    Future<void> press(WidgetTester tester, String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await _pumpProcessing(tester);
    }

    testWidgets('Daftar akun dengan kode email lalu langsung masuk', (
      tester,
    ) async {
      final backend = FakeBackend();
      await openLogin(tester, backend);
      await tester.tap(find.text('Daftar akun'));
      await tester.pumpAndSettle();

      await press(tester, 'Kirim kode verifikasi');
      expect(find.text('NIK berisi 3–30 huruf atau angka.'), findsOneWidget);
      expect(find.text('Isi email yang valid.'), findsOneWidget);

      // NIK yang sudah terdaftar ditolak server di isiannya sendiri.
      await tester.enterText(field('NIK'), FakeBackend.nik);
      await tester.enterText(field('Nama lengkap'), 'Budi Santoso');
      await tester.enterText(field('Email'), 'budi@example.com');
      await press(tester, 'Kirim kode verifikasi');
      expect(find.text('NIK sudah terdaftar.'), findsOneWidget);
      expect(backend.registerCodeRequests, 0);

      await tester.enterText(field('NIK'), '20260001');
      await tester.pump();
      expect(find.text('NIK sudah terdaftar.'), findsNothing);
      await press(tester, 'Kirim kode verifikasi');
      expect(backend.pendingRegistration!['username'], '20260001');
      expect(
        find.text('Kode dikirim ke budi@example.com (15 menit).'),
        findsOneWidget,
      );
      expect(find.text('Kirim ulang (60 dtk)'), findsOneWidget);

      await tester.enterText(field('Kode verifikasi'), '111111');
      await tester.enterText(field('Kata sandi baru'), 'rahasia123');
      await tester.enterText(field('Ulangi kata sandi'), 'rahasia12');
      await press(tester, 'Daftar dan masuk');
      expect(find.text('Kata sandi tidak sama.'), findsOneWidget);

      await tester.enterText(field('Ulangi kata sandi'), 'rahasia123');
      await press(tester, 'Daftar dan masuk');
      expect(find.text('Kode salah. Sisa 4 percobaan.'), findsOneWidget);

      await tester.enterText(
        field('Kode verifikasi'),
        FakeBackend.registerCode,
      );
      await press(tester, 'Daftar dan masuk');
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Daftar akun'), findsNothing);
    });

    testWidgets('Daftar mandiri yang dimatikan server dijelaskan', (
      tester,
    ) async {
      final backend = FakeBackend()..registrationOff = true;
      await openLogin(tester, backend);
      await tester.tap(find.text('Daftar akun'));
      await tester.pumpAndSettle();
      await tester.enterText(field('NIK'), '20260001');
      await tester.enterText(field('Nama lengkap'), 'Budi Santoso');
      await tester.enterText(field('Email'), 'budi@example.com');
      await press(tester, 'Kirim kode verifikasi');
      expect(
        find.textContaining('Pendaftaran mandiri tidak tersedia'),
        findsOneWidget,
      );
    });

    testWidgets('Lupa kata sandi lalu atur ulang dengan tautan dari email', (
      tester,
    ) async {
      final backend = FakeBackend();
      await openLogin(tester, backend);

      // Tombol kembali Android menutup halaman, bukan aplikasi.
      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();
      expect(find.text('Kirim tautan'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Masuk'), findsOneWidget);

      // Tanpa tombol kembali: header dan area form tetap, tautan kembali ke
      // Login.
      final sheet = find.byKey(const ValueKey('auth-sheet'));
      final loginSheet = tester.getRect(sheet);
      for (final link in ['Lupa kata sandi?', 'Daftar akun']) {
        await tester.tap(find.text(link));
        await tester.pumpAndSettle();
        expect(tester.getRect(sheet.last), loginSheet);
        expect(find.byType(BackCircleButton), findsNothing);
        await press(
          tester,
          link == 'Daftar akun'
              ? 'Sudah punya akun? Masuk'
              : 'Kembali ke login',
        );
        await tester.pumpAndSettle();
        expect(find.text('Masuk'), findsOneWidget);
      }

      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();
      await tester.enterText(field('NIK atau email'), FakeBackend.nik);
      await press(tester, 'Kirim tautan');
      expect(backend.forgotRequests, [FakeBackend.nik]);
      expect(find.textContaining('tautan reset sudah dikirim'), findsOneWidget);

      await press(tester, 'Tempel tautan dari email');
      await tester.enterText(field('Tautan dari email'), 'kode-salah');
      await tester.enterText(field('Kata sandi baru'), 'sandibaru123');
      await tester.enterText(field('Ulangi kata sandi'), 'sandibaru123');
      await press(tester, 'Simpan kata sandi');
      expect(find.text('Tempel tautan lengkap dari email.'), findsOneWidget);

      const base = 'http://172.19.10.208/helpdesk/reset-password';
      await tester.enterText(
        field('Tautan dari email'),
        '$base/kedaluwarsa?email=demo%40example.com',
      );
      await press(tester, 'Simpan kata sandi');
      expect(
        find.text('Tautan tidak berlaku atau sudah kedaluwarsa.'),
        findsOneWidget,
      );
      expect(backend.resetPasswordTo, isNull);

      await tester.enterText(
        field('Tautan dari email'),
        '$base/${FakeBackend.resetToken}?email=demo%40example.com',
      );
      await press(tester, 'Simpan kata sandi');
      expect(backend.resetPasswordTo, 'sandibaru123');
      expect(find.text('Masuk'), findsOneWidget);
      expect(
        find.text('Kata sandi diubah. Silakan masuk kembali.'),
        findsOneWidget,
      );
    });
  });

  group('Unggahan yang batal dikirim dihapus dari server', () {
    TicketAttachment photo(String name) => TicketAttachment.file(
      XFile.fromData(Uint8List.fromList([1, 2, 3]), name: name),
    );
    final photos = [photo('a.png'), photo('b.png')];

    test('saat pengiriman progres ditolak', () async {
      final backend = FakeBackend(departmentId: 8);
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);

      // BF-0005 belum diambil siapa pun: server menolak progres (403).
      final error = await controller.postFacilityUpdate(
        controller.findTicket('facility-5')!,
        note: 'Sudah dicek',
        photos: photos,
      );

      expect(error, isNotNull);
      expect(backend.uploads, hasLength(2));
      expect(backend.deletedUploads, unorderedEquals(backend.uploads));
    });

    test('saat unggahan berikutnya gagal', () async {
      final backend = FakeBackend(departmentId: 8)..failUploadAt = 2;
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);

      final error = await controller.postFacilityUpdate(
        controller.findTicket('facility-6')!,
        note: 'Ganti kabel',
        photos: photos,
      );

      expect(error, 'Berkas gagal diunggah.');
      expect(backend.uploads, hasLength(1));
      expect(backend.deletedUploads, backend.uploads);
      expect(
        backend.facilityActivities[6]!.where((a) => a['note'] == 'Ganti kabel'),
        isEmpty,
      );
    });

    test('tidak menghapus unggahan yang berhasil terkirim', () async {
      final backend = FakeBackend(departmentId: 8);
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);

      final error = await controller.postFacilityUpdate(
        controller.findTicket('facility-6')!,
        note: 'Ganti kabel',
        photos: photos,
      );

      expect(error, isNull);
      expect(backend.uploads, hasLength(2));
      expect(backend.deletedUploads, isEmpty);
    });
  });

  test(
    'Aksi tiket tidak menunggu daftar dan rinciannya tidak hilang',
    () async {
      final backend = FakeBackend();
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);
      final gate = Completer<void>();
      backend
        ..metadataRequests = 0
        ..listGate = gate.future;

      // Selesai walau daftar belum dibalas server.
      expect(
        await controller.takeTicket(controller.findTicket('ticket-103')!),
        isNull,
      );
      HelpdeskTicket ticket() => controller.findTicket('ticket-103')!;
      expect(ticket().status, TicketStatus.active);
      expect(ticket().events, isNotEmpty);

      // Daftar yang menyusul hanya ringkasan; riwayatnya tetap ada.
      var reloaded = false;
      controller.addListener(() => reloaded = true);
      gate.complete();
      for (var i = 0; i < 50 && !reloaded; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(reloaded, isTrue);
      expect(ticket().status, TicketStatus.active);
      expect(ticket().events, isNotEmpty);
      expect(controller.loadError, isNull);
      expect(backend.metadataRequests, 0);
    },
  );

  test(
    'Keluar saat daftar masih dimuat di belakang tidak membuat kesalahan',
    () async {
      final backend = FakeBackend();
      final controller = await _signedIn(backend);
      final gate = Completer<void>();
      backend.listGate = gate.future;
      await controller.takeTicket(controller.findTicket('ticket-103')!);
      controller.dispose();
      gate.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    },
  );

  for (final (label, role, departmentId, status) in [
    ('Super Admin', 'super_admin', 1, 'open'),
    ('Staf B&F', 'staff', 8, 'open'),
    ('Pemohon', 'requester', 1, null),
  ]) {
    test('$label membuat laporan Building & Facility', () async {
      final backend = FakeBackend(role: role, departmentId: departmentId);
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);
      final unit = controller.serviceUnits.firstWhere((u) => u.isFacility);
      final created = await controller.createRequest(
        unit,
        unit.services.single,
        (
          title: '',
          description: 'AC bocor',
          location: 'Ruang tunggu',
          floor: '2',
          fields: const {},
          details: const {},
          attachments: [
            TicketAttachment.file(
              XFile.fromData(Uint8List.fromList([1, 2, 3]), name: 'a.png'),
            ),
          ],
        ),
      );
      expect(created.status, TicketStatus.open);
      expect(created.isFacility, isTrue);
      expect(backend.lastFacilityReport!['status'], status);
      expect(backend.deletedUploads, isEmpty);
    });
  }

  testWidgets('Ikut menangani tiket rekan, lalu penuh', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend();
    // Sudah diambil Rina: tetap ada di daftar tugas unit, bukan tugas saya.
    backend.tickets[103]!
      ..['status'] = 'in_progress'
      ..['assignees'] = [
        {'id': 2, 'name': 'Rina Lestari'},
      ];
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    final colleagues = controller.findTicket('ticket-103')!;
    expect(controller.assignedTickets, contains(colleagues));
    expect(controller.isMyTask(colleagues), isFalse);
    expect(controller.isQueued(colleagues), isFalse);
    expect(colleagues.assignee, 'Rina Lestari');

    await tester.pumpWidget(
      _withProcessing(
        RequestDetailPage(
          controller: controller,
          ticket: colleagues,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ikut menangani'));
    await _pumpProcessing(tester);
    expect(backend.tickets[103]!['assignees'], hasLength(2));
    // `max_assignees` = 2: tidak ada tempat untuk rekan lagi.
    await _openOptions(tester);
    expect(find.text('Lepas tugas'), findsOneWidget);
    expect(find.text('Alihkan ke rekan'), findsOneWidget);
    expect(find.text('Tambah rekan'), findsNothing);
  });

  testWidgets('Staf membuka kembali tiket yang diselesaikan rekan', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend();
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    final ticket = controller.findTicket('ticket-103')!;
    backend.tickets[103]!
      ..['status'] = 'complete'
      ..['assignees'] = [
        {'id': 2, 'name': 'Rina Lestari'},
      ];
    await tester.pumpWidget(
      _withProcessing(
        RequestDetailPage(
          controller: controller,
          ticket: ticket,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Buka kembali'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Masih putus.');
    await tester.tap(find.widgetWithText(FilledButton, 'Buka kembali').last);
    await _pumpProcessing(tester);
    expect(backend.tickets[103]!['status'], 'in_progress');
  });

  testWidgets('Petugas menambah rekan ke tiketnya', (tester) async {
    _tallView(tester);
    final backend = FakeBackend();
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(
        RequestDetailPage(
          controller: controller,
          ticket: controller.findTicket('ticket-104')!,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kelola tiket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah rekan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambahkan'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih satu rekan.'), findsOneWidget);
    expect(find.byKey(const ValueKey('add-person-5')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('add-person-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambahkan Rina Lestari'));
    await _pumpProcessing(tester);
    expect(controller.findTicket('ticket-104')!.assigneeIds, [1, 2]);
    expect(
      _marked('Rina Lestari ikut menangani WO-0104.', 'WO-0104'),
      findsOneWidget,
    );
  });

  testWidgets('Staf menunjuk rekan langsung pada tiket Terbuka', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.reset);
    final backend = FakeBackend(
      extraStaff: [
        'Agus Salim',
        'Dewi Anggraini',
        'Fajar Nugroho',
        'Lina Marlina',
        'Yusuf Hakim',
      ],
    );
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await _pushFrom(
      tester,
      RequestDetailPage(
        controller: controller,
        ticket: controller.findTicket('ticket-103')!,
        isAssignedTask: true,
      ),
    );
    expect(find.text('Ambil tugas'), findsOneWidget);
    await _openOptions(tester);
    await tester.tap(find.text('Tunjuk rekan'));
    await tester.pumpAndSettle();
    // Hanya rekan unit tiket yang ditawarkan.
    expect(find.byKey(const ValueKey('add-person-5')), findsNothing);
    await tester.tap(find.text('Tunjuk'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih satu rekan.'), findsOneWidget);
    // Daftar ke bawah menurut abjad, disaring dengan kolom cari.
    expect(
      tester.getTopLeft(find.text('Agus Salim')).dy,
      lessThan(tester.getTopLeft(find.text('Dewi Anggraini')).dy),
    );
    final search = find.byKey(const ValueKey('staff-search'));
    final searchTop = tester.getTopLeft(search);
    await tester.enterText(search, 'tidak ada');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada petugas dengan nama itu.'), findsOneWidget);
    await tester.enterText(search, 'RINA');
    await tester.pumpAndSettle();
    expect(find.text('Agus Salim'), findsNothing);
    expect(tester.getTopLeft(search), searchTop);
    await tester.tap(find.byKey(const ValueKey('add-person-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tunjuk Rina Lestari'));
    await _pumpProcessing(tester);

    expect(backend.tickets[103]!['status'], 'in_progress');
    expect(backend.tickets[103]!['assignees'], [
      {'id': 2, 'name': 'Rina Lestari'},
    ]);
    // Bukan lagi antrean saya: detail ditutup.
    expect(find.text('Halaman awal'), findsOneWidget);
    expect(
      _marked('Rina Lestari ditunjuk menangani WO-0103.', 'WO-0103'),
      findsOneWidget,
    );
    expect(controller.isQueued(controller.findTicket('ticket-103')!), isFalse);
  });

  testWidgets('Pengirim tidak bisa ditunjuk menangani tiketnya sendiri', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend(extraStaff: ['Agus Salim']);
    // Terlihat di server asli 29-12-2026: pengirimnya juga staf ICT.
    backend.tickets[103]!['requester'] = {'id': 2, 'name': 'Rina Lestari'};
    backend.tickets[104]!['requester'] = {'id': 2, 'name': 'Rina Lestari'};
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    // Berlaku untuk tunjuk, tambah, dan alihkan.
    for (final key in ['ticket-103', 'ticket-104']) {
      final names = controller
          .colleaguesFor(controller.findTicket(key)!)
          .map((person) => person.name);
      expect(names, ['Agus Salim']);
    }
  });

  testWidgets('Staf B&F tidak mengambil laporannya sendiri', (tester) async {
    _tallView(tester);
    final backend = FakeBackend(departmentId: 8);
    final job = backend.jobs.values.firstWhere((j) => j['status'] == 'open');
    final key = 'facility-${job['id']}';
    // Bentuk ringkas: hanya id pengirim yang dikirim.
    job
      ..['requester'] = null
      ..['requester_id'] = 1;
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    expect(controller.assignedTickets.any((t) => t.key == key), isFalse);

    final ticket = (await controller.loadFacilityJobs()).rows.firstWhere(
      (t) => t.key == key,
    );
    await tester.pumpWidget(
      _withProcessing(
        RequestDetailPage(
          controller: controller,
          ticket: ticket,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ambil work order'), findsNothing);
    expect(find.text('Kelola work order'), findsOneWidget);
  });

  for (final role in ['staff', 'super_admin']) {
    testWidgets('Mengeluarkan petugas tanpa pengganti ($role)', (tester) async {
      _tallView(tester);
      final backend = FakeBackend(role: role);
      backend.tickets[104]!['assignees'] = [
        {'id': 1, 'name': 'Staf Helpdesk'},
        {'id': 2, 'name': 'Rina Lestari'},
      ];
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _withProcessing(
          RequestDetailPage(
            controller: controller,
            ticket: controller.findTicket('ticket-104')!,
            isAssignedTask: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kelola tiket'));
      await tester.pumpAndSettle();
      if (role == 'staff') {
        expect(find.text('Alihkan ke rekan'), findsOneWidget);
        expect(find.text('Keluarkan petugas'), findsNothing);
        return;
      }
      await tester.tap(find.text('Keluarkan petugas'));
      await tester.pumpAndSettle();
      // Tempat sendiri dilepas lewat "Lepas tugas".
      expect(find.byKey(const ValueKey('remove-person-1')), findsNothing);
      expect(find.byKey(const ValueKey('remove-person-2')), findsOneWidget);
      await tester.tap(find.text('Keluarkan'));
      await _pumpProcessing(tester);
      expect(controller.findTicket('ticket-104')!.assigneeIds, [1]);
      expect(
        _marked('Rina Lestari dikeluarkan dari WO-0104.', 'WO-0104'),
        findsOneWidget,
      );
      expect(find.text('Petugas dikeluarkan'), findsOneWidget);
    });
  }

  testWidgets('Petugas terakhir dikeluarkan: tiket kembali Terbuka', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend(role: 'super_admin');
    backend.tickets[104]!['assignees'] = [
      {'id': 2, 'name': 'Rina Lestari'},
    ];
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _withProcessing(
        RequestDetailPage(
          controller: controller,
          ticket: controller.findTicket('ticket-104')!,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kelola tiket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluarkan petugas'));
    await tester.pumpAndSettle();
    expect(find.textContaining('kembali Terbuka'), findsOneWidget);
    await tester.tap(find.text('Keluarkan'));
    await _pumpProcessing(tester);
    expect(backend.tickets[104]!['status'], 'open');
    expect(find.text('Ambil tugas'), findsOneWidget);
  });

  testWidgets('Petugas mengubah prioritas lalu mengalihkan tiket ke rekan', (
    tester,
  ) async {
    _tallView(tester);
    final backend = FakeBackend();
    final controller = await _signedIn(backend);
    addTearDown(controller.dispose);

    // Tiket terbuka belum punya petugas: belum bisa dikelola.
    await tester.pumpWidget(
      _withProcessing(
        RequestDetailPage(
          controller: controller,
          ticket: controller.findTicket('ticket-103')!,
          isAssignedTask: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Tiket Terbuka belum bisa dikelola: hanya chat dan tunjuk rekan.
    await _openOptions(tester);
    expect(find.text('Ubah prioritas'), findsNothing);
    expect(find.text('Alihkan ke rekan'), findsNothing);
    await _closeSheet(tester);

    await _pushFrom(
      tester,
      RequestDetailPage(
        controller: controller,
        ticket: controller.findTicket('ticket-104')!,
        isAssignedTask: true,
      ),
    );
    await tester.tap(find.byTooltip('Kelola tiket'));
    await tester.pumpAndSettle();
    expect(find.text('Saat ini: Mendesak'), findsOneWidget);
    await tester.tap(find.text('Ubah prioritas'));
    await tester.pumpAndSettle();
    await _choose(tester, 'Prioritas', 'Tinggi');
    await tester.tap(find.text('Simpan prioritas'));
    await _pumpProcessing(tester);
    expect(backend.tickets[104]!['priority'], 'high');
    expect(controller.findTicket('ticket-104')!.urgency, Urgency.high);
    expect(find.text('Prioritas diubah: Tinggi.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Kelola tiket'));
    await tester.pumpAndSettle();
    expect(find.text('Saat ini: Tinggi'), findsOneWidget);
    await tester.tap(find.text('Alihkan ke rekan'));
    await tester.pumpAndSettle();
    // Hanya rekan unit tiket (ICT) yang belum menangani yang ditawarkan.
    expect(find.byKey(const ValueKey('transfer-person-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('transfer-person-5')), findsNothing);
    expect(find.byKey(const ValueKey('transfer-person-1')), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Alihkan tiket'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih rekan penerima.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('transfer-person-2')));
    await tester.enterText(
      find.widgetWithText(TextField, 'Catatan untuk rekan (opsional)'),
      'Saya cuti mulai besok.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alihkan ke Rina Lestari'));
    await _pumpProcessing(tester);

    expect(backend.tickets[104]!['assignees'], [
      {'id': 2, 'name': 'Rina Lestari'},
    ]);
    expect(backend.activities[104]!.first['note'], 'Saya cuti mulai besok.');
    // Tempat saya sudah diserahkan: detail ditutup, tiketnya kini tugas rekan.
    expect(find.text('Halaman awal'), findsOneWidget);
    expect(
      _marked('Tiket WO-0104 dialihkan ke Rina Lestari.', 'WO-0104'),
      findsOneWidget,
    );
    expect(controller.isMyTask(controller.findTicket('ticket-104')!), isFalse);
  });

  for (final (role, departmentId, label) in [
    ('staff', 1, 'Tugas ICT'),
    ('staff', 8, 'Tugas Building'),
    ('super_admin', 1, 'Tugas'),
  ]) {
    testWidgets('Daftar tugas bernama $label dan bisa disaring ($role)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      addTearDown(tester.view.reset);
      final backend = FakeBackend(role: role, departmentId: departmentId);
      // Ditangani rekan: hanya tampil di "Semua".
      backend.tickets[60] = {
        ...backend.tickets[104]!,
        'id': 60,
        'number': 'WO-0060',
        'status': 'in_progress',
        'assignees': [
          {'id': 2, 'name': 'Rina Lestari'},
        ],
      };
      final controller = await _signedIn(backend);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: RequestPage(
            controller: controller,
            onNavigate: (_, {filter}) {},
            mode: RequestPageMode.assigned,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final tab = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      );
      // Satu baris, sama tinggi dengan label tetangganya.
      expect(
        tester.getSize(tab).height,
        tester.getSize(find.text('Pinjam')).height,
      );
      expect(
        tester.getRect(tab).overlaps(tester.getRect(find.text('Pinjam'))),
        isFalse,
      );

      // Memilih di lembar filter: daftar setelahnya berisi persis tugas itu.
      final all = controller.assignedTickets;
      Future<void> choose(
        List<Finder> options,
        bool Function(HelpdeskTicket) belongs,
      ) async {
        await tester.tap(find.byKey(const ValueKey('request-filter-button')));
        await tester.pumpAndSettle();
        for (final option in options) {
          await _tapVisible(tester, option);
          await tester.pumpAndSettle();
        }
        final expected = all.where(belongs).map((t) => t.key).toList();
        await tester.tap(find.byKey(const ValueKey('filter-apply')));
        await tester.pumpAndSettle();
        // Layar tinggi sementara, agar semua kartu ikut dibangun.
        tester.view.physicalSize = const Size(360, 3000);
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<TicketCard>(find.byType(TicketCard))
              .map((card) => card.ticket.key),
          unorderedEquals(expected),
        );
        tester.view.physicalSize = const Size(360, 780);
        await tester.pumpAndSettle();
      }

      Finder option(String key) => find.byKey(ValueKey('filter-$key'));
      bool mine(HelpdeskTicket t) => t.assigneeIds.contains(1);
      bool queued(HelpdeskTicket t) =>
          t.status == TicketStatus.open && t.assigneeIds.isEmpty;
      if (departmentId == 1) {
        expect(all.where((t) => !mine(t) && !queued(t)), isNotEmpty);
      }
      expect(all.where(mine).length, inExclusiveRange(0, all.length));
      // Hanya "Tampilkan" yang menyebut jumlah.
      await tester.tap(find.byKey(const ValueKey('request-filter-button')));
      await tester.pumpAndSettle();
      for (final (key, count) in [
        ('scope-all', all.length),
        ('scope-mine', all.where(mine).length),
        ('scope-queue', all.where(queued).length),
      ]) {
        expect(
          find.descendant(of: option(key), matching: find.text('$count')),
          findsOneWidget,
        );
      }
      await _tapVisible(tester, find.byKey(const ValueKey('filter-apply')));
      await tester.pumpAndSettle();
      await choose([option('scope-mine')], mine);
      expect(find.textContaining('Filter: Saya'), findsOneWidget);
      await choose([option('scope-queue')], queued);
      await choose([option('scope-mine'), option('status-active')], mine);
      await tester.tap(find.text('Hapus filter'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Filter:'), findsNothing);
      await choose([], (_) => true);

      // Pilihan departemen hanya untuk yang menangani lebih dari satu.
      if (role == 'super_admin') {
        await choose([
          find.widgetWithText(ChoiceChip, 'Building & Facility').first,
        ], (t) => t.isFacility);
      } else if (departmentId == 1) {
        await tester.tap(find.byKey(const ValueKey('request-filter-button')));
        await tester.pumpAndSettle();
        expect(find.text('Departemen tujuan'), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Tombol ringkasan di tab Tiket dan Tugas menampilkan jumlah', (
    tester,
  ) async {
    final controller = await _signedIn(FakeBackend());
    addTearDown(controller.dispose);
    for (final (mode, noun, total) in [
      (RequestPageMode.created, 'tiket', controller.requests.length),
      (RequestPageMode.assigned, 'tugas', controller.assignedTickets.length),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: RequestPage(
            controller: controller,
            onNavigate: (_, {filter}) {},
            mode: mode,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('request-count-card'));
      expect(card, findsNothing);
      await tester.tap(find.byKey(const ValueKey('request-count-button')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.text('Total $noun')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('$total')),
        findsWidgets,
      );
      // Ketuk di luar kartu menutupnya.
      await tester.tapAt(const Offset(10, 500));
      await tester.pumpAndSettle();
      expect(card, findsNothing);
    }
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
    final facility = await _signedIn(FakeBackend(departmentId: 8));
    addTearDown(facility.dispose);
    final facilityAsset = (await facility.loadFacilityAssets()).rows.first;
    await Future.wait([controller.loadDashboard(), facility.loadDashboard()]);
    final admin = await _signedIn(FakeBackend(role: 'super_admin'));
    addTearDown(admin.dispose);
    final adminUser = (await admin.loadUsers((
      query: null,
      role: null,
      status: UserStatusFilter.all,
    ))).rows.first;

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
      LoanTabPage(controller: controller, onNavigate: (_, {filter}) {}),
      LoanTabPage(controller: facility, onNavigate: (_, {filter}) {}),
      AssetInventoryPage(controller: controller),
      FacilityInventoryPage(controller: facility),
      FacilityJobsPage(controller: facility),
      FacilityFormsPage(
        controller: facility,
        job: facility.findTicket('facility-6')!,
      ),
      for (final type in FacilityFormType.values)
        FacilityFormEditPage(
          controller: facility,
          job: facility.findTicket('facility-6')!,
          form: FacilityForm(
            type: type,
            data: const FacilityFormData(
              items: [(name: 'Kabel', spec: 'NYM 2x1,5', qty: '2', extra: '')],
            ),
          ),
        ),
      Scaffold(
        body: FacilityTakeSheet(
          controller: facility,
          job: facility.findTicket('facility-5')!,
        ),
      ),
      FacilityJobEditPage(
        controller: facility,
        job: facility.findTicket('facility-6')!,
      ),
      for (final staff in [controller, facility])
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [DashboardSection(controller: staff)],
          ),
        ),
      UsersPage(controller: admin),
      UserFormPage(controller: admin),
      UserFormPage(controller: admin, user: adminUser),
      DepartmentsPage(controller: admin),
      RegisterPage(api: controller.api, onSignIn: (_) async {}),
      ForgotPasswordPage(api: controller.api),
      ResetPasswordPage(api: controller.api),
      Scaffold(
        body: TicketTransferSheet(
          controller: controller,
          ticket: controller.findTicket('ticket-104')!,
        ),
      ),
      Scaffold(
        body: TicketPrioritySheet(
          controller: controller,
          ticket: controller.findTicket('ticket-104')!,
        ),
      ),
      RequestDetailPage(
        controller: facility,
        ticket: facility.findTicket('facility-6')!,
        isAssignedTask: true,
      ),
      FacilityAssetFormPage(controller: facility),
      FacilityAssetDetailPage(controller: facility, asset: facilityAsset),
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

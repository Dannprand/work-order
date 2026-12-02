import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/main.dart';
import 'package:lottie/lottie.dart';

void main() {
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
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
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
    expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
    expect(find.text('Isi kata sandi contoh.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.ensureVisible(fields.first);
    await tester.enterText(fields.first, 'demo@example.com');
    await tester.ensureVisible(fields.last);
    await tester.enterText(fields.last, 'kata-sandi-salah');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
    expect(find.text('Tiket terbaru'), findsNothing);

    await tester.enterText(fields.last, '123456!');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Tiket terbaru'), findsOneWidget);
    expect(find.byTooltip('Notifikasi'), findsOneWidget);
    expect(find.widgetWithText(Badge, '2'), findsOneWidget);
    final navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.indicatorShape, isA<CircleBorder>());
    expect(navigation.destinations, hasLength(4));
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Tiket'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Lihat semua'));
    await tester.pumpAndSettle();
    expect(find.text('Tiket Saya'), findsOneWidget);
    expect(find.text('TIKET SAYA'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Penggantian keyboard'), findsOneWidget);
    expect(find.text('Printer administrasi offline'), findsNothing);

    await tester.tap(find.text('Buat tiket'));
    await tester.pumpAndSettle();
    final requestFields = find.byType(TextFormField);
    await tester.enterText(requestFields.first, 'Lampu ruang tunggu');
    await tester.enterText(requestFields.last, 'Dina Putri');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(OutlinedButton, 'Kirim tiket'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lampu ruang tunggu'), findsOneWidget);
    expect(find.text('Petugas: Dina Putri'), findsOneWidget);
    expect(
      find.text('Departemen: Teknologi Informasi'),
      findsAtLeastNWidgets(1),
    );
    expect(find.widgetWithText(Badge, '3'), findsOneWidget);

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    final markAll = find.text('Tandai semua dibaca');
    expect(
      tester.getTopLeft(markAll).dy,
      greaterThan(tester.getBottomLeft(find.text('Tiket selesai')).dy),
    );
    await tester.tap(find.text('Tiket berhasil dibuat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Tiket Saya'), findsOneWidget);
    expect(find.widgetWithText(Badge, '2'), findsOneWidget);

    await tester.tap(find.byTooltip('Notifikasi'));
    await tester.pumpAndSettle();
    await tester.tap(markAll);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Tugas'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tugas untuk Saya'), findsOneWidget);
    expect(find.text('TUGAS UNTUK SAYA'), findsOneWidget);
    expect(find.text('Diminta oleh Nadia Putri'), findsOneWidget);
    expect(find.text('Lampu ruang tunggu'), findsNothing);
  });

  testWidgets('Pengguna dapat mengedit profil dan keluar setelah masuk', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const MyApp());
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'demo@example.com');
    await tester.enterText(fields.last, '123456!');
    final submit = find.text('Masuk');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Tiket terbaru'), findsOneWidget);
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
    await tester.enterText(find.byType(TextFormField), 'Sari Putri');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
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
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Keluar'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Email'), findsOneWidget);
  });
}

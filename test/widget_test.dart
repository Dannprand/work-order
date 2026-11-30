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

    await tester.enterText(fields.last, 'HelpdeskDemo123!');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Tiket terbaru'), findsOneWidget);
  });

  testWidgets('Pengguna dapat keluar dari profil setelah masuk', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const MyApp());
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'demo@example.com');
    await tester.enterText(fields.last, 'HelpdeskDemo123!');
    final submit = find.text('Masuk');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Tiket terbaru'), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Email'), findsOneWidget);
  });
}

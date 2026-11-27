import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/main.dart';

void main() {
  testWidgets('Form login memvalidasi input dan membuka beranda', (tester) async {
    await tester.pumpWidget(const MyApp());

    final submit = find.widgetWithText(FilledButton, 'Masuk');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
    expect(find.text('Isi kata sandi contoh.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.ensureVisible(fields.first);
    await tester.enterText(fields.first, 'staf@example.com');
    await tester.ensureVisible(fields.last);
    await tester.enterText(fields.last, 'contoh');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Tiket terbaru'), findsOneWidget);
  });

  testWidgets('Akun demo dapat masuk dan keluar', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.ensureVisible(find.text('Jelajahi akun demo'));
    await tester.tap(find.text('Jelajahi akun demo'));
    await tester.pumpAndSettle();
    expect(find.text('Tiket terbaru'), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Email kerja'), findsOneWidget);
  });
}

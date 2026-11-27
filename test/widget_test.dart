import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/main.dart';

void main() {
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

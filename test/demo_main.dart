import 'package:flutter/widgets.dart';
import 'package:helpdesk/main.dart';

import 'fake_backend.dart';

/// Menjalankan aplikasi di HP tanpa server, dengan data contoh di memori:
///
/// flutter run -t test/demo_main.dart --dart-define=DEMO=ict
///
/// DEMO: ict (bawaan), building, admin, atau pemohon. Masuk dengan NIK dan
/// kata sandi milik [FakeBackend]. Tidak ikut ke aplikasi rilis, karena rilis
/// memakai lib/main.dart.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  const demo = String.fromEnvironment('DEMO', defaultValue: 'ict');
  final backend = FakeBackend(
    role: switch (demo) {
      'admin' => 'super_admin',
      'pemohon' => 'requester',
      _ => 'staff',
    },
    departmentId: demo == 'building' ? 8 : 1,
    extraAssigned: 6,
    extraStaff: [
      'Agus Salim',
      'Dewi Anggraini',
      'Fajar Nugroho',
      'Hendra Gunawan',
      'Lina Marlina',
      'Yusuf Hakim',
    ],
  );
  runApp(MyApp(api: backend.client()));
}

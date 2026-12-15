import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:helpdesk/api/api_client.dart';
import 'package:helpdesk/shared/design_system.dart';

/// Test memakai font sungguhan, bukan font kotak bawaan, agar test overflow
/// di layar kecil mengukur lebar teks seperti di perangkat. Log API dimatikan
/// agar keluaran test tetap bersih.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  ApiClient.debugLog = false;
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(await File('assets/fonts/$name').readAsBytes());

  final app = FontLoader(appFont);
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    app.addFont(read('Poppins-$weight.ttf'));
  }
  final mono = FontLoader(monoFont)..addFont(read('JetBrainsMono[wght].ttf'));
  await Future.wait([app.load(), mono.load()]);
  await testMain();
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';
import 'processing_loading.dart';
import 'ui.dart';

/// Nama berkas unduhan: isi, keterangan, lalu tanggal unduh (tahun-bulan-hari),
/// misalnya "Work Order Building Selesai 2026-12-29.csv" atau
/// "Form 002 BF-20261217-0006 2026-12-29.pdf". Garis miring di nomor work
/// order diganti, karena berarti folder di ponsel.
String downloadFileName(
  String subject, {
  List<String> details = const [],
  String extension = 'csv',
}) {
  final today = DateTime.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final date = '${today.year}-${two(today.month)}-${two(today.day)}';
  return '${[subject, ...details, date].join(' ')}.$extension'.replaceAll(
    RegExp(r'[/\\:]'),
    '-',
  );
}

/// Mengunduh berkas (CSV, PDF) lalu menyerahkannya ke menu Bagikan, karena
/// di ponsel tidak ada folder unduhan seperti di peramban. [name]
/// dibuat dengan [downloadFileName]; nama dari server tidak dipakai agar
/// semua berkas seragam.
Future<void> downloadAndShare(
  BuildContext context,
  Future<ApiFile> Function() download, {
  required String name,
  required String mimeType,
}) async {
  ApiFile? file;
  String? error;
  await ProcessingActions.run(context, () async {
    try {
      file = await download();
    } on ApiException catch (e) {
      error = e.message;
    }
  });
  if (!context.mounted) return;
  if (error != null) {
    showMessage(context, error!);
    return;
  }
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(file!.bytes, mimeType: mimeType, name: name)],
        fileNameOverrides: [name],
      ),
    );
  } on PlatformException {
    if (context.mounted) showMessage(context, 'Berkas tidak dapat dibagikan.');
  }
}

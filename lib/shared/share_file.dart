import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';
import 'processing_loading.dart';
import 'ui.dart';

/// Mengunduh berkas (CSV, PDF) lalu menyerahkannya ke menu Bagikan, karena
/// di ponsel tidak ada folder unduhan seperti di peramban.
Future<void> downloadAndShare(
  BuildContext context,
  Future<ApiFile> Function() download, {
  required String fallbackName,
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
  final name = file!.fileName ?? fallbackName;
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

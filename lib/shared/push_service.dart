import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'device_notifier.dart';

/// Notifikasi dari server lewat FCM, termasuk saat aplikasi ditutup. Test
/// memakai tiruannya.
abstract interface class PushService {
  /// [onDevice] menerima id perangkat (Firebase Installation ID) yang harus
  /// dikirim ke server; bisa dipanggil berkali-kali dengan id yang sama.
  /// [onMessage] hanya untuk push yang datang saat aplikasi terbuka; selain
  /// itu HP menampilkannya sendiri. [onOpen] dipanggil saat push diketuk,
  /// termasuk ketukan yang membuka aplikasi dari keadaan tertutup.
  Future<void> start({
    required ValueChanged<String> onDevice,
    required void Function(NotificationTarget target, String? type) onMessage,
    required ValueChanged<NotificationTarget> onOpen,
  });

  /// Mulai menerima push. Hasilnya datang lewat `onDevice`.
  Future<void> register();

  /// Berhenti menerima push di HP ini, walau server belum tahu.
  Future<void> unregister();
}

/// Mati dengan sendirinya selama berkas Firebase belum dipasang:
/// `android/app/google-services.json` dan
/// `ios/Runner/GoogleService-Info.plist`.
class FcmPushService implements PushService {
  /// Null di platform yang tidak dipakai aplikasi ini (web, desktop).
  static FcmPushService? create() =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)
      ? FcmPushService._()
      : null;

  FcmPushService._();

  late final Future<bool> _ready;

  /// Keluar lalu langsung masuk lagi tidak boleh saling mendahului.
  Future<void> _queue = Future.value();

  @override
  Future<void> start({
    required ValueChanged<String> onDevice,
    required void Function(NotificationTarget target, String? type) onMessage,
    required ValueChanged<NotificationTarget> onOpen,
  }) async {
    _ready = _initialize();
    if (!await _ready) return;
    FirebaseMessaging.instance.onRegistered.listen((id) {
      // Untuk kirim uji dari Firebase Console tanpa menunggu backend.
      if (kDebugMode) debugPrint('[FCM] id perangkat: $id');
      onDevice(id);
    });
    FirebaseMessaging.onMessage.listen((message) {
      final target = _targetOf(message);
      if (target != null) onMessage(target, message.data['type'] as String?);
    });
    void open(RemoteMessage? message) {
      final target = message == null ? null : _targetOf(message);
      if (target != null) onOpen(target);
    }

    FirebaseMessaging.onMessageOpenedApp.listen(open);
    open(await FirebaseMessaging.instance.getInitialMessage());
  }

  static NotificationTarget? _targetOf(RemoteMessage message) =>
      notificationTargetFromPayload(message.data['target'] as String?);

  static Future<bool> _initialize() async {
    try {
      await Firebase.initializeApp();
      return true;
    } on Exception catch (e) {
      debugPrint('FCM belum aktif: $e');
      return false;
    }
  }

  Future<void> _run(Future<void> Function(FirebaseMessaging fcm) action) =>
      _queue = _queue.then((_) async {
        if (!await _ready) return;
        try {
          await action(FirebaseMessaging.instance);
        } on Exception catch (e) {
          // Misalnya offline; dicoba lagi saat aplikasi dibuka kembali.
          debugPrint('FCM gagal: $e');
        }
      });

  @override
  Future<void> register() => _run((fcm) async {
    // Di iOS ini juga yang meminta token APNs.
    await fcm.setAutoInitEnabled(true);
    await fcm.register();
  });

  @override
  Future<void> unregister() => _run((fcm) async {
    // Belum pernah didaftarkan, atau sudah dilepas.
    if (!fcm.isAutoInitEnabled) return;
    await fcm.unregister();
    // Terakhir, agar kegagalan di atas dicoba lagi saat aplikasi dibuka.
    await fcm.setAutoInitEnabled(false);
  });
}

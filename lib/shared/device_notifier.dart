import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'design_system.dart';
import 'notification_model.dart';

/// Tujuan saat notifikasi HP diketuk.
typedef NotificationTarget = ({NotificationKind kind, String ticketKey});

/// Pop-up dan suara notifikasi di HP. Test memakai tiruannya.
abstract interface class DeviceNotifier {
  /// Menyiapkan notifikasi; [onOpen] dipanggil saat notifikasi diketuk,
  /// termasuk ketukan yang membuka aplikasi dari keadaan tertutup.
  Future<void> start(ValueChanged<NotificationTarget> onOpen);

  Future<void> requestPermission();

  Future<void> show(HelpdeskNotification item, {required bool silent});

  /// Dipanggil saat keluar, agar isi tiket tidak tertinggal di HP.
  Future<void> clear();
}

String notificationPayload(HelpdeskNotification item) =>
    '${item.kind.name}:${item.ticketKey}';

NotificationTarget? notificationTargetFromPayload(String? payload) {
  final parts = (payload ?? '').split(':');
  final kind = NotificationKind.values.asNameMap()[parts.first];
  if (kind == null || parts.length != 2) return null;
  // Bisa datang dari server lewat FCM, jadi bentuknya diperiksa.
  if (!RegExp(r'^(ticket|facility)-\d+$').hasMatch(parts.last)) return null;
  return (kind: kind, ticketKey: parts.last);
}

/// Nomor tetap per tiket dan jenis: kabar terbaru menggantikan yang lama,
/// bukan menumpuk.
int notificationSlot(HelpdeskNotification item) {
  final [source, id] = item.ticketKey.split('-');
  final ticket = int.parse(id) * 2 + (source == 'facility' ? 1 : 0);
  return (ticket * NotificationKind.values.length + item.kind.index) &
      0x7fffffff;
}

class SystemNotifier implements DeviceNotifier {
  /// Null di platform yang tidak dipakai aplikasi ini (web, desktop).
  static SystemNotifier? create() =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)
      ? SystemNotifier._()
      : null;

  SystemNotifier._();

  /// Berkas di `res/raw` (Android) dan `Runner` (iOS).
  static const _sound = 'helpdesk_notification';

  final _plugin = FlutterLocalNotificationsPlugin();
  late final Future<bool> _ready;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();

  /// Android mengunci suara kategori sejak pertama dibuat. Bila suaranya
  /// diganti, id ini juga harus diganti.
  static String _channelId(NotificationKind kind) => 'helpdesk_${kind.name}_v1';

  @override
  Future<void> start(ValueChanged<NotificationTarget> onOpen) async {
    _ready = _initialize(onOpen);
    if (!await _ready) return;
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _open(launch!.notificationResponse, onOpen);
    }
  }

  static void _open(
    NotificationResponse? response,
    ValueChanged<NotificationTarget> onOpen,
  ) {
    final target = notificationTargetFromPayload(response?.payload);
    if (target != null) onOpen(target);
  }

  Future<bool> _initialize(ValueChanged<NotificationTarget> onOpen) async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_helpdesk'),
          // Izin diminta setelah masuk, bukan saat aplikasi baru dibuka.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) => _open(response, onOpen),
      );
      for (final kind in NotificationKind.values) {
        await _android?.createNotificationChannel(
          AndroidNotificationChannel(
            _channelId(kind),
            kind.label,
            description: kind.description,
            importance: Importance.high,
            sound: const RawResourceAndroidNotificationSound(_sound),
          ),
        );
      }
      return true;
    } on PlatformException catch (e) {
      // Aplikasi tetap bisa dipakai; daftar di lonceng tidak bergantung ini.
      debugPrint('Notifikasi HP tidak tersedia: ${e.message}');
      return false;
    }
  }

  @override
  Future<void> requestPermission() async {
    if (!await _ready) return;
    try {
      await _android?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true);
    } on PlatformException catch (e) {
      // Misalnya dialog izin lain masih terbuka.
      debugPrint('Izin notifikasi gagal diminta: ${e.message}');
    }
  }

  @override
  Future<void> show(HelpdeskNotification item, {required bool silent}) async {
    if (!await _ready) return;
    try {
      await _plugin.show(
        id: notificationSlot(item),
        title: item.title,
        body: item.description,
        payload: notificationPayload(item),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId(item.kind),
            item.kind.label,
            channelDescription: item.kind.description,
            importance: Importance.high,
            priority: Priority.high,
            sound: const RawResourceAndroidNotificationSound(_sound),
            silent: silent,
            // Dibuka lebar: seluruh isi terbaca, misalnya pesan chat panjang.
            styleInformation: BigTextStyleInformation(item.description),
            color: AppPalette.light.blue,
            category: item.kind == NotificationKind.message
                ? AndroidNotificationCategory.message
                : AndroidNotificationCategory.status,
          ),
          iOS: DarwinNotificationDetails(
            // iOS memutar berkas ini di latar belakang walau presentSound false.
            sound: silent ? null : '$_sound.wav',
            presentSound: !silent,
            presentBadge: false,
            threadIdentifier: item.ticketKey,
          ),
        ),
      );
    } on PlatformException catch (e) {
      debugPrint('Notifikasi gagal ditampilkan: ${e.message}');
    }
  }

  @override
  Future<void> clear() async {
    if (await _ready) await _plugin.cancelAll();
  }
}

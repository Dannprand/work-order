import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/main.dart';
import 'package:helpdesk/request/request_detail_page.dart';
import 'package:helpdesk/shared/device_notifier.dart';
import 'package:helpdesk/shared/notification_model.dart';
import 'package:helpdesk/shared/push_service.dart';

import 'fake_backend.dart';

/// FCM tiruan: `register` langsung memberi id, seperti saat online.
class _FakePush implements PushService {
  late ValueChanged<String> device;
  late void Function(NotificationTarget target, String? type) message;
  late ValueChanged<NotificationTarget> open;
  int registered = 0;
  int unregistered = 0;

  @override
  Future<void> start({
    required ValueChanged<String> onDevice,
    required void Function(NotificationTarget target, String? type) onMessage,
    required ValueChanged<NotificationTarget> onOpen,
  }) async {
    device = onDevice;
    message = onMessage;
    open = onOpen;
  }

  @override
  Future<void> register() async {
    registered++;
    device('fid-1');
  }

  @override
  Future<void> unregister() async => unregistered++;
}

class _FakeNotifier implements DeviceNotifier {
  final shown = <HelpdeskNotification>[];

  @override
  Future<void> start(ValueChanged<NotificationTarget> onOpen) async {}

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> show(HelpdeskNotification item, {required bool silent}) async =>
      shown.add(item);

  @override
  Future<void> clear() async {}
}

/// Overlay proses beranimasi terus, jadi pumpAndSettle saja tidak cukup.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<(_FakePush, _FakeNotifier)> _open(
  WidgetTester tester,
  FakeBackend backend,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 1600);
  addTearDown(tester.view.reset);
  final push = _FakePush();
  final notifier = _FakeNotifier();
  await tester.pumpWidget(
    MyApp(api: backend.client(), notifier: notifier, push: push),
  );
  await _settle(tester);
  return (push, notifier);
}

Future<void> _signIn(WidgetTester tester) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, FakeBackend.nik);
  await tester.enterText(fields.last, FakeBackend.password);
  await tester.ensureVisible(find.text('Masuk'));
  await tester.tap(find.text('Masuk'));
  await _settle(tester);
}

void main() {
  test('tujuan yang bentuknya salah diabaikan', () {
    for (final payload in ['ticket:12', 'ticket:ticket-x', 'ticket:lain-1']) {
      expect(notificationTargetFromPayload(payload), isNull);
    }
  });

  testWidgets('HP didaftarkan setelah masuk dan dilepas saat keluar', (
    tester,
  ) async {
    final backend = FakeBackend();
    final (push, _) = await _open(tester, backend);
    // Belum masuk: sisa pendaftaran lama dilepas, tidak ada yang didaftarkan.
    expect(push.registered, 0);
    expect(push.unregistered, 1);
    expect(backend.devices, isEmpty);

    await _signIn(tester);
    expect(backend.devices, [
      {'fid': 'fid-1', 'platform': 'android'},
    ]);

    await tester.tap(find.text('Profil'));
    await _settle(tester);
    await tester.ensureVisible(find.text('Keluar'));
    await _settle(tester);
    await tester.tap(find.text('Keluar'));
    await _settle(tester);
    await tester.tap(find.text('Ya, keluar'));
    await _settle(tester);
    expect(backend.logoutFid, 'fid-1');
    expect(push.unregistered, 2);
  });

  testWidgets('pendaftaran yang gagal dicoba lagi saat aplikasi dibuka', (
    tester,
  ) async {
    final backend = FakeBackend()..devicesOff = true;
    await _open(tester, backend);
    await _signIn(tester);
    expect(backend.devices, isEmpty);

    backend.devicesOff = false;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await _settle(tester);
    expect(backend.devices, hasLength(1));
  });

  testWidgets('push saat aplikasi terbuka memuat ulang dan berbunyi', (
    tester,
  ) async {
    final backend = FakeBackend();
    final (push, notifier) = await _open(tester, backend);
    await _signIn(tester);
    push.message((
      kind: NotificationKind.ticket,
      ticketKey: 'ticket-3',
    ), 'ticket.created');
    await _settle(tester);
    expect(notifier.shown.single.title, 'Tiket Anda sudah masuk');
    expect(notifier.shown.single.ticketKey, 'ticket-3');
  });

  testWidgets('push yang diketuk membuka tiket dengan data terbaru', (
    tester,
  ) async {
    final backend = FakeBackend();
    final (push, _) = await _open(tester, backend);
    await _signIn(tester);
    backend.tickets[3]!['title'] = 'Judul terbaru';
    push.open((kind: NotificationKind.ticket, ticketKey: 'ticket-3'));
    await _settle(tester);
    expect(find.byType(RequestDetailPage), findsOneWidget);
    expect(
      tester
          .widget<RequestDetailPage>(find.byType(RequestDetailPage))
          .ticket
          .title,
      'Judul terbaru',
    );
  });
}

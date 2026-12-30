import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/loan/loan_pages.dart';
import 'package:helpdesk/main.dart';
import 'package:helpdesk/request/request_chat_page.dart';
import 'package:helpdesk/request/request_detail_page.dart';
import 'package:helpdesk/shared/device_notifier.dart';
import 'package:helpdesk/shared/notification_model.dart';

import 'fake_backend.dart';

class _FakeNotifier implements DeviceNotifier {
  late ValueChanged<NotificationTarget> open;
  final shown = <HelpdeskNotification>[];
  bool asked = false;
  int cleared = 0;

  @override
  Future<void> start(ValueChanged<NotificationTarget> onOpen) async =>
      open = onOpen;

  @override
  Future<void> requestPermission() async => asked = true;

  @override
  Future<void> show(HelpdeskNotification item, {required bool silent}) async =>
      shown.add(item);

  @override
  Future<void> clear() async => cleared++;
}

HelpdeskNotification _item(String key, NotificationKind kind) => (
  id: 1,
  kind: kind,
  title: 'Judul',
  description: 'Isi',
  status: null,
  read: false,
  ticketKey: key,
  at: DateTime(2026),
);

Future<_FakeNotifier> _start(
  WidgetTester tester, {
  NotificationTarget? tapped,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 1600);
  addTearDown(tester.view.reset);
  final notifier = _FakeNotifier();
  await tester.pumpWidget(
    MyApp(api: FakeBackend().client(), notifier: notifier),
  );
  await _settle(tester);
  // Diketuk sebelum masuk: harus menunggu sampai sesi siap.
  if (tapped != null) notifier.open(tapped);
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, FakeBackend.nik);
  await tester.enterText(fields.last, FakeBackend.password);
  await tester.ensureVisible(find.text('Masuk'));
  await tester.tap(find.text('Masuk'));
  await _settle(tester);
  return notifier;
}

/// Overlay proses beranimasi terus, jadi pumpAndSettle saja tidak cukup.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('payload kembali menjadi tujuan yang sama', () {
    for (final kind in NotificationKind.values) {
      final item = _item('facility-3', kind);
      expect(notificationTargetFromPayload(notificationPayload(item)), (
        kind: kind,
        ticketKey: 'facility-3',
      ));
    }
    expect(notificationTargetFromPayload(null), isNull);
    expect(notificationTargetFromPayload('lain:ticket-3'), isNull);
  });

  test('nomor notifikasi tetap per tiket dan jenis', () {
    final slots = {
      for (final key in ['ticket-3', 'facility-3', 'ticket-4'])
        for (final kind in NotificationKind.values)
          notificationSlot(_item(key, kind)),
    };
    expect(slots, hasLength(9));
  });

  testWidgets('ketukan sebelum masuk membuka detail setelah sesi siap', (
    tester,
  ) async {
    final notifier = await _start(
      tester,
      tapped: (kind: NotificationKind.ticket, ticketKey: 'ticket-3'),
    );
    expect(notifier.asked, isTrue);
    expect(find.byType(RequestDetailPage), findsOneWidget);
  });

  testWidgets('notifikasi pesan membuka chat', (tester) async {
    final notifier = await _start(tester);
    notifier.open((kind: NotificationKind.message, ticketKey: 'ticket-3'));
    await _settle(tester);
    expect(find.byType(RequestChatPage), findsOneWidget);
  });

  testWidgets('notifikasi peminjaman membuka detail peminjaman', (
    tester,
  ) async {
    final notifier = await _start(tester);
    notifier.open((kind: NotificationKind.loan, ticketKey: 'ticket-3'));
    await _settle(tester);
    expect(find.byType(LoanDetailPage), findsOneWidget);
    expect(find.byType(RequestDetailPage), findsNothing);
  });

  testWidgets('tombol uji memunculkan notifikasi; keluar membersihkannya', (
    tester,
  ) async {
    final notifier = await _start(tester);
    await tester.tap(find.text('Profil'));
    await _settle(tester);
    for (final kind in NotificationKind.values) {
      await tester.ensureVisible(find.text('Uji notifikasi'));
      await _settle(tester);
      await tester.tap(find.text('Uji notifikasi'));
      await _settle(tester);
      await tester.tap(find.text(kind.label));
      await _settle(tester);
      await _settle(tester);
      expect(notifier.shown.last.kind, kind);
    }
    // Dibuka lewat notifikasi HP: yang di lonceng ikut terbaca.
    final item = notifier.shown.first;
    notifier.open((kind: item.kind, ticketKey: item.ticketKey));
    await _settle(tester);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    await tester.tap(find.byTooltip('Notifikasi'));
    await _settle(tester);
    expect(find.text('Baru'), findsNWidgets(2));
    await tester.binding.handlePopRoute();
    await _settle(tester);
    await tester.ensureVisible(find.text('Keluar'));
    await _settle(tester);
    await tester.tap(find.text('Keluar'));
    await _settle(tester);
    await tester.tap(find.text('Ya, keluar'));
    await _settle(tester);
    expect(notifier.cleared, 1);
  });
}

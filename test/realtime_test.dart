import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/api/realtime_client.dart';
import 'package:helpdesk/request/request_chat_page.dart';
import 'package:helpdesk/shared/helpdesk_controller.dart';
import 'package:helpdesk/shared/notification_model.dart';
import 'package:helpdesk/shared/processing_loading.dart';

import 'fake_backend.dart';

/// Server Reverb tiruan: test mengirim frame Pusher, klien membalas lewat
/// [sent].
class FakeSocket implements RealtimeSocket {
  final _incoming = StreamController<String>();
  final sent = <Map<String, dynamic>>[];
  Uri? uri;

  @override
  Stream<String> get messages => _incoming.stream;

  @override
  void send(String message) =>
      sent.add(jsonDecode(message) as Map<String, dynamic>);

  @override
  Future<void> close() => _incoming.close();

  void connected() => _incoming.add(
    jsonEncode({
      'event': 'pusher:connection_established',
      'data': jsonEncode({'socket_id': '1.1', 'activity_timeout': 120}),
    }),
  );

  /// Event `helpdesk.changed` seperti yang dikirim Laravel.
  void changed(String channel, Map<String, Object?> payload) => _incoming.add(
    jsonEncode({
      'event': '.helpdesk.changed',
      'channel': channel,
      'data': jsonEncode(payload),
    }),
  );

  Set<String> get subscribed => {
    for (final frame in sent)
      if (frame['event'] == 'pusher:subscribe')
        (frame['data'] as Map)['channel'] as String,
  };
}

const _userChannel = 'private-helpdesk.user.1';

Future<(HelpdeskController, FakeSocket)> _connected(
  WidgetTester tester,
  FakeBackend backend,
) async {
  final socket = FakeSocket();
  final api = backend.client();
  await api.login(FakeBackend.nik, FakeBackend.password);
  final controller = HelpdeskController(
    api: api,
    user: backend.user,
    realtimeConnector: (uri) async => socket..uri = uri,
  );
  await controller.refresh();
  socket.connected();
  await tester.pumpAndSettle();
  return (controller, socket);
}

/// Melewati jeda gabung event lalu menunggu daftar dimuat ulang.
Future<void> _settleChange(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

/// Klien real-time memasang timer ping; controller harus dilepas sebelum
/// test selesai agar tidak ada timer yang tertinggal.
void _realtimeTest(
  String description,
  Future<void> Function(
    WidgetTester,
    FakeBackend,
    HelpdeskController,
    FakeSocket,
  )
  body,
) => testWidgets(description, (tester) async {
  final backend = FakeBackend();
  final (controller, socket) = await _connected(tester, backend);
  await body(tester, backend, controller, socket);
  await tester.pumpWidget(const SizedBox());
  controller.dispose();
});

void main() {
  _realtimeTest('berlangganan channel pribadi, unit dan IT', (
    tester,
    backend,
    controller,
    socket,
  ) async {
    expect(socket.uri!.path, startsWith('/app/'));
    expect(socket.subscribed, contains(_userChannel));
    expect(socket.subscribed, contains('private-helpdesk.it'));
    expect(
      socket.subscribed.where((c) => c.startsWith('private-helpdesk.unit.')),
      isNotEmpty,
    );
    // Setiap langganan private membawa tanda tangan dari server.
    expect(backend.authorizedChannels, containsAll(socket.subscribed));
    final auth = socket.sent.firstWhere(
      (frame) => frame['event'] == 'pusher:subscribe',
    )['data'];
    expect((auth as Map)['auth'], 'app-key:sig-1.1');
  });

  _realtimeTest('perubahan dari orang lain jadi notifikasi', (
    tester,
    backend,
    controller,
    socket,
  ) async {
    final changes = <String?>[];
    controller.changes.listen(
      (change) => changes.add(HelpdeskController.changeKey(change)),
    );

    backend.tickets[3]!['status'] = 'complete';
    // Satu aksi bisa mengirim beberapa event; dimuat ulang sekali saja.
    socket.changed(_userChannel, {'ticket_id': 3, 'type': 'ticket.status'});
    socket.changed('private-helpdesk.unit.1', {
      'ticket_id': 3,
      'type': 'ticket.status',
    });
    await _settleChange(tester);

    final ticket = controller.findTicket('ticket-3')!;
    expect(ticket.status.label, 'Selesai');
    final items = controller.notifications.value;
    expect(items.first.title, 'Tiket Anda sudah selesai');
    expect(items.first.description, startsWith('Printer administrasi offline'));
    expect(items.first.description, isNot(contains('WO-')));
    expect(items.first.read, isFalse);
    expect(changes, ['ticket-3', 'ticket-3']);
    // Dua event untuk tiket yang sama digabung menjadi satu notifikasi.
    expect(items, hasLength(1));

    // Event konfigurasi hanya memuat ulang, tanpa notifikasi.
    socket.changed(_userChannel, {'type': 'config.changed'});
    await _settleChange(tester);
    expect(controller.notifications.value, hasLength(items.length));
  });

  // Server belum tentu mengirim event ".created" untuk tiket baru.
  _realtimeTest('tiket baru di antrean dikenali tanpa event created', (
    tester,
    backend,
    controller,
    socket,
  ) async {
    backend.tickets[60] = {
      'id': 60,
      'number': 'WO-0060',
      'kind': 'support',
      'title': 'Monitor mati',
      'status': 'open',
      'priority': 'normal',
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'requester': {'id': 99, 'name': 'Rina'},
      'unit': {'id': 1, 'name': 'ICT'},
      'category': {'id': 11, 'name': 'Printer'},
      'assignees': <Object>[],
    };
    socket.changed('private-helpdesk.unit.1', {
      'ticket_id': 60,
      'type': 'ticket.status',
    });
    await _settleChange(tester);
    final item = controller.notifications.value.single;
    expect(item.title, 'Tiket baru dari Rina');
    expect(item.description, startsWith('Monitor mati'));

    // Ditunjuk untuk tiket itu.
    backend.tickets[60]!
      ..['status'] = 'in_progress'
      ..['assignees'] = [
        {'id': 1, 'name': 'Saya'},
      ];
    socket.changed('private-helpdesk.unit.1', {
      'ticket_id': 60,
      'type': 'ticket.assigned',
    });
    await _settleChange(tester);
    expect(
      controller.notifications.value.first.title,
      'Anda mendapat tugas baru',
    );
  });

  _realtimeTest('aksi sendiri tidak jadi notifikasi', (
    tester,
    backend,
    controller,
    socket,
  ) async {
    await controller.sendMessage(controller.findTicket('ticket-3')!, 'Halo');
    socket.changed(_userChannel, {'ticket_id': 3, 'type': 'message.created'});
    await _settleChange(tester);

    expect(controller.notifications.value, isEmpty);
  });

  _realtimeTest('pesan baru muncul di chat yang sedang dibuka', (
    tester,
    backend,
    controller,
    socket,
  ) async {
    await tester.pumpWidget(
      ProcessingActions(
        runWithLoading: (operation) async => operation(),
        child: MaterialApp(
          home: RequestChatPage(
            controller: controller,
            ticket: controller.findTicket('ticket-3')!,
            isAssignedTask: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Printer sudah saya cek.'), findsNothing);

    (backend.messages[3] ??= []).add({
      'id': 900,
      'user': {'id': 30, 'name': 'Budi Santoso'},
      'body': 'Printer sudah saya cek.',
      'body_html': null,
      'attachments': [],
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    socket.changed(_userChannel, {'ticket_id': 3, 'type': 'message.created'});
    await _settleChange(tester);

    expect(find.text('Printer sudah saya cek.'), findsOneWidget);
    // Pesannya sudah terlihat, jadi tidak perlu notifikasi.
    expect(controller.notifications.value, isEmpty);

    // Aplikasi di latar belakang: chat terbuka tetapi tidak dibaca.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    socket.changed(_userChannel, {'ticket_id': 3, 'type': 'message.created'});
    await _settleChange(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final item = controller.notifications.value.single;
    expect(item.title, 'Budi Santoso');
    expect(item.description, 'Printer sudah saya cek.');

    // Setelah chat ditutup, pesan kembali memberi notifikasi.
    await tester.pumpWidget(const SizedBox());
    socket.changed(_userChannel, {'ticket_id': 3, 'type': 'message.created'});
    await _settleChange(tester);
    expect(controller.notifications.value, hasLength(2));
  });

  _realtimeTest('kabar beruntun hanya berbunyi sekali', (
    tester,
    backend,
    controller,
    socket,
  ) async {
    final shown = <(NotificationKind, bool)>[];
    controller.onNotification = (item, {required silent}) =>
        shown.add((item.kind, silent));
    socket.changed(_userChannel, {'ticket_id': 3, 'type': 'ticket.status'});
    socket.changed(_userChannel, {'ticket_id': 104, 'type': 'message.created'});
    await _settleChange(tester);
    expect(shown, [
      (NotificationKind.ticket, false),
      (NotificationKind.message, true),
    ]);
  });

  _realtimeTest('push FCM diabaikan selama Reverb tersambung', (
    tester,
    backend,
    controller,
    socket,
  ) async {
    controller.receivePush(
      kind: NotificationKind.ticket,
      ticketKey: 'ticket-3',
    );
    await _settleChange(tester);
    expect(controller.notifications.value, isEmpty);
  });

  _realtimeTest('di latar belakang FCM yang memunculkan notifikasi', (
    tester,
    backend,
    controller,
    socket,
  ) async {
    var shown = 0;
    controller.onNotification = (item, {required silent}) => shown++;
    void lifecycle(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    addTearDown(() => lifecycle(AppLifecycleState.resumed));
    lifecycle(AppLifecycleState.paused);

    // Server belum mengenal HP ini: aplikasi yang memunculkannya.
    socket.changed(_userChannel, {'ticket_id': 3, 'type': 'ticket.status'});
    await _settleChange(tester);
    expect(shown, 1);

    controller.pushActive = true;
    socket.changed(_userChannel, {'ticket_id': 3, 'type': 'ticket.status'});
    await _settleChange(tester);
    expect(shown, 1);
    expect(controller.notifications.value, hasLength(2));
  });
}

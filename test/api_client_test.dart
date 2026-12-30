import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:helpdesk/api/api_client.dart';
import 'package:helpdesk/api/api_mapping.dart';
import 'package:helpdesk/api/token_store.dart';
import 'package:helpdesk/auth/login_page.dart';
import 'package:helpdesk/loan/loan_model.dart';
import 'package:helpdesk/request/request_model.dart';
import 'package:helpdesk/request/request_widgets.dart' show formatTicketDate;
import 'package:helpdesk/shared/helpdesk_controller.dart';
import 'package:helpdesk/shared/processing_loading.dart';

import 'fake_backend.dart';

void main() {
  for (final (status, body, title) in [
    (422, '{"message":"x"}', 'NIK atau kata sandi salah'),
    (429, '{"message":"x"}', 'Terlalu banyak percobaan'),
    (500, '{"message":"Server Error"}', 'Kesalahan server'),
    (404, '<html></html>', 'Kesalahan server'),
    // Halaman login Wi-Fi: 200 tetapi bukan jawaban API.
    (200, '<html></html>', 'Kesalahan server'),
    (200, '{}', 'Kesalahan server'),
    (null, '', 'Tidak terhubung ke server'),
  ]) {
    testWidgets('Login: balasan $status "$body" → $title', (tester) async {
      final api = ApiClient(
        tokenStore: MemoryTokenStore(),
        httpClient: MockClient((_) async {
          if (status == null) throw http.ClientException('offline');
          return http.Response(body, status);
        }),
      );
      await tester.pumpWidget(
        ProcessingActions(
          runWithLoading: (operation) async => operation(),
          child: MaterialApp(
            home: LoginPage(api: api, onSignIn: (_) async {}),
          ),
        ),
      );
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, '2026000');
      await tester.enterText(fields.last, '1');
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text(title), findsOneWidget);
      expect(api.isSignedIn, isFalse);
    });
  }

  test('Log API hanya mencetak bentuk JSON, tanpa nilai', () {
    final shape = ApiClient.jsonShape({
      'token': 'rahasia-123',
      'user': {'id': 7, 'name': 'Rina', 'department': null},
      'data': [
        {'id': 1, 'note': null},
        {'id': 2, 'note': 'x', 'rating': 4.5},
      ],
      'empty': <Object?>[],
    });

    expect(
      shape,
      '{token: str, user: {id: int, name: str, department: null}, '
      'data: [2× {id: int, note: str, rating: double}], empty: []}',
    );
    expect(shape, isNot(contains('rahasia')));
    expect(shape, isNot(contains('Rina')));
  });

  // Terjadi di perangkat: 401 di tengah pull-to-refresh menutup sesi dan
  // membuang controller sebelum refresh selesai.
  test('Refresh yang selesai setelah logout tidak membuat kesalahan', () async {
    final backend = FakeBackend();
    final controller = HelpdeskController(
      api: backend.client(),
      user: backend.user,
    );

    final pending = controller.refresh();
    controller.dispose();

    expect(await pending, isNotNull);
  });

  test('Tiket baru ke unit saya masuk "Tugas saya" sebelum diambil', () async {
    final backend = FakeBackend();
    Map<String, dynamic> ticket(int id, int requester, int unit) => {
      'id': id,
      'number': 'WO-00$id',
      'kind': 'support',
      'title': 'Tiket $id',
      'status': 'open',
      'priority': 'normal',
      'created_at': '2026-12-16T01:00:00.000000Z',
      'requester': {'id': requester, 'name': 'Pengirim $id'},
      'unit': {'id': unit, 'name': unit == 1 ? 'ICT' : 'Lain'},
      'category': {'id': 11, 'name': 'Printer'},
      'assignees': <Object>[],
    };
    // Dibuat Super Admin (id 99) ke ICT, belum diambil siapa pun.
    backend.tickets[50] = ticket(50, 99, 1);
    // Permintaan saya sendiri ke ICT: tetap di "Tiket saya" saja.
    backend.tickets[51] = ticket(51, 1, 1);
    // Antrean unit lain tidak terlihat oleh staf ICT.
    backend.tickets[52] = ticket(52, 99, 9);
    final api = backend.client();
    await api.login(FakeBackend.nik, FakeBackend.password);
    final controller = HelpdeskController(api: api, user: backend.user);
    addTearDown(controller.dispose);

    expect(await controller.refresh(), isNull);
    final keys = controller.assignedTickets.map((t) => t.key).toSet();
    expect(keys, contains('ticket-50'));
    expect(keys, isNot(contains('ticket-51')));
    expect(keys, isNot(contains('ticket-52')));
    // Tiket yang sedang saya kerjakan tetap ada.
    expect(keys, contains('ticket-104'));
  });

  // Bentuk-bentuk di bawah disalin dari log perangkat (15-12-2026).
  group('Bentuk asli server', () {
    final api = FakeBackend().client();

    // Nilai asli tiket #50 (16-12-2026): dibuat 08:54 WIB.
    test('created_at UTC tampil sebagai jam lokal HP', () {
      final ticket = ticketFromJson(
        {'id': 50, 'created_at': '2026-12-16T01:54:26.000000Z'},
        api,
        assignedView: true,
      );
      // Momen yang sama dengan JSON, tidak bergeser saat dibaca.
      expect(
        ticket.createdAt.isAtSameMomentAs(
          DateTime.utc(2026, 12, 16, 1, 54, 26),
        ),
        isTrue,
      );
      // Di zona WIB (seperti HP pengguna) tampil 08:54.
      if (DateTime.now().timeZoneOffset == const Duration(hours: 7)) {
        expect(formatTicketDate(ticket.createdAt), '16 Desember 2026, 08:54');
      }
    });

    test('metadata.staff memakai unit_ids', () {
      final [member] = staffFromMetadata({
        'staff': [
          {
            'id': 4,
            'name': 'Andi',
            'role': 'staff',
            'unit_ids': [1, 3],
          },
        ],
      });
      expect((member.id, member.name), (4, 'Andi'));
      expect(member.unitIds, [1, 3]);
    });

    test('peminjaman: kondisi dan catatan pengembalian terbaca', () {
      final loan = loanFromJson({
        'id': 1,
        'ticket_id': 9,
        'requester_id': 3,
        'status': 'returned',
        'handover_photo_id': 77,
        'due_at': '2026-12-20T00:00:00.000000Z',
        'checked_out_at': '2026-12-10T02:00:00.000000Z',
        'returned_at': '2026-12-12T02:00:00.000000Z',
        'purpose': 'Rapat',
        'return_note': 'Lengkap dengan charger',
        'created_at': '2026-12-09T02:00:00.000000Z',
        'ticket': {'id': 9, 'number': 'TK-0009', 'title': 'Pinjam'},
        'requester': {
          'id': 3,
          'name': 'Rina',
          'department': {'id': 2, 'name': 'Keuangan'},
        },
        'items': [
          {
            'id': 1,
            'asset_id': 7,
            'return_condition': 'damaged',
            'asset': {'id': 7, 'code': 'LP-01', 'name': 'Laptop'},
          },
        ],
      }, api);
      expect(loan.note, 'Lengkap dengan charger');
      expect(loan.items.single.condition, LoanCondition.damaged);
      expect(loan.until, isNotNull);
      expect(loan.ticketId, 9);
      expect(loan.handoverPhoto, isNotNull);
    });

    test('riwayat work order: detail menjadi catatan', () {
      final events = eventsFromJson([
        {
          'id': 1,
          'action': 'progress',
          'detail': 'Kabel diganti',
          'created_at': '2026-12-15T02:00:00.000000Z',
          'user': {'id': 5, 'name': 'Budi'},
          'photos': [],
        },
      ], api);
      expect(events.single.note, 'Kabel diganti');
      expect(events.single.actor, 'Budi');
    });

    // Bentuk asli work order uji di server, 23-12-2026.
    test('riwayat work order: status dibaca dari detail', () {
      Map<String, Object?> status(int minute, String detail) => {
        'action': 'status',
        'detail': detail,
        'created_at': '2026-12-23T08:$minute:00.000000Z',
        'user': {'id': 5, 'name': 'Budi'},
        'photos': [],
      };
      final events = eventsFromJson([
        status(35, 'in_progress → done'),
        status(34, 'done → in_progress • Masih bocor\nperlu dicek'),
        status(33, 'in_progress → done • Pipa diganti'),
      ], api);
      expect(
        [for (final event in events) (event.title, event.note)],
        [
          ('Status: Selesai', 'Pipa diganti'),
          ('Status: Diproses', 'Masih bocor\nperlu dicek'),
          ('Status: Selesai', null),
        ],
      );
    });

    // Teks asli server, 23-12-2026.
    test('riwayat tiket: catatan server dirapikan', () {
      String? note(String action, String detail) => eventsFromJson([
        {
          'action': action,
          'detail': detail,
          'user': {'id': 5, 'name': 'Budi'},
        },
      ], api).single.note;
      expect(note('taken', 'Budi'), null);
      expect(
        note('released', 'Budi • back to the open queue'),
        'Kembali ke antrean terbuka',
      );
      String title(String detail) => eventsFromJson([
        {
          'action': 'released',
          'detail': detail,
          'user': {'id': 5, 'name': 'Budi'},
        },
      ], api).single.title;
      expect(title('Budi'), 'Petugas melepas tugas');
      expect(title('back to the open queue'), 'Petugas melepas tugas');
      expect(title('Sari • back to the open queue'), 'Petugas dikeluarkan');
      expect(note('assigned', 'Assigned to: Sari'), 'Ditugaskan ke Sari');
      expect(note('assigned', 'Assigned to: Budi'), null);
      expect(note('note', 'Budi'), 'Budi');
      final old = eventsFromJson([
        {'action': 'status', 'detail': 'in_progress → resolved'},
      ], api).single;
      expect((old.title, old.note), ('Status: Selesai', null));
    });

    test('riwayat: status yang tidak dikenal tidak dibaca Terbuka', () {
      final event = eventsFromJson([
        {'action': 'status', 'detail': 'in_progress → archived'},
      ], api).single;
      expect(event.title, 'Status diperbarui');
      expect(event.note, 'in_progress → archived');
    });

    test('Dashboard hari tanpa tiket tetap punya angka nol untuk grafik', () {
      final stats = dashboardFromJson({
        'counts': <Object>[],
        'volume': {'hour': <Object>[]},
      });
      expect(stats.statusCounts, {
        TicketStatus.open: 0,
        TicketStatus.active: 0,
        TicketStatus.done: 0,
      });
      expect(stats.hours, List.filled(24, 0));
    });

    test('dashboard tiket', () {
      final stats = dashboardFromJson({
        'counts': {'complete': 5, 'in_progress': 2, 'open': 1},
        'total': 8,
        'unassigned': 1,
        'my_tasks': 2,
        'open_tickets': [{}, {}],
        'volume': {
          'weekday': [0, 0, 0, 0, 0, 0, 0],
          'hour': [for (var h = 0; h < 24; h++) h == 8 ? 3 : 0],
          'daily': [
            {'date': '2026-12-01', 'n': 3},
            {'date': '2026-12-02', 'n': 5},
          ],
        },
        'assets_total': 9,
        'loans_pending': 1,
        'facility_open': 4,
      });
      expect(stats.total, 8);
      expect(stats.untaken, 1);
      expect(stats.hours[8], 3);
      expect(stats.loans, [(label: 'Menunggu', value: 1)]);
      expect(stats.itAssets, [(label: 'Total', value: 9)]);
      expect(stats.facilityJobs, [(label: 'Masih terbuka', value: 4)]);
    });
  });
}

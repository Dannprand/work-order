import 'dart:convert';

import 'package:helpdesk/api/api_client.dart';
import 'package:helpdesk/api/token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Server Helpdesk palsu untuk widget test. Bentuk JSON mengikuti koleksi
/// Postman dan respons login sungguhan; data disimpan di memori sehingga
/// aksi (buat tiket, ambil tugas, chat) benar-benar mengubah hasil berikutnya.
class FakeBackend {
  FakeBackend({this.role = 'staff', int extraAssigned = 0}) {
    _seed(extraAssigned);
  }

  static const nik = '2026000';
  static const password = '1';
  static const token = 'test-token';

  final String role;

  late final Map<String, dynamic> user = {
    'id': 1,
    'name': 'Staf Helpdesk',
    'username': nik,
    'email': 'demo@example.com',
    'email_verified_at': null,
    'created_at': '2026-12-01T02:00:00.000000Z',
    'updated_at': '2026-12-01T02:00:00.000000Z',
    'department_id': 1,
    'role': role,
    'is_active': true,
    'notify_requests': true,
    'dbuser_id': 624,
    'department': {
      'id': 1,
      'name': 'ICT',
      'accepts_tickets': true,
      'created_at': '2026-12-01T02:00:00.000000Z',
      'updated_at': '2026-12-01T02:00:00.000000Z',
    },
  };

  static const metadata = {
    'units': [
      {
        'id': 1,
        'name': 'ICT',
        'accepts_tickets': true,
        'categories': [
          {'id': 11, 'name': 'Printer', 'is_loan': false, 'fields': []},
          {
            'id': 12,
            'name': 'Jaringan',
            'is_loan': false,
            'fields': [
              {'id': 5, 'label': 'Nama ruangan', 'required': true},
            ],
          },
          {'id': 13, 'name': 'Pinjam perangkat IT', 'is_loan': true},
        ],
      },
    ],
    'my_units': [1],
    'departments': [
      {'id': 1, 'name': 'ICT', 'accepts_tickets': true},
      {'id': 2, 'name': 'Keuangan', 'accepts_tickets': false},
      {'id': 8, 'name': 'Building & Facility', 'accepts_tickets': false},
    ],
    'it_unit_id': 1,
    'facility_unit_id': 8,
    'max_assignees': 2,
    'max_upload_kb': 2048,
    'facility_access': false,
    'staff': [],
  };

  final tickets = <int, Map<String, dynamic>>{};
  final jobs = <int, Map<String, dynamic>>{};
  final messages = <int, List<Map<String, dynamic>>>{};
  final activities = <int, List<Map<String, dynamic>>>{};
  final assets = <int, Map<String, dynamic>>{};
  final loans = <int, Map<String, dynamic>>{};
  int _nextId = 200;

  /// Staf ICT melihat semua barang dan peminjaman; pengguna lain hanya
  /// barang tersedia dan pinjamannya sendiri.
  bool get _isIt => role == 'staff';

  static Map<String, dynamic> _person(int id, String name, String dept) => {
    'id': id,
    'name': name,
    'department': {'id': id + 10, 'name': dept},
  };

  static Map<String, dynamic> get _me => _person(1, 'Staf Helpdesk', 'ICT');

  static Map<String, dynamic> _photo(int id, String name) => {
    'id': id,
    'original_name': name,
    'mime': 'image/png',
    'size': 68,
    'url': 'files/$id',
  };

  void _seed(int extraAssigned) {
    // Tiket saya (saya pengirim).
    tickets[3] = {
      'id': 3,
      'number': 'WO-0003',
      'kind': 'support',
      'title': 'Printer administrasi offline',
      'description_html':
          '<p>Printer tidak terdeteksi oleh komputer.</p><p>Mohon periksa.</p>',
      'status': 'in_progress',
      'priority': 'high',
      'created_at': '2026-12-02T02:15:00.000000Z',
      'requester': _me,
      'unit': {'id': 1, 'name': 'ICT'},
      'category': {'id': 11, 'name': 'Printer'},
      'assignees': [
        {'id': 7, 'name': 'Budi Santoso'},
      ],
      'custom_fields': [],
      'attachments': [],
    };
    tickets[1] = {
      'id': 1,
      'number': 'WO-0001',
      'kind': 'support',
      'title': 'Penggantian keyboard',
      'description_html': '<p>Beberapa tombol keyboard tidak berfungsi.</p>',
      'status': 'complete',
      'priority': 'normal',
      'created_at': '2026-11-30T01:45:00.000000Z',
      'requester': _me,
      'unit': {'id': 1, 'name': 'ICT'},
      'category': {'id': 11, 'name': 'Printer'},
      'assignees': [
        {'id': 8, 'name': 'Siti Rahma'},
      ],
      'attachments': [],
    };
    jobs[2] = {
      'id': 2,
      'number': 'BF-0002',
      'description': 'AC ruang tunggu tidak dingin',
      'location': 'Ruang tunggu',
      'floor': '1',
      'status': 'open',
      'priority': 'normal',
      'created_at': '2026-12-01T07:30:00.000000Z',
      'requester': _me,
      'assignee': null,
      'photos': [_photo(31, 'ac.png')],
    };

    // Tugas saya (saya petugas atau unit saya).
    tickets[104] = {
      'id': 104,
      'number': 'WO-0104',
      'kind': 'support',
      'title': 'Siapkan akses aplikasi untuk staf baru',
      'description_html': '<p>Buat akun untuk staf baru.</p>',
      'status': 'in_progress',
      'priority': 'urgent',
      'created_at': '2026-12-02T01:05:00.000000Z',
      'requester': _person(20, 'Kartika Putri', 'Sumber Daya Manusia'),
      'unit': {'id': 1, 'name': 'ICT'},
      'category': {'id': 11, 'name': 'Aplikasi'},
      'assignees': [
        {'id': 1, 'name': 'Staf Helpdesk'},
      ],
      'custom_fields': [
        {'label': 'Nama aplikasi', 'value': 'SIMRS'},
      ],
      'attachments': [
        _photo(41, 'layar-login.png'),
        _photo(42, 'pesan-galat.png'),
        _photo(43, 'hak-akses.png'),
        {
          'id': 44,
          'original_name': 'formulir.pdf',
          'mime': 'application/pdf',
          'size': 1200,
          'url': 'files/44',
        },
      ],
    };
    tickets[103] = {
      'id': 103,
      'number': 'WO-0103',
      'kind': 'support',
      'title': 'Periksa koneksi komputer ruang rapat',
      'description_html': '<p>Koneksi putus berkala.</p>',
      'status': 'open',
      'priority': 'normal',
      'created_at': '2026-12-01T06:20:00.000000Z',
      'requester': _person(21, 'Andi Wijaya', 'Administrasi'),
      'unit': {'id': 1, 'name': 'ICT'},
      'category': {'id': 12, 'name': 'Jaringan'},
      'assignees': [],
      'attachments': [],
    };
    for (var index = 1; index <= extraAssigned; index++) {
      tickets[104 + index] = {
        'id': 104 + index,
        'number': 'WO-${(104 + index).toString().padLeft(4, '0')}',
        'kind': 'support',
        'title': 'Tugas uji $index',
        'description_html': '<p>Deskripsi tugas uji $index</p>',
        'status': index.isEven ? 'in_progress' : 'open',
        'priority': 'normal',
        'created_at': '2026-12-02T0$index:00:00.000000Z',
        'requester': _person(30 + index, 'Pengirim uji $index', 'Keuangan'),
        'unit': {'id': 1, 'name': 'ICT'},
        'category': {'id': 11, 'name': 'Printer'},
        'assignees': index.isEven
            ? [
                {'id': 1, 'name': 'Staf Helpdesk'},
              ]
            : [],
        'attachments': [],
      };
    }

    for (final (id, code, name, status) in [
      (1, 'IT-001', 'Laptop Lenovo ThinkPad', 'borrowed'),
      (2, 'IT-002', 'Proyektor Epson', 'available'),
      (3, 'IT-003', 'Laptop Dell Latitude', 'available'),
      (4, 'IT-004', 'Speaker portabel', 'maintenance'),
    ]) {
      assets[id] = {
        'id': id,
        'code': code,
        'name': name,
        'serial': 'SN$id',
        'location': 'Ruang ICT',
        'status': status,
        'active_loan': null,
      };
    }
    loans[50] = {
      'id': 50,
      'status': 'borrowed',
      'purpose': 'Pelatihan staf baru',
      'borrower': _me,
      'assets': [assets[1]],
      'created_at': '2026-11-28T02:00:00.000000Z',
      'checked_out_at': '2026-11-28T03:00:00.000000Z',
      'returned_at': null,
      'note': null,
      'ticket_id': 3,
    };
    assets[1]!['active_loan'] = {'id': 50, 'borrower': _me};
    loans[51] = {
      'id': 51,
      'status': 'pending',
      'purpose': 'Rapat koordinasi bulanan',
      'borrower': _person(20, 'Kartika Putri', 'Sumber Daya Manusia'),
      'assets': [assets[2]],
      'created_at': '2026-12-07T01:00:00.000000Z',
      'note': null,
    };

    messages[3] = [
      {
        'id': 1,
        'user': {'id': 7, 'name': 'Budi Santoso'},
        'body': 'Halo, printer sedang saya periksa.',
        'body_html': null,
        'attachments': [],
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
      {
        'id': 2,
        'user': {'id': 1, 'name': 'Staf Helpdesk'},
        'body': 'Terima kasih, saya tunggu.',
        'body_html': null,
        'attachments': [],
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
    ];
    activities[104] = [
      {
        'action': 'taken',
        'user': {'id': 1, 'name': 'Staf Helpdesk'},
        'note': 'Saya tangani.',
        'created_at': '2026-12-02T01:30:00.000000Z',
      },
      {
        'action': 'created',
        'user': {'id': 20, 'name': 'Kartika Putri'},
        'created_at': '2026-12-02T01:05:00.000000Z',
      },
    ];
  }

  /// Tiket yang sedang dikerjakan saya atau terbuka di unit saya; sama
  /// seperti `GET /tickets?mine=1` untuk staf ICT.
  bool _isMine(Map<String, dynamic> ticket) =>
      ticket['requester']['id'] != 1 &&
      (ticket['status'] == 'open' ||
          (ticket['assignees'] as List).any((a) => a['id'] == 1));

  ApiClient client({TokenStore? store}) => ApiClient(
    tokenStore: store ?? MemoryTokenStore(),
    httpClient: MockClient(_handle),
  );

  static http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  static Map<String, dynamic> _page(List<Map<String, dynamic>> rows) => {
    'data': rows,
    'current_page': 1,
    'last_page': 1,
    'per_page': 50,
    'total': rows.length,
  };

  /// PNG 1x1 transparan, cukup untuk dimuat Image.memory.
  static final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  Future<http.Response> _handle(http.Request request) async {
    final path = request.url.path.replaceFirst('/helpdesk/api/v1/', '');
    final method = request.method;
    final body =
        request.body.isNotEmpty &&
            (request.headers['content-type'] ?? '').contains('json')
        ? jsonDecode(request.body) as Map<String, dynamic>
        : const <String, dynamic>{};

    if (path == 'login' && method == 'POST') {
      if (body['username'] == nik && body['password'] == password) {
        return _json({'token': token, 'user': user});
      }
      const message =
          'Incorrect employee ID (NIK) or password, or the account is inactive.';
      return _json({
        'message': message,
        'errors': {
          'username': [message],
        },
      }, 422);
    }

    if (request.headers['Authorization'] != 'Bearer $token') {
      return _json({'message': 'Unauthenticated.'}, 401);
    }

    final segments = path.split('/');
    final id = segments.length > 1 ? int.tryParse(segments[1]) ?? 0 : 0;

    switch ((method, segments.first, segments.length)) {
      case ('GET', 'me', 1):
        return _json(user);
      case ('PATCH', 'me', 1):
        if (body['current_password'] != password) {
          return _json({
            'message': 'The password is incorrect.',
            'errors': {
              'current_password': ['Kata sandi salah.'],
            },
          }, 422);
        }
        user['email'] = body['email'];
        return _json(user);
      case ('POST', 'logout', 1):
        return http.Response('', 204);
      case ('GET', 'metadata', 1):
        return _json(metadata);
      case ('GET', 'my-requests', 1):
        return _json(
          _page(
            [
              for (final job in jobs.values)
                if (job['requester']['id'] == 1)
                  {'type': 'facility', 'item': job},
              for (final ticket in tickets.values)
                if (ticket['requester']['id'] == 1)
                  {'type': 'ticket', 'item': ticket},
            ]..sort(
              (a, b) => (b['item'] as Map)['created_at'].compareTo(
                (a['item'] as Map)['created_at'],
              ),
            ),
          ),
        );
      case ('GET', 'tickets', 1):
        return _json(
          _page(
            tickets.values.where(_isMine).toList()
              ..sort((a, b) => b['created_at'].compareTo(a['created_at'])),
          ),
        );
      case ('POST', 'tickets', 1):
        final newId = _nextId++;
        tickets[newId] = {
          'id': newId,
          'number': 'WO-${newId.toString().padLeft(4, '0')}',
          'kind': 'support',
          'title': body['title'],
          'description_html': body['description_html'],
          'status': 'open',
          'priority': 'normal',
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'requester': _me,
          'unit': {'id': body['unit_id'], 'name': 'ICT'},
          'category': {'id': body['category_id'], 'name': 'Printer'},
          'assignees': [],
          'custom_fields': (body['fields'] as Map).isEmpty
              ? []
              : [
                  for (final MapEntry(:key, :value)
                      in (body['fields'] as Map).entries)
                    {'label': 'Isian $key', 'value': value},
                ],
          'attachments': [],
        };
        return _json(tickets[newId]!, 201);
      case ('GET', 'tickets', 2):
        return tickets[id] == null
            ? _json({'message': 'Not found.'}, 404)
            : _json(tickets[id]!);
      case ('GET', 'tickets', 3) when segments[2] == 'activities':
        return _json(_page(activities[id] ?? []));
      case ('GET', 'tickets', 3) when segments[2] == 'messages':
        return _json({'data': messages[id] ?? []});
      case ('POST', 'tickets', 3) when segments[2] == 'messages':
        if (tickets[id]!['status'] == 'complete') {
          return _json({'message': 'Chat is closed.'}, 409);
        }
        final message = {
          'id': 1000 + (messages[id]?.length ?? 0),
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'body': body['body'],
          'body_html': null,
          'attachments': [],
          'created_at': DateTime.now().toUtc().toIso8601String(),
        };
        (messages[id] ??= []).add(message);
        return _json(message, 201);
      case ('PATCH', 'tickets', 3) when segments[2] == 'assign':
        final ticket = tickets[id]!;
        ticket['assignees'] = [
          ...ticket['assignees'] as List,
          {'id': body['assignee_id'], 'name': 'Staf Helpdesk'},
        ];
        ticket['status'] = 'in_progress';
        (activities[id] ??= []).insert(0, {
          'action': 'taken',
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        return _json(ticket);
      case ('POST', 'tickets', 3) when segments[2] == 'release':
        final ticket = tickets[id]!;
        ticket['assignees'] = [
          for (final a in ticket['assignees'] as List)
            if (a['id'] != 1) a,
        ];
        if ((ticket['assignees'] as List).isEmpty) ticket['status'] = 'open';
        return _json(ticket);
      case ('PATCH', 'tickets', 3) when segments[2] == 'status':
        tickets[id]!['status'] = body['status'];
        (activities[id] ??= []).insert(0, {
          'action': 'status',
          'to': body['status'],
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'note': body['note'],
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        return _json(tickets[id]!);
      case ('GET', 'facility-jobs', 2):
        return _json(jobs[id]!);
      case ('GET', 'facility-jobs', 3) when segments[2] == 'activities':
        return _json(_page(const []));
      case ('POST', 'attachments', 1):
        return _json({'id': _nextId++, 'original_name': 'foto.jpg'}, 201);
      case ('GET', 'assets', 1):
        final status = request.url.queryParameters['status'];
        return _json(
          _page([
            for (final asset in assets.values)
              if ((_isIt || asset['status'] == 'available') &&
                  (status == null || asset['status'] == status))
                asset,
          ]),
        );
      case ('PATCH', 'assets', 3) when segments[2] == 'status':
        final asset = assets[id]!;
        if (asset['status'] == 'reserved' || asset['status'] == 'borrowed') {
          return _json({'message': 'Item is in use.'}, 409);
        }
        asset['status'] = body['status'];
        return _json(asset);
      case ('GET', 'loans', 1):
        return _json(
          _page(
            [
              for (final loan in loans.values)
                if (_isIt || loan['borrower']['id'] == 1) loan,
            ]..sort((a, b) => b['created_at'].compareTo(a['created_at'])),
          ),
        );
      case ('POST', 'loans', 1):
        final chosen = [
          for (final id in body['asset_ids'] as List) assets[id]!,
        ];
        if (chosen.any((asset) => asset['status'] != 'available')) {
          return _json({'message': 'Item is no longer available.'}, 409);
        }
        final newId = _nextId++;
        loans[newId] = {
          'id': newId,
          'status': 'pending',
          'purpose': body['purpose'],
          'borrower': _me,
          'assets': chosen,
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'note': null,
        };
        return _json(loans[newId]!, 201);
      case ('PATCH', 'loans', 3) when segments[2] == 'transition':
        final loan = loans[id]!;
        final items = (loan['assets'] as List).cast<Map<String, dynamic>>();
        void setAssets(String status) {
          for (final item in items) {
            assets[item['id']]!['status'] = status;
          }
        }
        switch (body['action']) {
          case 'approve':
            loan['status'] = 'approved';
            setAssets('reserved');
          case 'reject' || 'cancel':
            loan['status'] = body['action'] == 'reject'
                ? 'rejected'
                : 'cancelled';
            setAssets('available');
          case 'checkout':
            loan['status'] = 'borrowed';
            setAssets('borrowed');
          case 'return':
            final conditions = body['conditions'] as Map;
            loan['status'] = 'returned';
            loan['returned_at'] = DateTime.now().toUtc().toIso8601String();
            loan['assets'] = [
              for (final item in items)
                {
                  ...item,
                  'pivot': {'condition': conditions['${item['id']}']},
                },
            ];
            for (final item in items) {
              assets[item['id']]!['status'] =
                  conditions['${item['id']}'] == 'damaged'
                  ? 'maintenance'
                  : 'available';
            }
        }
        loan['note'] = body['note'];
        return _json(loan);
      case ('GET', 'files', 2):
        return http.Response.bytes(
          _png,
          200,
          headers: {'content-type': 'image/png'},
        );
    }
    return _json({'message': 'Route $method $path tidak ada.'}, 404);
  }
}

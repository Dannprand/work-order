import 'dart:convert';

import 'package:helpdesk/api/api_client.dart';
import 'package:helpdesk/api/token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Server Helpdesk palsu untuk widget test. Bentuk JSON mengikuti koleksi
/// Postman dan respons login sungguhan; data disimpan di memori sehingga
/// aksi (buat tiket, ambil tugas, chat) benar-benar mengubah hasil berikutnya.
class FakeBackend {
  FakeBackend({
    this.role = 'staff',
    this.departmentId = 1,
    int extraAssigned = 0,
    this.extraStaff = const [],
  }) {
    _seed(extraAssigned);
  }

  static const nik = '2026000';
  static const password = '1';
  static const token = 'test-token';

  final String role;

  /// Nama staf ICT tambahan (id 50 dan seterusnya), untuk daftar panjang.
  final List<String> extraStaff;

  List<Map<String, dynamic>> get _staff => [
    ...metadata['staff']! as List<Map<String, dynamic>>,
    for (final (index, name) in extraStaff.indexed)
      {
        'id': 50 + index,
        'name': name,
        'role': 'staff',
        'unit_ids': [1],
      },
  ];

  /// 1 = ICT, 8 = Building & Facility (lihat `metadata`).
  final int departmentId;

  late final Map<String, dynamic> user = {
    'id': 1,
    'name': 'Staf Helpdesk',
    'username': nik,
    'email': 'demo@example.com',
    'email_verified_at': null,
    'created_at': '2026-12-01T02:00:00.000000Z',
    'updated_at': '2026-12-01T02:00:00.000000Z',
    'department_id': departmentId,
    'role': role,
    'is_active': true,
    'notify_requests': true,
    'dbuser_id': 624,
    'department': {
      'id': departmentId,
      'name': departmentId == 8 ? 'Building & Facility' : 'ICT',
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
    'staff': [
      // Bentuk asli server (terlihat 15-12-2026).
      {
        'id': 1,
        'name': 'Staf Helpdesk',
        'role': 'staff',
        'unit_ids': [1],
      },
      {
        'id': 2,
        'name': 'Rina Lestari',
        'role': 'staff',
        'unit_ids': [1],
      },
      {
        'id': 5,
        'name': 'Budi Santoso',
        'role': 'staff',
        'unit_ids': [8],
      },
    ],
  };

  final tickets = <int, Map<String, dynamic>>{};
  final jobs = <int, Map<String, dynamic>>{};

  int metadataRequests = 0;

  /// Menahan balasan `my-requests` sampai selesai, seperti server lambat.
  Future<void>? listGate;

  /// Isi `POST facility-jobs` terakhir.
  Map<String, dynamic>? lastFacilityReport;
  final messages = <int, List<Map<String, dynamic>>>{};

  /// Nilai `before` setiap permintaan pesan, untuk memeriksa paging.
  final messageRequests = <int?>[];

  /// Pengguna dan departemen untuk halaman Super Admin.
  final adminUsers = <int, Map<String, dynamic>>{};
  final departmentRows = <int, Map<String, dynamic>>{};

  /// Isi `PATCH users/{id}` terakhir: server hanya menerima yang berubah.
  Map<String, dynamic>? lastUserPatch;

  /// Pengguna dengan riwayat tiket atau peminjaman (tidak bisa dihapus).
  static const usersWithHistory = {1, 20};

  /// Query `from`/`to` tiap permintaan `GET dashboard`.
  final dashboardRequests = <Map<String, String>>[];

  /// Server yang masuk lewat database karyawan menolak daftar mandiri (403).
  bool registrationOff = false;
  static const registerCode = '123456';
  static const resetToken = 'reset-abc';

  /// Data langkah pertama daftar akun yang menunggu kode.
  Map<String, dynamic>? pendingRegistration;
  int registerCodeRequests = 0;
  final forgotRequests = <String>[];

  /// Kata sandi baru dari `reset-password`.
  String? resetPasswordTo;

  /// Id unggahan yang dihapus lewat `DELETE attachments/{id}`.
  final deletedUploads = <int>[];

  /// Semua id unggahan, berurutan.
  final uploads = <int>[];

  /// Unggahan ke-N (mulai 1) ditolak server, untuk menguji pembersihan.
  int? failUploadAt;

  /// HP yang didaftarkan lewat `POST devices`.
  final devices = <Map<String, dynamic>>[];
  bool devicesOff = false;
  String? logoutFid;

  /// Channel yang dimintakan tanda tangan lewat `/broadcasting/auth`.
  final authorizedChannels = <String>[];
  final activities = <int, List<Map<String, dynamic>>>{};
  final assets = <int, Map<String, dynamic>>{};
  final facilityActivities = <int, List<Map<String, dynamic>>>{};

  /// Formulir 007/008 per id, dengan `job_id`.
  final facilityForms = <int, Map<String, dynamic>>{};
  final loans = <int, Map<String, dynamic>>{};
  int _nextId = 200;

  /// Staf ICT melihat semua barang dan peminjaman; pengguna lain hanya
  /// barang tersedia dan pinjamannya sendiri.
  bool get _isIt => role == 'staff' && departmentId == 1;

  bool get _isFacility => role == 'staff' && departmentId == 8;

  final facilityAssets = <int, Map<String, dynamic>>{};

  /// Ukuran halaman inventaris dibuat kecil agar "Muat lagi" teruji.
  static const facilityPageSize = 2;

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

  void _seedAdmin() {
    for (final (id, name, accepts, tickets) in [
      (1, 'ICT', true, 12),
      (2, 'Keuangan', false, 0),
      (3, 'Administrasi', false, 4),
      (8, 'Building & Facility', true, 6),
      for (var n = 1; n <= 6; n++) (20 + n, 'Unit uji $n', false, 0),
    ]) {
      departmentRows[id] = {
        'id': id,
        'name': name,
        'accepts_tickets': accepts,
        'tickets_count': tickets,
      };
    }
    Map<String, dynamic> person(
      int id,
      String name,
      String nik,
      String role,
      int? department, {
      bool active = true,
    }) => {
      'id': id,
      'name': name,
      'username': nik,
      'email': '$nik@example.com',
      'department_id': department,
      'department': department == null
          ? null
          : {'id': department, 'name': departmentRows[department]!['name']},
      'role': role,
      'is_active': active,
      'notify_requests': role != 'requester',
    };
    adminUsers[1] = {...person(1, 'Staf Helpdesk', nik, role, departmentId)};
    adminUsers[2] = person(2, 'Rina Lestari', '2026002', 'staff', 1);
    adminUsers[5] = person(5, 'Budi Santoso', '2026005', 'staff', 8);
    adminUsers[20] = person(20, 'Kartika Putri', '2026020', 'requester', 3);
    adminUsers[30] = person(
      30,
      'Akun Lama',
      '2026030',
      'requester',
      2,
      active: false,
    );
  }

  int _usersIn(int department) =>
      adminUsers.values.where((u) => u['department_id'] == department).length;

  void _seed(int extraAssigned) {
    _seedAdmin();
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
    Map<String, dynamic> job(
      int id,
      String description,
      String status,
      Map<String, dynamic>? assignee,
    ) => {
      'id': id,
      'number': 'BF-${id.toString().padLeft(4, '0')}',
      'description': description,
      'location': 'Koridor',
      'floor': '2',
      'status': status,
      'priority': 'normal',
      'job_type': status == 'open' ? null : 'Corrective',
      'scope': status == 'open' ? null : 'Listrik',
      'scope_engineering': status == 'open' ? null : 'In-house',
      'scale': status == 'open' ? null : 'minor',
      'analysis': null,
      'progress_note': null,
      'opened_at': status == 'open' ? null : '2026-12-03T01:00:00.000000Z',
      'done_at': status == 'done' ? '2026-12-04T01:00:00.000000Z' : null,
      'created_at': '2026-12-0${id - 2}T01:00:00.000000Z',
      'requester': _person(21, 'Andi Wijaya', 'Administrasi'),
      'assignee': assignee,
      'asset': null,
      'photos': [_photo(30 + id, 'kerusakan-$id.png')],
    };
    jobs[5] = job(5, 'Lampu koridor lantai 2 mati', 'open', null);
    jobs[6] = job(6, 'Stop kontak ruang perawat longgar', 'in_progress', {
      'id': 1,
      'name': 'Staf Helpdesk',
    });
    jobs[7] = job(7, 'Pintu gudang macet', 'done', {
      'id': 7,
      'name': 'Budi Santoso',
    });
    facilityForms[1] = {
      'id': 1,
      'job_id': 6,
      'type': 'damage',
      'user': {'id': 1, 'name': 'Staf Helpdesk'},
      'updated_at': '2026-12-03T06:00:00.000000Z',
      'data': {
        'date': '2026-12-03',
        'unit': 'ENG',
        'requester_name': 'Andi Wijaya',
        'technician_name': 'Staf Helpdesk',
        'reporter_unit': 'Administrasi',
        'location': 'Koridor, Lantai 2',
        'asset_name': 'Stop kontak',
        'asset_brand': '',
        'asset_sn': '',
        'chronology': 'Stop kontak longgar.',
        'analysis': 'Kabel aus',
        'estimate_date': null,
        'items': [
          {'name': 'Stop kontak', 'spec': '2 lubang', 'qty': '1', 'extra': ''},
        ],
        'attachments': [0],
        'signature_note': 'dipertahankan',
      },
    };
    facilityActivities[6] = [
      {
        'action': 'taken',
        'user': {'id': 1, 'name': 'Staf Helpdesk'},
        'note': 'Dicek siang ini.',
        'photos': [],
        'created_at': '2026-12-03T01:00:00.000000Z',
      },
      {
        'action': 'update',
        'user': {'id': 1, 'name': 'Staf Helpdesk'},
        'note': 'Kabel diganti sebagian.',
        'photos': [_photo(61, 'progres.png')],
        'created_at': '2026-12-03T05:00:00.000000Z',
      },
    ];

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
        _photo(42, 'pesan-kesalahan.png'),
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
    for (final (id, no, name, condition, floor) in [
      (1, 'BF/CLM/AC/001', 'AC Split 1.5 PK', 'good', '3'),
      (2, 'BF/CLM/AC/002', 'AC Split 2 PK', 'damaged', '2'),
      (3, 'BF/CLM/GEN/001', 'Genset 500 kVA', 'good', '1'),
    ]) {
      facilityAssets[id] = {
        'id': id,
        'inventory_no': no,
        'name': name,
        'brand': 'Panasonic',
        'model': 'CS-PN12',
        'serial_number': null,
        'company': 'CLM',
        'division': 'Engineering',
        'location': 'Ruang rapat',
        'floor': floor,
        'procurement_year': 2024,
        'division_item_no': null,
        'ownership': 'hospital',
        'condition': condition,
        'notes': null,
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

  /// `mine=1`: tiket yang sedang saya kerjakan (saya salah satu petugas).
  bool _isWorking(Map<String, dynamic> ticket) =>
      (ticket['assignees'] as List).any((a) => a['id'] == 1);

  /// Tanpa `mine`: staf melihat antrean unitnya ditambah permintaannya
  /// sendiri; Super Admin melihat semua (Postman: GET /tickets).
  bool _isVisible(Map<String, dynamic> ticket) =>
      role == 'super_admin' ||
      ticket['requester']['id'] == 1 ||
      (role == 'staff' && ticket['unit']['id'] == departmentId);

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
        // Jenisnya dicek dulu: isi unggahan foto bukan teks UTF-8.
        (request.headers['content-type'] ?? '').contains('json') &&
            request.body.isNotEmpty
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

    if (path == 'register/code' && method == 'POST') {
      if (registrationOff) {
        return _json({'message': 'Registration is disabled.'}, 403);
      }
      if (body['username'] == nik) {
        return _json({
          'message': 'The username has already been taken.',
          'errors': {
            'username': ['NIK sudah terdaftar.'],
          },
        }, 422);
      }
      registerCodeRequests++;
      pendingRegistration = body;
      return _json({
        'ok': true,
        'email': body['email'],
        'expires_in': 900,
        'resend_in': 60,
      });
    }
    if (path == 'register' && method == 'POST') {
      final pending = pendingRegistration;
      if (pending == null || body['email'] != pending['email']) {
        return _json({
          'message': 'Request a new code.',
          'errors': {
            'email': ['Minta kode baru.'],
          },
        }, 422);
      }
      if (body['code'] != registerCode) {
        return _json({
          'message': 'The code is wrong.',
          'errors': {
            'code': ['Kode salah. Sisa 4 percobaan.'],
          },
        }, 422);
      }
      return _json({
        'token': token,
        'user': {
          ...user,
          'id': 1,
          'name': pending['name'],
          'username': pending['username'],
          'email': pending['email'],
          'role': 'requester',
        },
      }, 201);
    }
    if (path == 'forgot-password' && method == 'POST') {
      forgotRequests.add(body['login'] as String);
      return _json({
        'message': 'If the account exists, a reset link has been emailed.',
      });
    }
    if (path == 'reset-password' && method == 'POST') {
      if (body['token'] != resetToken || body['email'] != user['email']) {
        return _json({
          'message': 'This password reset token is invalid.',
          'errors': {
            'token': ['Tautan tidak berlaku atau sudah kedaluwarsa.'],
          },
        }, 422);
      }
      resetPasswordTo = body['password'] as String;
      return _json({'message': 'Your password has been reset.'});
    }

    if (request.headers['Authorization'] != 'Bearer $token') {
      return _json({'message': 'Unauthenticated.'}, 401);
    }

    if (path.endsWith('broadcasting/auth') && method == 'POST') {
      final channel = request.bodyFields['channel_name']!;
      authorizedChannels.add(channel);
      return _json({'auth': 'app-key:sig-${request.bodyFields['socket_id']}'});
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
      case ('POST', 'devices', 1):
        if (devicesOff) return _json({'message': 'Not Found'}, 404);
        devices.add(body);
        return http.Response('', 204);
      case ('POST', 'logout', 1):
        logoutFid = body['fid'] as String?;
        return http.Response('', 204);
      case ('GET', 'users' || 'departments', _) when role != 'super_admin':
      case ('POST' || 'PATCH' || 'DELETE', 'users' || 'departments', _)
          when role != 'super_admin':
        return _json({'message': 'This action is unauthorized.'}, 403);
      case ('GET', 'users', 1):
        final query = request.url.queryParameters;
        final q = (query['q'] ?? '').toLowerCase();
        final matches = [
          for (final u in adminUsers.values)
            if ((q.isEmpty ||
                    '${u['name']} ${u['username']} ${u['email']}'
                        .toLowerCase()
                        .contains(q)) &&
                (query['status'] == null ||
                    (query['status'] == 'active') == u['is_active']))
              u,
        ];
        final rows = [
          for (final u in matches)
            if (query['role'] == null || u['role'] == query['role']) u,
        ];
        return _json({
          ..._page(rows),
          'tabs': {
            for (final r in ['super_admin', 'staff', 'requester'])
              r: matches.where((u) => u['role'] == r).length,
          },
          'summary': {'active': matches.where((u) => u['is_active']).length},
        });
      case ('POST', 'users', 1):
        if (adminUsers.values.any((u) => u['username'] == body['username'])) {
          return _json({
            'message': 'The username has already been taken.',
            'errors': {
              'username': ['NIK sudah dipakai.'],
            },
          }, 422);
        }
        final department = departmentRows[body['department_id']];
        if (body['role'] == 'staff' &&
            !(department?['accepts_tickets'] == true)) {
          return _json({
            'message': 'Staff must belong to a unit that accepts tickets.',
            'errors': {
              'department_id': ['Departemen staf harus menerima tiket.'],
            },
          }, 422);
        }
        final newId = _nextId++;
        adminUsers[newId] = {
          ...body,
          'id': newId,
          'department': department == null
              ? null
              : {'id': department['id'], 'name': department['name']},
        }..remove('password');
        return _json(adminUsers[newId]!, 201);
      case ('PATCH', 'users', 2):
        lastUserPatch = body;
        if (id == 1 &&
            (body['is_active'] == false ||
                (body.containsKey('role') && body['role'] != role))) {
          return _json({
            'message': 'You cannot deactivate or demote yourself.',
            'errors': {
              'role': ['Tidak bisa mengubah akun sendiri.'],
            },
          }, 422);
        }
        final user = adminUsers[id]!..addAll(body);
        user.remove('password');
        if (body['department_id'] case final int department) {
          user['department'] = {
            'id': department,
            'name': departmentRows[department]!['name'],
          };
        }
        return _json(user);
      case ('DELETE', 'users', 2):
        if (usersWithHistory.contains(id)) {
          return _json({'message': 'This user has history.'}, 409);
        }
        adminUsers.remove(id);
        return http.Response('', 204);
      case ('GET', 'departments', 1):
        final q = (request.url.queryParameters['q'] ?? '').toLowerCase();
        final page =
            int.tryParse(request.url.queryParameters['page'] ?? '') ?? 1;
        final rows = [
          for (final d in departmentRows.values)
            if ('${d['name']}'.toLowerCase().contains(q))
              {...d, 'users_count': _usersIn(d['id'] as int)},
        ];
        final last = ((rows.length - 1) ~/ 8) + 1;
        return _json({
          'data': rows.skip((page - 1) * 8).take(8).toList(),
          'current_page': page,
          'last_page': rows.isEmpty ? 1 : last,
          'per_page': 8,
          'total': rows.length,
        });
      case ('POST', 'departments', 1):
        if (departmentRows.values.any((d) => d['name'] == body['name'])) {
          return _json({
            'message': 'The name has already been taken.',
            'errors': {
              'name': ['Nama departemen sudah ada.'],
            },
          }, 422);
        }
        final newId = _nextId++;
        departmentRows[newId] = {
          'id': newId,
          'name': body['name'],
          'accepts_tickets': false,
          'tickets_count': 0,
        };
        return _json(departmentRows[newId]!, 201);
      case ('PATCH', 'departments', 2):
        if (id == 1 || id == 8) {
          return _json({
            'message': 'This department cannot be renamed.',
            'errors': {
              'name': ['Unit ini tidak bisa diganti namanya.'],
            },
          }, 422);
        }
        departmentRows[id]!['name'] = body['name'];
        return _json(departmentRows[id]!);
      case ('DELETE', 'departments', 2):
        if (_usersIn(id) > 0 || departmentRows[id]!['tickets_count'] != 0) {
          return _json({'message': 'The department is in use.'}, 409);
        }
        departmentRows.remove(id);
        return http.Response('', 204);
      case ('GET', 'dashboard', 1):
        dashboardRequests.add(request.url.queryParameters);
        if (role == 'requester') {
          return _json({'message': 'This action is unauthorized.'}, 403);
        }
        // Mode Building & Facility belum pernah terlihat dari server; ini
        // mengikuti dugaan di `dashboardFromJson`.
        if (_isFacility) {
          return _json({
            'mode': 'facility',
            'counts': {'open': 1, 'in_progress': 1, 'done': 1},
            'open_jobs': [jobs[5]],
            'inventory': {'good': 2, 'damaged': 1},
          });
        }
        // Bentuk asli server (terlihat 15-12-2026), dengan angka contoh.
        final narrow = request.url.queryParameters.containsKey('from');
        return _json({
          'counts': {
            'complete': narrow ? 12 : 40,
            'in_progress': 3,
            'open': narrow ? 4 : 9,
          },
          'period': {
            'from': request.url.queryParameters['from'],
            'to': request.url.queryParameters['to'],
          },
          'total': narrow ? 19 : 52,
          'unassigned': 1,
          'my_tasks': 2,
          'open_tickets': [tickets[103]],
          'recent_activities': [],
          'volume': {
            'weekday': [0, 2, 7, 0, 4, 0, 0],
            'hour': [
              for (var h = 0; h < 24; h++)
                h == 8
                    ? 5
                    : h == 9
                    ? 2
                    : 0,
            ],
            'daily': [
              {'date': '2026-12-01', 'n': 2},
              {'date': '2026-12-02', 'n': 7},
              {'date': '2026-12-03', 'n': 0},
              {'date': '2026-12-04', 'n': 4},
            ],
          },
          'assets_available': 6,
          'assets_total': 9,
          'assets_borrowed': 2,
          'assets_other': 1,
          'loans_pending': 1,
          'loans_active': 2,
          'loans_period': 5,
          'active_loans': [],
          'facility_open': 4,
          'facility_new': 3,
        });
      case ('GET', 'metadata', 1):
        metadataRequests++;
        // Seperti server: akses Building & Facility ditentukan per user.
        return _json({
          ...metadata,
          'staff': _staff,
          'facility_access': role == 'super_admin' || departmentId == 8,
        });
      case ('GET', 'my-requests', 1):
        await listGate;
        return _json(
          _page(
            [
                for (final job in jobs.values)
                  if (job['requester']['id'] == 1)
                    {'type': 'facility', 'item': job},
                for (final ticket in tickets.values)
                  if (ticket['requester']['id'] == 1)
                    {'type': 'ticket', 'item': ticket},
              ].where((row) {
                // Seperti server: `done` work order dihitung `complete`.
                final status = (row['item'] as Map)['status'];
                final wanted = request.url.queryParameters['status'];
                return wanted == null ||
                    wanted == (status == 'done' ? 'complete' : status);
              }).toList()
              ..sort(
                (a, b) => (b['item'] as Map)['created_at'].compareTo(
                  (a['item'] as Map)['created_at'],
                ),
              ),
          ),
        );
      case ('GET', 'tickets', 1):
        return _json(
          _page(
            tickets.values
                .where(
                  request.url.queryParameters['mine'] == '1'
                      ? _isWorking
                      : _isVisible,
                )
                .where(
                  (ticket) => switch (request.url.queryParameters['status']) {
                    final status? => ticket['status'] == status,
                    null => true,
                  },
                )
                .toList()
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
        // Seperti server: 50 pesan terakhir sebelum `before`, terlama dulu.
        final before = int.tryParse(
          request.url.queryParameters['before'] ?? '',
        );
        final older = [
          for (final message in messages[id] ?? const <Map<String, dynamic>>[])
            if (before == null || (message['id'] as int) < before) message,
        ];
        messageRequests.add(before);
        return _json({
          'data': older
              .skip((older.length - 50).clamp(0, older.length))
              .toList(),
        });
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
      case ('POST', 'tickets', 3) when segments[2] == 'transfer':
        final ticket = tickets[id]!;
        final from = body['from_user_id'] ?? 1;
        if (from != 1 && role != 'super_admin') {
          return _json({'message': 'This action is unauthorized.'}, 403);
        }
        final assignees = ticket['assignees'] as List;
        if (assignees.any((a) => a['id'] == body['to_user_id'])) {
          return _json({
            'message': 'Already on this ticket.',
            'errors': {
              'to_user_id': ['Rekan ini sudah menangani tiket.'],
            },
          }, 422);
        }
        final to = _staff.firstWhere((s) => s['id'] == body['to_user_id']);
        ticket['assignees'] = [
          for (final a in assignees)
            if (a['id'] == from) {'id': to['id'], 'name': to['name']} else a,
        ];
        (activities[id] ??= []).insert(0, {
          'action': 'transferred',
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'note': body['note'],
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        return _json(ticket);
      case ('PATCH', 'tickets', 3) when segments[2] == 'priority':
        final ticket = tickets[id]!;
        final handles = (ticket['assignees'] as List).any((a) => a['id'] == 1);
        if (!handles && role != 'super_admin') {
          return _json({'message': 'This action is unauthorized.'}, 403);
        }
        if (!const [
          'low',
          'normal',
          'high',
          'urgent',
        ].contains(body['priority'])) {
          return _json({
            'message': 'The selected priority is invalid.',
            'errors': {
              'priority': ['Prioritas tidak valid.'],
            },
          }, 422);
        }
        ticket['priority'] = body['priority'];
        (activities[id] ??= []).insert(0, {
          'action': 'priority',
          'to': body['priority'],
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        return _json(ticket);
      case ('PATCH', 'tickets', 3) when segments[2] == 'assign':
        final ticket = tickets[id]!;
        ticket['assignees'] = [
          ...ticket['assignees'] as List,
          {
            'id': body['assignee_id'],
            'name': _staff.firstWhere(
              (s) => s['id'] == body['assignee_id'],
            )['name'],
          },
        ];
        ticket['status'] = 'in_progress';
        final self = body['assignee_id'] == 1;
        (activities[id] ??= []).insert(0, {
          'action': self ? 'taken' : 'assigned',
          if (!self)
            'detail':
                'Assigned to: ${_staff.firstWhere((s) => s['id'] == body['assignee_id'])['name']}',
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        return _json(ticket);
      case ('POST', 'tickets', 3) when segments[2] == 'release':
        final ticket = tickets[id]!;
        final leaving = body['user_id'] ?? 1;
        if (leaving != 1 && role != 'super_admin') {
          return _json({'message': 'This action is unauthorized.'}, 403);
        }
        ticket['assignees'] = [
          for (final a in ticket['assignees'] as List)
            if (a['id'] != leaving) a,
        ];
        final empty = (ticket['assignees'] as List).isEmpty;
        if (empty) ticket['status'] = 'open';
        (activities[id] ??= []).insert(0, {
          'action': 'released',
          'detail': [
            _staff.firstWhere((s) => s['id'] == leaving)['name'],
            if (empty) 'back to the open queue',
          ].join(' • '),
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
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
      case ('GET', 'facility-jobs', 1):
        final query = request.url.queryParameters;
        final q = (query['q'] ?? '').toLowerCase();
        final visible = [
          for (final job in jobs.values)
            if (_isFacility ||
                role == 'super_admin' ||
                (job['requester']?['id'] ?? job['requester_id']) == 1)
              job,
        ];
        final rows = [
          for (final job in visible)
            if ('${job['number']} ${job['description']}'.toLowerCase().contains(
                  q,
                ) &&
                [
                  'status',
                  'job_type',
                  'scope',
                  'scale',
                  'floor',
                ].every((key) => query[key] == null || job[key] == query[key]))
              job,
        ]..sort((a, b) => b['created_at'].compareTo(a['created_at']));
        return _json({
          ..._page(rows),
          'counts': {
            for (final status in ['open', 'in_progress', 'done'])
              status: visible.where((job) => job['status'] == status).length,
          },
          'options': {
            'locations': ['Koridor', 'Ruang tunggu'],
            'floors': ['1', '2'],
            if (_isFacility) ...{
              'job_types': ['Preventive', 'Corrective', 'Additional'],
              'scopes': ['Listrik', 'HVAC', 'Sipil'],
              'inventory': [
                for (final asset in facilityAssets.values)
                  {
                    'inventory_no': asset['inventory_no'],
                    'name': asset['name'],
                  },
              ],
            },
          },
        });
      case ('POST', 'facility-jobs', 1):
        lastFacilityReport = body;
        // Server asli (23-12-2026): staf B&F dan Super Admin wajib
        // mengirim status.
        if ((_isFacility || role == 'super_admin') && body['status'] == null) {
          return _json({
            'message': 'The status field is required.',
            'errors': {
              'status': ['The status field is required.'],
            },
          }, 422);
        }
        final jobId = _nextId++;
        jobs[jobId] = {
          ...jobs[5]!,
          ...body,
          'id': jobId,
          'number': 'BF-$jobId',
          'status': body['status'] ?? 'open',
          'requester': {'id': 1, 'name': 'Staf Helpdesk'},
          'photos': [
            for (final photoId in body['photo_ids'] as List)
              _photo(photoId as int, 'foto-$photoId.png'),
          ],
          'created_at': DateTime.now().toUtc().toIso8601String(),
        };
        return _json(jobs[jobId]!, 201);
      case (_, 'facility-jobs', _)
          when segments.length > 1 &&
              segments[1] != 'export' &&
              jobs[id] == null:
        return _json({'message': 'Not found.'}, 404);
      case ('GET', 'facility-jobs', 2) when segments[1] == 'export':
        if (!_isFacility) return _json({'message': 'Forbidden.'}, 403);
        return http.Response(
          'number,description\n${jobs.values.map((j) => '${j['number']},${j['description']}').join('\n')}',
          200,
          headers: {'content-type': 'text/csv'},
        );
      case ('GET', 'facility-jobs', 3) when segments[2] == 'forms':
        return _json({
          'data': [
            for (final form in facilityForms.values)
              if (form['job_id'] == id) form,
          ],
        });
      case ('GET', 'facility-jobs', 4) when segments[3] == 'defaults':
        final job = jobs[id]!;
        return _json({
          'data': {
            'date': '2026-12-12',
            'unit': null,
            'requester_name': job['requester']['name'],
            'technician_name': (job['assignee'] as Map?)?['name'] ?? '',
            'reporter_unit': job['requester']['department']['name'],
            'location': '${job['location']}, Lantai ${job['floor']}',
            'chronology': job['description'],
            'items': [],
            'attachments': [],
          },
        });
      case ('POST', 'facility-jobs', 3) when segments[2] == 'forms':
      case ('PATCH', 'facility-job-forms', 2):
        final data = body['data'] as Map<String, dynamic>;
        final errors = {
          if (data['unit'] == null) 'data.unit': ['Unit wajib dipilih.'],
          for (final (index, item) in (data['items'] as List).indexed)
            if ((item['name'] as String).isEmpty)
              'data.items.$index.name': ['Nama barang wajib diisi.'],
        };
        if (errors.isNotEmpty) {
          return _json({'message': 'Invalid.', 'errors': errors}, 422);
        }
        final formId = method == 'POST' ? _nextId++ : id;
        facilityForms[formId] = {
          ...?facilityForms[formId],
          'id': formId,
          if (method == 'POST') ...{'job_id': id, 'type': body['type']},
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'data': data,
        };
        return _json(facilityForms[formId]!, method == 'POST' ? 201 : 200);
      case ('DELETE', 'facility-job-forms', 2):
        facilityForms.remove(id);
        return http.Response('', 204);
      case ('GET', 'facility-job-forms', 3) when segments[2] == 'pdf':
        return http.Response.bytes(
          utf8.encode('%PDF-1.4'),
          200,
          headers: {'content-type': 'application/pdf'},
        );
      case ('GET', 'facility-jobs', 3) when segments[2] == 'pdf':
        return http.Response.bytes(
          utf8.encode('%PDF-1.4'),
          200,
          headers: {
            'content-type': 'application/pdf',
            'content-disposition':
                'attachment; filename="${jobs[id]!['number']}.pdf"',
          },
        );
      case ('POST', 'facility-jobs', 3) when segments[2] == 'take':
        final job = jobs[id]!;
        if (!_isFacility) return _json({'message': 'Forbidden.'}, 403);
        if (job['status'] != 'open') {
          return _json({'message': 'Someone already took it.'}, 409);
        }
        for (final key in [
          'job_type',
          'priority',
          'scope',
          'scope_engineering',
          'scale',
          'inventory_no',
        ]) {
          job[key] = body[key];
        }
        job['status'] = 'in_progress';
        job['assignee'] = {'id': 1, 'name': 'Staf Helpdesk'};
        (facilityActivities[id] ??= []).add({
          'action': 'taken',
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'note': body['note'],
          'photos': [],
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        return _json(job);
      case ('POST', 'facility-jobs', 3) when segments[2] == 'updates':
        final job = jobs[id]!;
        if ((job['assignee'] as Map?)?['id'] != 1) {
          return _json({'message': 'Only the handler can post.'}, 403);
        }
        final from = job['status'];
        final to = body['status'];
        if (to != null) job['status'] = to;
        (facilityActivities[id] ??= []).add({
          // Bentuk asli server (23-12-2026): status ada di dalam `detail`.
          'action': to == null ? 'note' : 'status',
          'detail': to == null ? body['note'] : '$from → $to • ${body['note']}',
          'user': {'id': 1, 'name': 'Staf Helpdesk'},
          'photos': [
            for (final photoId in body['photo_ids'] as List)
              _photo(photoId as int, 'foto-$photoId.png'),
          ],
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        return _json(job, 201);
      case ('PATCH', 'facility-jobs', 2):
        if ((body['description'] ?? '').toString().isEmpty) {
          return _json({
            'message': 'The description field is required.',
            'errors': {
              'description': ['Deskripsi wajib diisi.'],
            },
          }, 422);
        }
        jobs[id] = {...jobs[id]!, ...body};
        return _json(jobs[id]!);
      case ('DELETE', 'facility-jobs', 2):
        final job = jobs[id]!;
        if (!_isFacility &&
            (job['requester']['id'] != 1 || job['status'] != 'open')) {
          return _json({'message': 'Forbidden.'}, 403);
        }
        jobs.remove(id);
        return http.Response('', 204);
      case ('GET', 'facility-jobs', 2):
        return _json(jobs[id]!);
      case ('GET', 'facility-jobs', 3) when segments[2] == 'activities':
        return _json(_page(facilityActivities[id] ?? []));
      case ('POST', 'attachments', 1):
        if (uploads.length + 1 == failUploadAt) {
          failUploadAt = null;
          return _json({
            'message': 'The file failed to upload.',
            'errors': {
              'file': ['Berkas gagal diunggah.'],
            },
          }, 422);
        }
        final newId = _nextId++;
        uploads.add(newId);
        return _json({'id': newId, 'original_name': 'foto.jpg'}, 201);
      case ('DELETE', 'attachments', 2):
        if (!uploads.contains(id) || deletedUploads.contains(id)) {
          return _json({'message': 'Not found.'}, 404);
        }
        deletedUploads.add(id);
        return http.Response('', 204);
      case ('POST', 'assets', 1):
        if (assets.values.any((asset) => asset['code'] == body['code'])) {
          return _json({
            'message': 'The code has already been taken.',
            'errors': {
              'code': ['Kode sudah dipakai.'],
            },
          }, 422);
        }
        final newId = _nextId++;
        assets[newId] = {
          ...body,
          'id': newId,
          'status': 'available',
          'active_loan': null,
        };
        return _json(assets[newId]!, 201);
      case (_, 'facility-assets', _) when !_isFacility:
        return _json({'message': 'Forbidden.'}, 403);
      case ('GET', 'facility-assets', 2) when segments[1] == 'export':
        return http.Response(
          'inventory_no,name\n'
          '${facilityAssets.values.map((a) => '${a['inventory_no']},${a['name']}').join('\n')}',
          200,
          headers: {
            'content-type': 'text/csv',
            'content-disposition': 'attachment; filename="inventaris.csv"',
          },
        );
      case ('GET', 'facility-assets', 1):
        final query = request.url.queryParameters;
        final q = (query['q'] ?? '').toLowerCase();
        final page = int.parse(query['page'] ?? '1');
        final matches = [
          for (final asset in facilityAssets.values)
            if ('${asset['inventory_no']} ${asset['name']}'
                    .toLowerCase()
                    .contains(q) &&
                [
                  'condition',
                  'company',
                  'ownership',
                  'division',
                  'floor',
                ].every(
                  (key) => query[key] == null || asset[key] == query[key],
                ))
              asset,
        ];
        final last = (matches.length / facilityPageSize).ceil().clamp(1, 99);
        return _json({
          'data': matches
              .skip((page - 1) * facilityPageSize)
              .take(facilityPageSize)
              .toList(),
          'current_page': page,
          'last_page': last,
          'total': matches.length,
          'counts': {
            for (final condition in ['good', 'damaged', 'disposed'])
              condition: facilityAssets.values
                  .where((asset) => asset['condition'] == condition)
                  .length,
          },
          'options': {
            'divisions': ['Engineering', 'Housekeeping'],
            'floors': ['1', '2', '3'],
          },
        });
      case ('POST', 'facility-assets', 1) || ('PATCH', 'facility-assets', 2):
        final duplicate = facilityAssets.values.any(
          (asset) =>
              asset['inventory_no'] == body['inventory_no'] &&
              asset['id'] != id,
        );
        if (duplicate) {
          return _json({
            'message': 'The inventory no has already been taken.',
            'errors': {
              'inventory_no': ['Nomor inventaris sudah dipakai.'],
            },
          }, 422);
        }
        final assetId = method == 'POST' ? _nextId++ : id;
        facilityAssets[assetId] = {...body, 'id': assetId};
        return _json(facilityAssets[assetId]!, method == 'POST' ? 201 : 200);
      case ('DELETE', 'facility-assets', 2):
        facilityAssets.remove(id);
        return http.Response('', 204);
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
            loan['handover_photo_id'] = body['photo_id'];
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

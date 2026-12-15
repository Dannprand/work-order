import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/api/api_client.dart';
import 'package:helpdesk/shared/helpdesk_controller.dart';

import 'fake_backend.dart';

void main() {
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
  test('Refresh yang selesai setelah logout tidak membuat galat', () async {
    final backend = FakeBackend();
    final controller = HelpdeskController(
      api: backend.client(),
      user: backend.user,
    );

    final pending = controller.refresh();
    controller.dispose();

    expect(await pending, isNotNull);
  });
}

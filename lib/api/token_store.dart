import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Sesi login yang disimpan: token Bearer dan user terakhir dari server.
typedef StoredSession = ({String token, Map<String, dynamic>? user});

/// Tempat menyimpan sesi agar user tetap masuk setelah aplikasi ditutup.
abstract interface class TokenStore {
  Future<StoredSession?> read();
  Future<void> write(String token, Map<String, dynamic> user);
  Future<void> clear();
}

/// Disimpan terenkripsi: Keystore di Android, Keychain di iOS/macOS.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _tokenKey = 'helpdesk.token';
  static const _userKey = 'helpdesk.user';

  @override
  Future<StoredSession?> read() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null) return null;
    final user = await _storage.read(key: _userKey);
    return (
      token: token,
      user: user == null ? null : jsonDecode(user) as Map<String, dynamic>,
    );
  }

  @override
  Future<void> write(String token, Map<String, dynamic> user) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: jsonEncode(user));
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }
}

/// Untuk test: hilang saat proses berakhir.
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this._session]);

  StoredSession? _session;

  @override
  Future<StoredSession?> read() async => _session;

  @override
  Future<void> write(String token, Map<String, dynamic> user) async =>
      _session = (token: token, user: user);

  @override
  Future<void> clear() async => _session = null;
}

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Tempat menyimpan pilihan tema agar bertahan setelah aplikasi ditutup.
/// Terpisah dari sesi login, jadi keluar akun tidak mengubah tema.
abstract interface class ThemeStore {
  Future<ThemeMode> read();
  Future<void> write(ThemeMode mode);
}

/// Memakai penyimpanan yang sudah ada untuk token, tanpa paket tambahan.
class SecureThemeStore implements ThemeStore {
  SecureThemeStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _key = 'helpdesk.theme';

  @override
  Future<ThemeMode> read() async {
    try {
      final name = await _storage.read(key: _key);
      return ThemeMode.values.asNameMap()[name] ?? ThemeMode.system;
    } catch (_) {
      // Pilihan yang tidak terbaca tidak boleh menghalangi aplikasi dibuka.
      return ThemeMode.system;
    }
  }

  @override
  Future<void> write(ThemeMode mode) async {
    try {
      await _storage.write(key: _key, value: mode.name);
    } catch (_) {
      // Gagal menyimpan: pilihan tetap berlaku sampai aplikasi ditutup.
    }
  }
}

/// Untuk test: hilang saat proses berakhir.
class MemoryThemeStore implements ThemeStore {
  MemoryThemeStore([this.mode = ThemeMode.system]);

  ThemeMode mode;

  @override
  Future<ThemeMode> read() async => mode;

  @override
  Future<void> write(ThemeMode value) async => mode = value;
}

/// Pilihan tema aplikasi. [ThemeMode.system] mengikuti HP; bila tema HP tidak
/// terbaca, Flutter menganggapnya terang.
class ThemeSetting extends ValueNotifier<ThemeMode> {
  ThemeSetting(this._store) : super(ThemeMode.system);

  final ThemeStore _store;
  bool _chosen = false;

  Future<void> load() async {
    final saved = await _store.read();
    // Pilihan yang baru dibuat pengguna tidak ditimpa hasil baca.
    if (!_chosen) value = saved;
  }

  Future<void> choose(ThemeMode mode) {
    _chosen = true;
    value = mode;
    return _store.write(mode);
  }
}

/// Membagikan [ThemeSetting] ke halaman di bawahnya.
class ThemeScope extends InheritedNotifier<ThemeSetting> {
  const ThemeScope({
    super.key,
    required ThemeSetting setting,
    required super.child,
  }) : super(notifier: setting);

  static ThemeSetting of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeScope>()!.notifier!;
}

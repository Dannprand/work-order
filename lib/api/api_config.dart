/// Alamat server Helpdesk dan pengaturan real-time (Reverb).
///
/// Nilai default di bawah adalah server pengembangan, sehingga cukup
/// menjalankan `flutter run` untuk mencoba aplikasi. Untuk server lain,
/// timpa saat build, misalnya:
///
/// ```
/// flutter run --dart-define=API_BASE_URL=https://helpdesk.example.com/helpdesk
/// ```
///
/// Semua nilai di sini ikut masuk ke aplikasi dan bisa dibaca orang lain,
/// jadi jangan taruh rahasia. App key Reverb aman di sini karena memang
/// publik (setara app key Pusher); yang rahasia adalah app secret di server.
abstract final class ApiConfig {
  /// Tanpa garis miring di akhir dan tanpa `/api/v1`.
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://172.19.10.208/helpdesk',
  );

  /// `REVERB_APP_KEY` dari `.env` server. Selama kosong, real-time dimatikan
  /// dan aplikasi tetap jalan dengan memuat ulang data secara manual.
  static const reverbAppKey = String.fromEnvironment(
    'REVERB_APP_KEY',
    defaultValue: '',
  );

  static const reverbHost = String.fromEnvironment(
    'REVERB_HOST',
    defaultValue: '172.19.10.208',
  );

  static const reverbPort = int.fromEnvironment(
    'REVERB_PORT',
    defaultValue: 8080,
  );

  static const reverbUseTls = bool.fromEnvironment('REVERB_TLS');

  static const requestTimeout = Duration(seconds: 20);

  /// Tercatat di daftar token server, agar user bisa mengenali perangkatnya.
  static const deviceName = 'Helpdesk app';

  static bool get realtimeEnabled => reverbAppKey.isNotEmpty;

  /// Akar semua endpoint REST, dengan garis miring di akhir agar
  /// `Uri.resolve` menambahkan path di bawahnya.
  static Uri get apiRoot => Uri.parse('$baseUrl/api/v1/');

  /// Endpoint auth private channel; letaknya di luar `/api/v1`.
  static Uri get broadcastingAuthUrl =>
      Uri.parse('$baseUrl/api/broadcasting/auth');
}

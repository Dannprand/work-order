import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Satu event dari channel: nama event dan isi `data` yang sudah diurai.
typedef RealtimeMessage = ({
  String channel,
  String event,
  Map<String, dynamic> data,
});

/// Koneksi mentah, agar test bisa mengganti WebSocket sungguhan.
abstract interface class RealtimeSocket {
  Stream<String> get messages;
  void send(String message);
  Future<void> close();
}

typedef RealtimeConnector = Future<RealtimeSocket> Function(Uri uri);

/// Meminta tanda tangan private channel ke server (`/broadcasting/auth`).
/// Mengembalikan nilai `auth`.
typedef ChannelAuthorizer = Future<String> Function(
  String socketId,
  String channel,
);

class _WebSocket implements RealtimeSocket {
  _WebSocket(this._channel);

  final WebSocketChannel _channel;

  @override
  Stream<String> get messages => _channel.stream.map((message) => '$message');

  @override
  void send(String message) => _channel.sink.add(message);

  @override
  Future<void> close() => _channel.sink.close();
}

Future<RealtimeSocket> _connectWebSocket(Uri uri) async {
  final channel = WebSocketChannel.connect(uri);
  await channel.ready;
  return _WebSocket(channel);
}

/// Klien protokol Pusher yang cukup untuk Reverb: sambung, langganan
/// private channel, balas ping, dan sambung ulang otomatis.
///
/// Paket Pusher resmi untuk Flutter tidak bisa diarahkan ke host sendiri,
/// sedangkan protokolnya sederhana, jadi ditulis di sini.
class RealtimeClient {
  RealtimeClient({
    required this.uri,
    required this.authorize,
    RealtimeConnector? connect,
    this.onReconnected,
  }) : _connect = connect ?? _connectWebSocket;

  /// `ws://host:port/app/{key}?protocol=7&client=...`
  final Uri uri;
  final ChannelAuthorizer authorize;
  final RealtimeConnector _connect;

  /// Dipanggil setelah sambung ulang, agar perubahan selama terputus
  /// dimuat ulang.
  final void Function()? onReconnected;

  final _messages = StreamController<RealtimeMessage>.broadcast();
  Set<String> _channels = const {};
  final _subscribed = <String>{};
  RealtimeSocket? _socket;
  StreamSubscription<String>? _listener;
  String? _socketId;
  Timer? _idleTimer;
  Timer? _pongTimer;
  Timer? _retryTimer;
  Duration _activityTimeout = const Duration(seconds: 30);
  int _attempt = 0;
  bool _everConnected = false;
  bool _connecting = false;
  bool _closed = false;

  Stream<RealtimeMessage> get messages => _messages.stream;

  bool get isConnected => _socketId != null;

  static Uri buildUri({
    required String host,
    required int port,
    required String appKey,
    required bool tls,
  }) => Uri(
    scheme: tls ? 'wss' : 'ws',
    host: host,
    port: port,
    path: '/app/$appKey',
    queryParameters: {
      'protocol': '7',
      'client': 'helpdesk-flutter',
      'version': '1.0',
      'flash': 'false',
    },
  );

  /// Menetapkan channel yang diinginkan; yang baru dilanggan, yang hilang
  /// dilepas. Aman dipanggil sebelum tersambung.
  void setChannels(Set<String> channels) {
    _channels = {...channels};
    if (!isConnected) return;
    for (final channel in _subscribed.difference(_channels).toList()) {
      _subscribed.remove(channel);
      _sendEvent('pusher:unsubscribe', {'channel': channel});
    }
    for (final channel in _channels.difference(_subscribed)) {
      _subscribe(channel);
    }
  }

  Future<void> start() async {
    if (_closed || _socket != null || _connecting) return;
    _connecting = true;
    try {
      final socket = await _connect(uri);
      if (_closed) {
        await socket.close();
        return;
      }
      _socket = socket;
      _listener = socket.messages.listen(
        _onMessage,
        onDone: _onDisconnected,
        onError: (Object _) => _onDisconnected(),
        cancelOnError: true,
      );
    } catch (_) {
      _scheduleRetry();
    } finally {
      _connecting = false;
    }
  }

  void _onMessage(String raw) {
    _resetIdleTimer();
    final Map<String, dynamic> message;
    try {
      message = jsonDecode(raw) as Map<String, dynamic>;
    } on FormatException {
      return;
    }
    final event = message['event'] as String? ?? '';
    final data = switch (message['data']) {
      final String text when text.isNotEmpty => _decode(text),
      final Map<String, dynamic> map => map,
      _ => const <String, dynamic>{},
    };
    switch (event) {
      case 'pusher:connection_established':
        _socketId = data['socket_id'] as String?;
        final timeout = data['activity_timeout'];
        if (timeout is int && timeout > 0) {
          _activityTimeout = Duration(seconds: timeout);
        }
        _attempt = 0;
        _subscribed.clear();
        _channels.forEach(_subscribe);
        _resetIdleTimer();
        if (_everConnected) onReconnected?.call();
        _everConnected = true;
      case 'pusher:ping':
        _sendEvent('pusher:pong', const {});
      case 'pusher:pong':
        _pongTimer?.cancel();
      case 'pusher:error':
        // Kode 4000–4099: jangan sambung ulang (mis. app key salah).
        final code = data['code'];
        if (code is int && code >= 4000 && code < 4100) dispose();
      case final name when name.startsWith('pusher'):
        // Konfirmasi langganan dan event protokol lain tidak diteruskan.
        break;
      default:
        final channel = message['channel'] as String?;
        if (channel != null && !_messages.isClosed) {
          _messages.add((channel: channel, event: event, data: data));
        }
    }
  }

  static Map<String, dynamic> _decode(String text) {
    try {
      final value = jsonDecode(text);
      return value is Map<String, dynamic> ? value : const {};
    } on FormatException {
      return const {};
    }
  }

  Future<void> _subscribe(String channel) async {
    final socketId = _socketId;
    if (socketId == null) return;
    _subscribed.add(channel);
    try {
      final auth = await authorize(socketId, channel);
      // Koneksi bisa sudah berganti saat menunggu tanda tangan.
      if (_socketId != socketId || !_channels.contains(channel)) return;
      _sendEvent('pusher:subscribe', {'channel': channel, 'auth': auth});
    } catch (_) {
      // Ditolak server (mis. 403) atau gagal jaringan: channel ini dilewati
      // sampai sambungan berikutnya.
      _subscribed.remove(channel);
    }
  }

  void _sendEvent(String event, Map<String, dynamic> data) =>
      _socket?.send(jsonEncode({'event': event, 'data': data}));

  /// Tanpa pesan selama batas aktivitas: kirim ping, lalu tunggu pong.
  void _resetIdleTimer() {
    _idleTimer?.cancel();
    _pongTimer?.cancel();
    if (_closed) return;
    _idleTimer = Timer(_activityTimeout, () {
      _sendEvent('pusher:ping', const {});
      _pongTimer = Timer(const Duration(seconds: 30), _onDisconnected);
    });
  }

  void _onDisconnected() {
    _idleTimer?.cancel();
    _pongTimer?.cancel();
    _listener?.cancel();
    _listener = null;
    _socket?.close().ignore();
    _socket = null;
    _socketId = null;
    _subscribed.clear();
    _scheduleRetry();
  }

  /// Jeda bertambah 2, 4, 8 ... sampai 60 detik.
  void _scheduleRetry() {
    if (_closed) return;
    _retryTimer?.cancel();
    final seconds = (2 << _attempt.clamp(0, 5)).clamp(2, 60);
    _attempt++;
    _retryTimer = Timer(Duration(seconds: seconds), start);
  }

  void dispose() {
    _closed = true;
    _idleTimer?.cancel();
    _pongTimer?.cancel();
    _retryTimer?.cancel();
    _listener?.cancel();
    _socket?.close().ignore();
    _socket = null;
    _socketId = null;
    _messages.close();
  }
}

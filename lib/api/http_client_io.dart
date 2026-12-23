import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Server (Apache) menutup koneksi yang diam sekitar 5 detik, sedangkan bawaan
/// Dart memakainya ulang sampai 15 detik. Permintaan yang terkirim tepat saat
/// koneksi ditutup gagal dengan "Connection closed before full header was
/// received", jadi koneksi dilepas lebih dulu.
http.Client createHttpClient() =>
    IOClient(HttpClient()..idleTimeout = const Duration(seconds: 3));

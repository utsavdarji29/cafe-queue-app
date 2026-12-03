import 'package:flutter/foundation.dart';

class AppConfig {
  /// Live server, used by release builds.
  static const String liveHost = 'https://queueeasy.in';

  /// Local backend on the LAN, used by debug and profile builds.
  static const String devHost = 'http://192.168.1.27:8000';

  // Override any build with --dart-define=CAFE_QUEUE_HOST=<url> (e.g. an ngrok URL).
  static const String _host = String.fromEnvironment(
    'CAFE_QUEUE_HOST',
    defaultValue: kReleaseMode ? liveHost : devHost,
  );

  static const String baseUrl        = '$_host/api';
  static const String uploadsBaseUrl = _host;
}

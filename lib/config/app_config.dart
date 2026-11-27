class AppConfig {
  // ── Local LAN (use when phone and server are on same WiFi, mobile data OFF)
  // static const String _host = 'http://192.168.1.16:8000';

  // ── ngrok tunnel (use when Android keeps switching to mobile data)
  // Replace with your ngrok URL each time you restart ngrok
  static const String _host = String.fromEnvironment(
    'CAFE_QUEUE_HOST',
    defaultValue: 'http://192.168.1.27:8000',
  );

  static const String baseUrl        = '$_host/api';
  static const String uploadsBaseUrl = _host;
}

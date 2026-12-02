import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyToken    = 'jwt_token';
  static const _keyCafeId   = 'cafe_id';
  static const _keyCafeName = 'cafe_name';

  /// The token is attached to every API call (several a minute while a screen is live), so it is
  /// read from secure storage once and kept in memory; saving or clearing the login updates it.
  static String? _cachedToken;
  static bool _tokenLoaded = false;

  Future<void> saveAuth({
    required String token,
    required int cafeId,
    required String cafeName,
  }) async {
    _cachedToken = token;
    _tokenLoaded = true;
    await Future.wait([
      _storage.write(key: _keyToken,    value: token),
      _storage.write(key: _keyCafeId,   value: cafeId.toString()),
      _storage.write(key: _keyCafeName, value: cafeName),
    ]);
  }

  Future<String?> getToken() async {
    if (_tokenLoaded) return _cachedToken;
    final token = await _storage.read(key: _keyToken);
    _cachedToken = token;
    _tokenLoaded = true;
    return token;
  }

  Future<String?> getCafeName() => _storage.read(key: _keyCafeName);

  Future<int?> getCafeId() async {
    final val = await _storage.read(key: _keyCafeId);
    return val != null ? int.tryParse(val) : null;
  }

  Future<void> clearAuth() {
    _cachedToken = null;
    _tokenLoaded = true;
    return _storage.deleteAll();
  }
}

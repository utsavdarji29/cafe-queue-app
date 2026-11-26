import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class StorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyToken    = 'jwt_token';
  static const _keyCafeId   = 'cafe_id';
  static const _keyCafeName = 'cafe_name';

  Future<void> saveAuth({
    required String token,
    required int cafeId,
    required String cafeName,
  }) async {
    await Future.wait([
      _storage.write(key: _keyToken,    value: token),
      _storage.write(key: _keyCafeId,   value: cafeId.toString()),
      _storage.write(key: _keyCafeName, value: cafeName),
    ]);
  }

  Future<String?> getToken()    => _storage.read(key: _keyToken);
  Future<String?> getCafeName() => _storage.read(key: _keyCafeName);

  Future<int?> getCafeId() async {
    final val = await _storage.read(key: _keyCafeId);
    return val != null ? int.tryParse(val) : null;
  }

  Future<void> clearAuth() => _storage.deleteAll();
}

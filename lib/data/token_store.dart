import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 자동 로그인용 토큰 보관소
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// iOS 키체인, Android 키스토어에 보관한다.
class SecureTokenStore implements TokenStore {
  static const _key = 'hnh_token';
  static const _storage = FlutterSecureStorage();
  const SecureTokenStore();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

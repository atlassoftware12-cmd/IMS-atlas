import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted key-value storage wrapper for sensitive credentials and tokens.
class SecureStorageService {
  const SecureStorageService(this._storage);

  final FlutterSecureStorage _storage;

  static const String _authTokenKey = 'auth_token';
  static const String _adminPinKey = 'admin_pin';

  Future<void> saveAuthToken(String token) =>
      _storage.write(key: _authTokenKey, value: token);

  Future<String?> getAuthToken() => _storage.read(key: _authTokenKey);

  Future<void> clearAuthToken() => _storage.delete(key: _authTokenKey);

  Future<void> saveAdminPin(String pin) =>
      _storage.write(key: _adminPinKey, value: pin);

  Future<String?> getAdminPin() => _storage.read(key: _adminPinKey);

  Future<void> clearAll() => _storage.deleteAll();
}

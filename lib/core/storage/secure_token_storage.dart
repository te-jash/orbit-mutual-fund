import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';

/// Stores authentication tokens and session expiry exclusively in platform
/// secure storage (Keychain on iOS, `EncryptedSharedPreferences` on Android).
class SecureTokenStorage {
  /// Creates a [SecureTokenStorage] backed by [_secureStorage].
  SecureTokenStorage(this._secureStorage);

  final FlutterSecureStorage _secureStorage;

  /// Persists the active session [token], [username], and [expiresAt] timestamp.
  Future<void> saveSession({
    required String token,
    required String username,
    required DateTime expiresAt,
  }) async {
    await Future.wait<void>(<Future<void>>[
      _secureStorage.write(key: AppConstants.authTokenKey, value: token),
      _secureStorage.write(key: AppConstants.authUsernameKey, value: username),
      _secureStorage.write(
        key: AppConstants.authExpiryKey,
        value: expiresAt.toIso8601String(),
      ),
    ]);
  }

  /// Reads the persisted bearer token, or `null` when signed out.
  Future<String?> readToken() {
    return _secureStorage.read(key: AppConstants.authTokenKey);
  }

  /// Reads the signed-in username, or `null` when signed out.
  Future<String?> readUsername() {
    return _secureStorage.read(key: AppConstants.authUsernameKey);
  }

  /// Returns `true` only when a non-empty, non-expired token is present.
  Future<bool> hasValidSession() async {
    final token = await readToken();
    if (token == null || token.isEmpty) {
      return false;
    }
    return !(await isTokenExpired());
  }

  /// Returns `true` when the persisted session expiry is missing, unparseable,
  /// or earlier than the current device time.
  Future<bool> isTokenExpired() async {
    final rawExpiry = await _secureStorage.read(key: AppConstants.authExpiryKey);
    if (rawExpiry == null || rawExpiry.isEmpty) {
      return true;
    }
    final expiry = DateTime.tryParse(rawExpiry);
    if (expiry == null) {
      return true;
    }
    return DateTime.now().isAfter(expiry);
  }

  /// Removes all persisted authentication keys from secure storage.
  Future<void> clearSession() async {
    await Future.wait<void>(<Future<void>>[
      _secureStorage.delete(key: AppConstants.authTokenKey),
      _secureStorage.delete(key: AppConstants.authUsernameKey),
      _secureStorage.delete(key: AppConstants.authExpiryKey),
    ]);
  }

  /// Retrieves the persisted 256-bit AES key used to encrypt the Hive cache
  /// box, or returns an empty list if none has been generated yet.
  Future<List<int>> getOrCreateHiveEncryptionKey() async {
    final existing =
        await _secureStorage.read(key: AppConstants.secureKeyStorageName);
    if (existing != null && existing.isNotEmpty) {
      return base64Url.decode(existing);
    }
    return const <int>[];
  }

  /// Persists a newly generated 256-bit AES [key] encoded as URL-safe Base64.
  Future<void> saveHiveEncryptionKey(List<int> key) async {
    await _secureStorage.write(
      key: AppConstants.secureKeyStorageName,
      value: base64UrlEncode(key),
    );
  }
}

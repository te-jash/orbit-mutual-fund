import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/storage/secure_token_storage.dart';

/// Envelope stored inside the AES-256 encrypted Hive cache box.
class CacheEntry {
  /// Creates a [CacheEntry] pairing decoded JSON [payload] with [savedAt].
  const CacheEntry({
    required this.payload,
    required this.savedAt,
  });

  /// Decoded JSON object or array stored for offline restoration.
  final dynamic payload;

  /// Local timestamp recorded when the entry was persisted.
  final DateTime savedAt;
}

/// Manages encrypted offline persistence using Hive with [HiveAesCipher].
/// The encryption key is generated once and persisted inside
/// [FlutterSecureStorage] so financial values are never stored in plaintext.
class EncryptedCacheManager {
  /// Creates an [EncryptedCacheManager] using [_tokenStorage] for key custody.
  EncryptedCacheManager(this._tokenStorage);

  final SecureTokenStorage _tokenStorage;
  Box<String>? _box;

  /// Whether the encrypted Hive cache box is currently open and usable.
  bool get isInitialized => _box != null && _box!.isOpen;

  /// Initializes Hive, loads or creates the 256-bit AES key in secure storage,
  /// and opens the encrypted cache box. Safe to call multiple times.
  Future<void> initialize() async {
    if (isInitialized) {
      return;
    }

    await Hive.initFlutter();

    var key = await _tokenStorage.getOrCreateHiveEncryptionKey();
    if (key.length != 32) {
      key = Hive.generateSecureKey();
      await _tokenStorage.saveHiveEncryptionKey(key);
    }

    _box = await Hive.openBox<String>(
      AppConstants.encryptedCacheBox,
      encryptionCipher: HiveAesCipher(key),
    );
  }

  /// Encrypts and writes [jsonValue] under a sanitized [key] with a timestamp.
  Future<void> writeJson(String key, dynamic jsonValue) async {
    final box = _box;
    if (box == null || !box.isOpen) {
      return;
    }
    final sanitizedKey = _sanitizeKey(key);
    final envelope = <String, dynamic>{
      'savedAt': DateTime.now().toIso8601String(),
      'data': jsonValue,
    };
    await box.put(sanitizedKey, jsonEncode(envelope));
  }

  /// Reads and decodes a cached [CacheEntry], returning `null` if absent or corrupt.
  CacheEntry? readJson(String key) {
    final box = _box;
    if (box == null || !box.isOpen) {
      return null;
    }
    final raw = box.get(_sanitizeKey(key));
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final savedAt = DateTime.tryParse(decoded['savedAt']?.toString() ?? '') ??
          DateTime.now();
      return CacheEntry(payload: decoded['data'], savedAt: savedAt);
    } on FormatException {
      return null;
    }
  }

  /// Deletes all entries from the encrypted cache box (for example on logout).
  Future<void> clearAll() async {
    final box = _box;
    if (box != null && box.isOpen) {
      await box.clear();
    }
  }

  String _sanitizeKey(String key) {
    return key.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  }
}

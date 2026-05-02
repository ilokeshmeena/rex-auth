import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'security_service.dart';

class StorageFailure implements Exception {
  const StorageFailure(this.message);

  final String message;

  @override
  String toString() => 'StorageFailure: $message';
}

class StorageService {
  const StorageService(this._preferences, this._securityService);

  final SharedPreferences _preferences;
  final SecurityService _securityService;

  Future<void> saveEncrypted({
    required String key,
    required String value,
  }) async {
    try {
      final payload = await _securityService.encrypt(value);
      final encoded = jsonEncode(payload.toJson());
      await _preferences.setString(key, encoded);
    } on SecurityFailure catch (error) {
      throw StorageFailure(error.message);
    } on Exception {
      throw const StorageFailure('Unable to save encrypted data.');
    }
  }

  Future<String?> readEncrypted(String key) async {
    final encoded = _preferences.getString(key);
    if (encoded == null || encoded.isEmpty) {
      return null;
    }

    try {
      final json = jsonDecode(encoded);
      if (json is! Map<String, dynamic>) {
        throw const StorageFailure('Stored encrypted data is malformed.');
      }

      final payload = EncryptedPayload.fromJson(json);
      return _securityService.decrypt(payload);
    } on StorageFailure {
      rethrow;
    } on SecurityFailure catch (error) {
      throw StorageFailure(error.message);
    } on Exception {
      throw const StorageFailure('Unable to read encrypted data.');
    }
  }

  Future<void> remove(String key) => _preferences.remove(key);

  String? readRaw(String key) => _preferences.getString(key);

  Future<void> writeRaw(String key, String value) =>
      _preferences.setString(key, value);
}

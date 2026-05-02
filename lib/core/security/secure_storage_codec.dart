import 'dart:convert';

import '../../features/otp/domain/entities/otp_entry.dart';
import 'security_service.dart';
import 'storage_service.dart';

class SecureStorageCodec {
  const SecureStorageCodec(this._securityService);

  final SecurityService _securityService;

  Future<String> encodeEntries({
    required List<OtpEntry> entries,
    required String keyMaterial,
  }) async {
    final payload = jsonEncode(
      entries
          .map(_OtpEntryRecord.fromEntity)
          .map((record) => record.toJson())
          .toList(growable: false),
    );

    final encrypted = await _securityService.encryptWithKeyMaterial(
      secret: payload,
      keyMaterial: keyMaterial,
    );
    return jsonEncode(encrypted.toJson());
  }

  Future<List<OtpEntry>> decodeEntries({
    required String encoded,
    required String keyMaterial,
  }) async {
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map<String, dynamic>) {
        throw const StorageFailure('Stored encrypted data is malformed.');
      }

      final decrypted = await _securityService.decryptWithKeyMaterial(
        cipher: EncryptedPayload.fromJson(decoded),
        keyMaterial: keyMaterial,
      );
      final list = jsonDecode(decrypted);
      if (list is! List<dynamic>) {
        throw const StorageFailure('Stored OTP entries are malformed.');
      }

      return list
          .whereType<Map<String, dynamic>>()
          .map(_OtpEntryRecord.fromJson)
          .map((record) => record.toEntity())
          .toList(growable: false);
    } on StorageFailure {
      rethrow;
    } on SecurityFailure catch (error) {
      throw StorageFailure(error.message);
    } on Exception {
      throw const StorageFailure('Unable to read OTP entries.');
    }
  }
}

class _OtpEntryRecord {
  const _OtpEntryRecord({
    required this.secret,
    required this.issuer,
    required this.accountName,
    required this.createdAt,
    required this.updatedAt,
  });

  final String secret;
  final String issuer;
  final String accountName;
  final String createdAt;
  final String updatedAt;

  factory _OtpEntryRecord.fromEntity(OtpEntry entry) {
    return _OtpEntryRecord(
      secret: entry.secret,
      issuer: entry.issuer,
      accountName: entry.accountName,
      createdAt: entry.createdAt.toUtc().toIso8601String(),
      updatedAt: entry.updatedAt.toUtc().toIso8601String(),
    );
  }

  factory _OtpEntryRecord.fromJson(Map<String, dynamic> json) {
    return _OtpEntryRecord(
      secret: json['secret'] as String? ?? '',
      issuer: json['issuer'] as String? ?? '',
      accountName: json['accountName'] as String? ?? '',
      createdAt: json['createdAt'] as String? ?? '',
      updatedAt: json['updatedAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'secret': secret,
    'issuer': issuer,
    'accountName': accountName,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  OtpEntry toEntity() => OtpEntry(
    secret: secret,
    issuer: issuer,
    accountName: accountName,
    createdAt: DateTime.tryParse(createdAt)?.toUtc(),
    updatedAt: DateTime.tryParse(updatedAt)?.toUtc(),
  );
}

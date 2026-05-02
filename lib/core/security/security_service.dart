import 'dart:convert';
import 'dart:math' as math;

import 'package:cryptography/cryptography.dart';

import '../../domain/repositories/auth_repository.dart';
import 'key_derivation_service.dart';

class SecurityFailure implements Exception {
  const SecurityFailure(this.message);

  final String message;

  @override
  String toString() => 'SecurityFailure: $message';
}

class EncryptedPayload {
  const EncryptedPayload({
    required this.ciphertext,
    required this.iv,
    required this.salt,
  });

  final String ciphertext;
  final String iv;
  final String salt;

  Map<String, dynamic> toJson() => {
    'ciphertext': ciphertext,
    'iv': iv,
    'salt': salt,
  };

  factory EncryptedPayload.fromJson(Map<String, dynamic> json) {
    return EncryptedPayload(
      ciphertext: json['ciphertext'] as String? ?? '',
      iv: json['iv'] as String? ?? '',
      salt: json['salt'] as String? ?? '',
    );
  }
}

class SecurityService {
  SecurityService({
    required AuthRepository authRepository,
    required KeyDerivationService keyDerivationService,
    required String environmentKey,
    math.Random? random,
  }) : _authRepository = authRepository,
       _keyDerivationService = keyDerivationService,
       _environmentKey = environmentKey,
       _random = random ?? math.Random.secure();

  static const _saltLength = 16;
  static const _ivLength = 12;
  static const _macLength = 16;

  final AuthRepository _authRepository;
  final KeyDerivationService _keyDerivationService;
  final String _environmentKey;
  final math.Random _random;

  Future<EncryptedPayload> encrypt(String secret) async {
    return encryptWithKeyMaterial(
      secret: secret,
      keyMaterial: _buildKeyMaterial(),
    );
  }

  Future<EncryptedPayload> encryptWithKeyMaterial({
    required String secret,
    required String keyMaterial,
  }) async {
    if (secret.isEmpty) {
      throw const SecurityFailure('Cannot encrypt an empty secret.');
    }

    final salt = _randomBytes(_saltLength);
    final iv = _randomBytes(_ivLength);
    final key = await _keyDerivationService.deriveKey(
      input: keyMaterial,
      salt: salt,
    );

    final algorithm = AesGcm.with256bits();
    final secretBox = await algorithm.encrypt(
      utf8.encode(secret),
      secretKey: key,
      nonce: iv,
    );

    final ciphertextWithMac = <int>[
      ...secretBox.cipherText,
      ...secretBox.mac.bytes,
    ];

    return EncryptedPayload(
      ciphertext: base64Encode(ciphertextWithMac),
      iv: base64Encode(iv),
      salt: base64Encode(salt),
    );
  }

  Future<String> decrypt(EncryptedPayload cipher) async {
    return decryptWithKeyMaterial(
      cipher: cipher,
      keyMaterial: _buildKeyMaterial(),
    );
  }

  Future<String> decryptWithKeyMaterial({
    required EncryptedPayload cipher,
    required String keyMaterial,
  }) async {
    try {
      final salt = base64Decode(cipher.salt);
      final iv = base64Decode(cipher.iv);
      final ciphertextWithMac = base64Decode(cipher.ciphertext);

      if (iv.length != _ivLength || ciphertextWithMac.length <= _macLength) {
        throw const SecurityFailure('Encrypted payload is invalid.');
      }

      final macStartIndex = ciphertextWithMac.length - _macLength;
      final key = await _keyDerivationService.deriveKey(
        input: keyMaterial,
        salt: salt,
      );

      final secretBox = SecretBox(
        ciphertextWithMac.sublist(0, macStartIndex),
        nonce: iv,
        mac: Mac(ciphertextWithMac.sublist(macStartIndex)),
      );

      final algorithm = AesGcm.with256bits();
      final clearBytes = await algorithm.decrypt(secretBox, secretKey: key);
      return utf8.decode(clearBytes);
    } on SecurityFailure {
      rethrow;
    } on Exception {
      throw const SecurityFailure('Unable to decrypt the stored value.');
    }
  }

  String _buildKeyMaterial() {
    final envKey = _environmentKey.trim();
    if (envKey.isEmpty) {
      throw const SecurityFailure(
        'ENV_KEY is missing. Pass it with --dart-define=ENV_KEY=...',
      );
    }

    final user = _authRepository.currentUser;
    if (user == null || user.isLocal) {
      return envKey;
    }

    return '${user.id}rex${envKey}garvit';
  }

  String localKeyMaterial() {
    final envKey = _environmentKey.trim();
    if (envKey.isEmpty) {
      throw const SecurityFailure(
        'ENV_KEY is missing. Pass it with --dart-define=ENV_KEY=...',
      );
    }

    return envKey;
  }

  String keyMaterialForUserId(String uid) {
    final envKey = localKeyMaterial();
    return '${uid}rex${envKey}garvit';
  }

  List<int> _randomBytes(int length) =>
      List<int>.generate(length, (_) => _random.nextInt(256), growable: false);
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rexauth/core/security/key_derivation_service.dart';
import 'package:rexauth/core/security/security_service.dart';
import 'package:rexauth/core/security/storage_service.dart';
import 'package:rexauth/domain/entities/auth_user.dart';
import 'package:rexauth/domain/repositories/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SecurityService', () {
    test('encrypts and decrypts with AES-GCM', () async {
      final authRepository = _FakeAuthRepository(
        const AuthUser(id: 'user-123', email: 'user@example.com'),
      );
      final service = SecurityService(
        authRepository: authRepository,
        keyDerivationService: const KeyDerivationService(),
        environmentKey: 'env-key',
      );

      final payload = await service.encrypt('TOPSECRET123');
      final decrypted = await service.decrypt(payload);

      expect(decrypted, 'TOPSECRET123');
      expect(payload.ciphertext, isNot(contains('TOPSECRET123')));
      expect(base64Decode(payload.iv), hasLength(12));
      expect(base64Decode(payload.salt), hasLength(16));
    });

    test('uses a different key context for authenticated users', () async {
      final loggedOutService = SecurityService(
        authRepository: _FakeAuthRepository(null),
        keyDerivationService: const KeyDerivationService(),
        environmentKey: 'env-key',
      );
      final loggedInService = SecurityService(
        authRepository: _FakeAuthRepository(
          const AuthUser(id: 'user-123', email: 'user@example.com'),
        ),
        keyDerivationService: const KeyDerivationService(),
        environmentKey: 'env-key',
      );

      final payload = await loggedInService.encrypt('TOPSECRET123');

      expect(
        () => loggedOutService.decrypt(payload),
        throwsA(isA<SecurityFailure>()),
      );
    });
  });

  group('StorageService', () {
    test('never stores plaintext in shared preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final service = StorageService(
        preferences,
        SecurityService(
          authRepository: _FakeAuthRepository(null),
          keyDerivationService: const KeyDerivationService(),
          environmentKey: 'env-key',
        ),
      );

      await service.saveEncrypted(key: 'otp_entries.local', value: 'SECRET123');
      final raw = preferences.getString('otp_entries.local');

      expect(raw, isNotNull);
      expect(raw, isNot(contains('SECRET123')));
      expect(await service.readEncrypted('otp_entries.local'), 'SECRET123');
    });
  });
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._currentUser);

  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AuthUser> continueLocally() async {
    const user = AuthUser(id: 'local-user', email: 'Local Mode', isLocal: true);
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthUser> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(id: 'user-123', email: email);
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<AuthUser> signUpWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(id: 'user-123', email: email);
    _currentUser = user;
    _controller.add(user);
    return user;
  }
}

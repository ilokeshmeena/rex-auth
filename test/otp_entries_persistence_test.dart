import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rexauth/core/security/security_providers.dart';
import 'package:rexauth/domain/entities/auth_user.dart';
import 'package:rexauth/domain/repositories/auth_repository.dart';
import 'package:rexauth/features/auth/presentation/providers/auth_providers.dart';
import 'package:rexauth/features/otp/presentation/providers/otp_entries_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'persists encrypted otp entries and reloads them from storage',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      final firstContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          environmentKeyProvider.overrideWithValue('test-env-key'),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        ],
      );
      addTearDown(firstContainer.dispose);

      expect(firstContainer.read(otpEntriesProvider), isEmpty);
      await firstContainer
          .read(otpAccountsControllerProvider.notifier)
          .addManual(
            issuer: 'GitHub',
            accountName: 'lokesh@example.com',
            secret: 'JBSWY3DPEHPK3PXP',
          );

      final storedValue = preferences.getString('otp_entries.local');
      expect(storedValue, isNotNull);
      expect(storedValue, isNot(contains('JBSWY3DPEHPK3PXP')));

      final secondContainer = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          environmentKeyProvider.overrideWithValue('test-env-key'),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        ],
      );
      addTearDown(secondContainer.dispose);

      await secondContainer
          .read(otpAccountsControllerProvider.notifier)
          .hydrate(null);
      final entries = secondContainer.read(otpEntriesProvider);

      expect(entries, hasLength(1));
      expect(entries.single.issuer, 'GitHub');
      expect(entries.single.accountName, 'lokesh@example.com');
      expect(entries.single.secret, 'JBSWY3DPEHPK3PXP');
    },
  );
}

class _FakeAuthRepository implements AuthRepository {
  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> authStateChanges() => Stream.value(null);

  @override
  Future<AuthUser> continueLocally() => throw UnimplementedError();

  @override
  Future<AuthUser> signInWithEmailPassword({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<void> signOut() => throw UnimplementedError();

  @override
  Future<AuthUser> signUpWithEmailPassword({
    required String email,
    required String password,
  }) => throw UnimplementedError();
}

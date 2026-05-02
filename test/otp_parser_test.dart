import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rexauth/core/security/security_providers.dart';
import 'package:rexauth/domain/entities/auth_user.dart';
import 'package:rexauth/domain/repositories/auth_repository.dart';
import 'package:rexauth/features/auth/presentation/providers/auth_providers.dart';
import 'package:rexauth/features/otp/domain/exceptions/otp_scan_failure.dart';
import 'package:rexauth/features/otp/domain/services/otpauth_parser.dart';
import 'package:rexauth/features/otp/presentation/providers/otp_entries_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('parses otpauth TOTP QR data into issuer, account, and secret', () {
    const parser = OtpauthParser();

    final entry = parser.parse(
      'otpauth://totp/GitHub:lokesh@example.com?secret=JBSWY3DPEHPK3PXP&issuer=GitHub',
    );

    expect(entry.issuer, 'GitHub');
    expect(entry.accountName, 'lokesh@example.com');
    expect(entry.secret, 'JBSWY3DPEHPK3PXP');
  });

  test('normalizes scanned secrets before storing them', () {
    const parser = OtpauthParser();

    final entry = parser.parse(
      'otpauth://totp/GitHub:lokesh@example.com?secret=jbsw%20y3dp%20ehpk%203pxp&issuer=GitHub',
    );

    expect(entry.secret, 'JBSWY3DPEHPK3PXP');
  });

  test('rejects invalid QR content', () {
    const parser = OtpauthParser();

    expect(
      () => parser.parse('https://example.com/not-an-otp-qr'),
      throwsA(isA<OtpScanFailure>()),
    );
  });

  test('rejects duplicate otp entries', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        environmentKeyProvider.overrideWithValue('test-env-key'),
        authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(otpEntriesProvider), isEmpty);

    await container
        .read(otpAccountsControllerProvider.notifier)
        .addFromRawValue(
          'otpauth://totp/GitHub:lokesh@example.com?secret=JBSWY3DPEHPK3PXP&issuer=GitHub',
        );

    await expectLater(
      container
          .read(otpAccountsControllerProvider.notifier)
          .addFromRawValue(
            'otpauth://totp/GitHub:lokesh@example.com?secret=JBSWY3DPEHPK3PXP&issuer=GitHub',
          ),
      throwsA(isA<OtpScanFailure>()),
    );
  });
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

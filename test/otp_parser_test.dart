import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rexauth/features/otp/domain/exceptions/otp_scan_failure.dart';
import 'package:rexauth/features/otp/domain/services/otpauth_parser.dart';
import 'package:rexauth/features/otp/presentation/providers/otp_entries_provider.dart';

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

  test('rejects duplicate otp entries', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container
        .read(otpEntriesProvider.notifier)
        .addFromRawValue(
          'otpauth://totp/GitHub:lokesh@example.com?secret=JBSWY3DPEHPK3PXP&issuer=GitHub',
        );

    expect(
      () => container
          .read(otpEntriesProvider.notifier)
          .addFromRawValue(
            'otpauth://totp/GitHub:lokesh@example.com?secret=JBSWY3DPEHPK3PXP&issuer=GitHub',
          ),
      throwsA(isA<OtpScanFailure>()),
    );
  });
}

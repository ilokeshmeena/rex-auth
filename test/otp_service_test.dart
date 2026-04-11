import 'package:flutter_test/flutter_test.dart';
import 'package:otp/otp.dart';
import 'package:rexauth/features/otp/domain/services/otp_service.dart';

void main() {
  group('OtpService.generateTotp', () {
    test('matches the otp package with Google-compatible TOTP settings', () {
      const service = OtpService();
      const secret = 'jbsw y3dp ehpk 3pxp';
      final timestamp = DateTime.fromMillisecondsSinceEpoch(
        1712925034123,
        isUtc: true,
      );

      final otp = service.generateTotp(secret: secret, timestamp: timestamp);
      final expected = OTP.generateTOTPCodeString(
        'JBSWY3DPEHPK3PXP',
        (timestamp.millisecondsSinceEpoch ~/ 1000) * 1000,
        length: 6,
        interval: 30,
        algorithm: Algorithm.SHA1,
        isGoogle: true,
      );

      expect(otp.value, expected);
      expect(otp.intervalSeconds, 30);
      expect(otp.timeDrift, Duration.zero);
    });

    test('aligns countdown and validity windows to the 30-second boundary', () {
      const service = OtpService();
      final timestamp = DateTime.fromMillisecondsSinceEpoch(
        1712925034123,
        isUtc: true,
      );

      final otp = service.generateTotp(
        secret: 'JBSWY3DPEHPK3PXP',
        timestamp: timestamp,
      );

      expect(otp.generatedAt.millisecondsSinceEpoch, 1712925030000);
      expect(otp.expiresAt.millisecondsSinceEpoch, 1712925060000);
      expect(otp.remainingSeconds, 26);
      expect(otp.remainingMilliseconds, 26000);
      expect(otp.progress, closeTo(26 / 30, 0.000001));
    });
  });
}

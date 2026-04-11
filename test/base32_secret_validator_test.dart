import 'package:flutter_test/flutter_test.dart';
import 'package:rexauth/features/otp/domain/services/base32_secret_validator.dart';

void main() {
  test('accepts valid base32 secrets', () {
    const validator = Base32SecretValidator();

    expect(validator.isValid('JBSWY3DPEHPK3PXP'), isTrue);
    expect(validator.isValid('jbsw y3dp ehpk 3pxp'), isTrue);
  });

  test('rejects invalid base32 secrets', () {
    const validator = Base32SecretValidator();

    expect(validator.isValid(''), isFalse);
    expect(validator.isValid('1234'), isFalse);
    expect(validator.isValid('INVALID-SECRET'), isFalse);
  });
}

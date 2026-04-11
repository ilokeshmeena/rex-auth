import '../entities/otp_entry.dart';
import '../exceptions/otp_scan_failure.dart';
import 'base32_secret_validator.dart';

class OtpauthParser {
  const OtpauthParser();

  static const _validator = Base32SecretValidator();

  OtpEntry parse(String rawValue) {
    final uri = Uri.tryParse(rawValue);

    if (uri == null || uri.scheme != 'otpauth' || uri.host != 'totp') {
      throw const OtpScanFailure('Invalid QR code. Scan a valid TOTP QR code.');
    }

    final label = uri.pathSegments.isEmpty
        ? ''
        : Uri.decodeComponent(uri.pathSegments.join('/'));
    final trimmedLabel = label.trim();
    final secret = _validator.normalize(uri.queryParameters['secret'] ?? '');
    final queryIssuer = (uri.queryParameters['issuer'] ?? '').trim();

    if (secret.isEmpty || trimmedLabel.isEmpty) {
      throw const OtpScanFailure(
        'Missing account details. The QR code must contain a secret and account label.',
      );
    }

    String issuer = queryIssuer;
    String accountName = trimmedLabel;

    final separatorIndex = trimmedLabel.indexOf(':');
    if (separatorIndex != -1) {
      issuer = issuer.isEmpty
          ? trimmedLabel.substring(0, separatorIndex).trim()
          : issuer;
      accountName = trimmedLabel.substring(separatorIndex + 1).trim();
    }

    if (issuer.isEmpty || accountName.isEmpty) {
      throw const OtpScanFailure(
        'Could not parse issuer or account name from this QR code.',
      );
    }

    return OtpEntry(secret: secret, issuer: issuer, accountName: accountName);
  }
}

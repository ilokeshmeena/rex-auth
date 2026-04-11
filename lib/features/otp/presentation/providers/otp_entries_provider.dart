import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/otp_entry.dart';
import '../../domain/exceptions/otp_scan_failure.dart';
import '../../domain/services/base32_secret_validator.dart';
import '../../domain/services/otpauth_parser.dart';

final otpauthParserProvider = Provider((ref) => const OtpauthParser());
final base32SecretValidatorProvider = Provider(
  (ref) => const Base32SecretValidator(),
);

final otpEntriesProvider = NotifierProvider<OtpEntriesNotifier, List<OtpEntry>>(
  OtpEntriesNotifier.new,
);

class OtpEntriesNotifier extends Notifier<List<OtpEntry>> {
  @override
  List<OtpEntry> build() => const [];

  OtpEntry addFromRawValue(String rawValue) {
    final entry = ref.read(otpauthParserProvider).parse(rawValue);

    final duplicate = state.any((existing) => existing.id == entry.id);
    if (duplicate) {
      throw const OtpScanFailure('This OTP entry already exists.');
    }

    state = [...state, entry];
    return entry;
  }

  OtpEntry addManual({
    required String issuer,
    required String accountName,
    required String secret,
  }) {
    final validator = ref.read(base32SecretValidatorProvider);
    final normalizedSecret = validator.normalize(secret);

    final entry = OtpEntry(
      secret: normalizedSecret,
      issuer: issuer.trim(),
      accountName: accountName.trim(),
    );

    final duplicate = state.any((existing) => existing.id == entry.id);
    if (duplicate) {
      throw const OtpScanFailure('This OTP entry already exists.');
    }

    state = [...state, entry];
    return entry;
  }
}

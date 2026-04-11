import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:otp/otp.dart';

import '../entities/otp_code.dart';
import 'base32_secret_validator.dart';

class OtpService {
  const OtpService();

  static const _validator = Base32SecretValidator();
  static const _digits = 6;
  static const _intervalSeconds = 30;

  OtpCode generateTotp({required String secret, required DateTime timestamp}) {
    final normalizedSecret = _validator.normalize(secret);
    final unixTimeSeconds = timestamp.millisecondsSinceEpoch ~/ 1000;
    final effectiveMs = unixTimeSeconds * 1000;
    // Google Authenticator-compatible time step: floor(currentUnixTime / 30).
    final timeSlice = unixTimeSeconds ~/ _intervalSeconds;
    final elapsedSeconds = unixTimeSeconds % _intervalSeconds;
    final remainingSeconds = _intervalSeconds - elapsedSeconds;
    final remainingMs = remainingSeconds * 1000;
    final generatedAtMs = timeSlice * _intervalSeconds * 1000;
    final expiresAtMs = generatedAtMs + (_intervalSeconds * 1000);
    final progress = remainingSeconds / _intervalSeconds;

    final value = OTP.generateTOTPCodeString(
      normalizedSecret,
      effectiveMs,
      length: _digits,
      interval: _intervalSeconds,
      algorithm: Algorithm.SHA1,
      isGoogle: true,
    );

    if (kDebugMode) {
      developer.log(
        'Generated OTP: $value | Time slice: $timeSlice | Secret used: $normalizedSecret',
        name: 'OtpService',
      );
    }

    return OtpCode(
      value: value,
      generatedAt: DateTime.fromMillisecondsSinceEpoch(
        generatedAtMs,
        isUtc: true,
      ),
      expiresAt: DateTime.fromMillisecondsSinceEpoch(expiresAtMs, isUtc: true),
      remainingSeconds: remainingSeconds,
      remainingMilliseconds: remainingMs,
      progress: progress.clamp(0, 1),
      intervalSeconds: _intervalSeconds,
      timeDrift: Duration.zero,
    );
  }
}

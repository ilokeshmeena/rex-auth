class OtpCode {
  const OtpCode({
    required this.value,
    required this.generatedAt,
    required this.expiresAt,
    required this.remainingSeconds,
    required this.remainingMilliseconds,
    required this.progress,
    required this.intervalSeconds,
    required this.timeDrift,
  });

  final String value;
  final DateTime generatedAt;
  final DateTime expiresAt;
  final int remainingSeconds;
  final int remainingMilliseconds;
  final double progress;
  final int intervalSeconds;
  final Duration timeDrift;
}

class OtpScanFailure implements Exception {
  const OtpScanFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

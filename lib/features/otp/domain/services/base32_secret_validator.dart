class Base32SecretValidator {
  const Base32SecretValidator();

  static final _base32Pattern = RegExp(r'^[A-Z2-7]+=*$');

  bool isValid(String secret) {
    final normalized = normalize(secret);
    if (normalized.isEmpty || normalized.length < 16) {
      return false;
    }

    return _base32Pattern.hasMatch(normalized);
  }

  String normalize(String secret) {
    return secret.toUpperCase().replaceAll(RegExp(r'\s+'), '');
  }
}

class OtpEntry {
  const OtpEntry({
    required this.secret,
    required this.issuer,
    required this.accountName,
  });

  final String secret;
  final String issuer;
  final String accountName;

  String get id =>
      '${issuer.toLowerCase()}|${accountName.toLowerCase()}|$secret';

  String get domain {
    final trimmedAccount = accountName.trim();

    if (trimmedAccount.contains('@')) {
      final parts = trimmedAccount.split('@');
      if (parts.length == 2 && parts[1].trim().isNotEmpty) {
        return parts[1].trim().toLowerCase();
      }
    }

    final normalizedIssuer = issuer.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9.\-]'),
      '',
    );

    return normalizedIssuer.isEmpty ? 'local-entry' : normalizedIssuer;
  }
}

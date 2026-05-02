class OtpEntry {
  OtpEntry({
    required this.secret,
    required this.issuer,
    required this.accountName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now().toUtc(),
       updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String secret;
  final String issuer;
  final String accountName;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get id =>
      '${issuer.toLowerCase()}|${accountName.toLowerCase()}|$secret';

  OtpEntry copyWith({
    String? secret,
    String? issuer,
    String? accountName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return OtpEntry(
      secret: secret ?? this.secret,
      issuer: issuer ?? this.issuer,
      accountName: accountName ?? this.accountName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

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

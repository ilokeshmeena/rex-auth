class AuthUser {
  const AuthUser({required this.id, this.email, this.isLocal = false});

  final String id;
  final String? email;
  final bool isLocal;
}

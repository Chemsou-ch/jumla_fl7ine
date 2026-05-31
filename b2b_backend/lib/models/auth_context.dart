// carries the user info extracted from a validated JWT — injected by auth middleware
class AuthContext {
  const AuthContext({
    required this.userId,
    this.email,
    this.token,
  });

  final String userId;

  final String? email;

  final String? token;

  @override
  String toString() => 'AuthContext(userId: $userId, email: $email)';
}

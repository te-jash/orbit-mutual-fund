import 'package:equatable/equatable.dart';

/// Authenticated session entity returned after login.
class AuthSession extends Equatable {
  const AuthSession({
    required this.token,
    required this.expiresAt,
    required this.investorName,
    required this.investorId,
    required this.username,
  });

  final String token;
  final DateTime expiresAt;
  final String investorName;
  final String investorId;
  final String username;

  @override
  List<Object?> get props =>
      <Object?>[token, expiresAt, investorName, investorId, username];
}

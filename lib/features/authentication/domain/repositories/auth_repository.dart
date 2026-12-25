import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/entities/auth_session.dart';

/// Domain repository contract for authentication and session lifecycle.
abstract interface class AuthRepository {
  /// Authenticates using trimmed [username] and [password], persisting the
  /// returned token inside secure storage on success.
  Future<Result<AuthSession>> login({
    required String username,
    required String password,
  });

  /// Returns `true` when a non-empty, unexpired session token exists locally.
  Future<bool> hasValidSession();

  /// Clears the locally persisted session token and metadata.
  Future<void> logout();
}

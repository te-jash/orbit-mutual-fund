import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/core/utils/validators.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/entities/auth_session.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/repositories/auth_repository.dart';

/// Immutable UI state emitted by [LoginCubit] for `SCR-01`.
class LoginState extends Equatable {
  /// Creates a [LoginState] snapshot.
  const LoginState({
    this.usernameError,
    this.passwordError,
    this.authError,
    this.obscurePassword = true,
    this.isSubmitting = false,
    this.shouldClearPassword = false,
    this.session,
  });

  final String? usernameError;
  final String? passwordError;
  final String? authError;
  final bool obscurePassword;
  final bool isSubmitting;
  final bool shouldClearPassword;
  final AuthSession? session;

  bool get isSuccess => session != null;

  LoginState copyWith({
    String? usernameError,
    bool clearUsernameError = false,
    String? passwordError,
    bool clearPasswordError = false,
    String? authError,
    bool clearAuthError = false,
    bool? obscurePassword,
    bool? isSubmitting,
    bool? shouldClearPassword,
    AuthSession? session,
  }) {
    return LoginState(
      usernameError:
          clearUsernameError ? null : (usernameError ?? this.usernameError),
      passwordError:
          clearPasswordError ? null : (passwordError ?? this.passwordError),
      authError: clearAuthError ? null : (authError ?? this.authError),
      obscurePassword: obscurePassword ?? this.obscurePassword,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      shouldClearPassword: shouldClearPassword ?? false,
      session: session ?? this.session,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        usernameError,
        passwordError,
        authError,
        obscurePassword,
        isSubmitting,
        shouldClearPassword,
        session,
      ];
}

/// Manages login validation, password visibility, and guarded authentication (`LGN-01`–`LGN-06`).
class LoginCubit extends Cubit<LoginState> {
  /// Creates a [LoginCubit] backed by [_authRepository].
  LoginCubit(this._authRepository) : super(const LoginState());

  final AuthRepository _authRepository;

  /// Toggles password obscuring while ignoring taps during submission (`LGN-03`).
  void togglePasswordVisibility() {
    if (state.isSubmitting) {
      return;
    }
    emit(state.copyWith(obscurePassword: !state.obscurePassword));
  }

  /// Clears any active username or banner error as soon as the user edits the field.
  void clearUsernameError() {
    if (state.usernameError != null || state.authError != null) {
      emit(state.copyWith(clearUsernameError: true, clearAuthError: true));
    }
  }

  /// Clears any active password or banner error as soon as the user edits the field.
  void clearPasswordError() {
    if (state.passwordError != null || state.authError != null) {
      emit(state.copyWith(clearPasswordError: true, clearAuthError: true));
    }
  }

  /// Validates inputs locally, blocks duplicate requests, and submits credentials.
  Future<void> submit({
    required String rawUsername,
    required String rawPassword,
  }) async {
    // LGN-04: Prevent duplicate submissions while request is in progress.
    if (state.isSubmitting) {
      return;
    }

    final username = AppValidators.sanitizeUsername(rawUsername);
    final usernameErr = AppValidators.validateUsername(username);
    final passwordErr = AppValidators.validatePassword(rawPassword);

    if (usernameErr != null || passwordErr != null) {
      emit(
        state.copyWith(
          usernameError: usernameErr,
          clearUsernameError: usernameErr == null,
          passwordError: passwordErr,
          clearPasswordError: passwordErr == null,
          clearAuthError: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        clearUsernameError: true,
        clearPasswordError: true,
        clearAuthError: true,
      ),
    );

    final result = await _authRepository.login(
      username: username,
      password: rawPassword,
    );

    switch (result) {
      case Success<AuthSession>(:final data):
        emit(
          state.copyWith(
            isSubmitting: false,
            session: data,
          ),
        );
      case Err<AuthSession>(:final failure):
        final isInvalidCreds = failure is UnauthorizedFailure;
        emit(
          state.copyWith(
            isSubmitting: false,
            authError: failure.message,
            // LGN-05: Keep username and clear password on invalid credentials.
            shouldClearPassword: isInvalidCreds,
          ),
        );
    }
  }
}

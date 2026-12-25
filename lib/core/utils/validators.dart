import 'package:orbit_mutual_fund/core/constants/app_strings.dart';

/// Input validation and sanitization helpers enforcing `LGN-01` and `LGN-02`.
abstract final class AppValidators {
  static final RegExp _usernamePattern = RegExp(r'^[a-zA-Z0-9._]+$');

  /// Removes leading and trailing whitespace from a username before validation
  /// or submission to prevent avoidable auth mismatches.
  static String sanitizeUsername(String raw) => raw.trim();

  /// Validates username per LGN-01:
  /// - Required
  /// - Trimmed before validation
  /// - Length 4..30
  /// - Only letters, digits, dot (.) and underscore (_)
  static String? validateUsername(String? raw) {
    final trimmed = sanitizeUsername(raw ?? '');
    if (trimmed.isEmpty) {
      return AppStrings.usernameEmptyError;
    }
    if (trimmed.length < 4 || trimmed.length > 30) {
      return AppStrings.usernameLengthError;
    }
    if (!_usernamePattern.hasMatch(trimmed)) {
      return AppStrings.usernameFormatError;
    }
    return null;
  }

  /// Validates password per LGN-02:
  /// - Required
  /// - Minimum 8 characters
  static String? validatePassword(String? raw) {
    final value = raw ?? '';
    if (value.isEmpty) {
      return AppStrings.passwordEmptyError;
    }
    if (value.length < 8) {
      return AppStrings.passwordLengthError;
    }
    return null;
  }
}

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';

/// Base sealed failure exposed by repositories to domain and BLoC layers.
///
/// Using a sealed hierarchy forces exhaustive handling in presentation logic
/// while keeping raw exception details and stack traces out of the UI.
sealed class Failure extends Equatable {
  /// Creates a [Failure] with a user-facing [message] and optional [code].
  const Failure(this.message, {this.code});

  /// Safe, user-friendly error message suitable for display.
  final String message;

  /// Optional machine-readable error identifier.
  final String? code;

  @override
  List<Object?> get props => <Object?>[message, code];
}

/// Failure representing a missing network connection or unreachable host.
final class NetworkFailure extends Failure {
  /// Creates a [NetworkFailure] with a default connectivity message.
  const NetworkFailure([super.message = AppStrings.networkError])
      : super(code: 'NETWORK_ERROR');
}

/// Failure representing a connection, send, or receive timeout.
final class TimeoutFailure extends Failure {
  /// Creates a [TimeoutFailure] with a default timeout message.
  const TimeoutFailure([super.message = AppStrings.timeoutError])
      : super(code: 'TIMEOUT');
}

/// Failure representing HTTP 5xx server-side errors.
final class ServerFailure extends Failure {
  /// Creates a [ServerFailure] with a safe fallback message.
  const ServerFailure([super.message = AppStrings.serverError, String? code])
      : super(code: code ?? 'SERVER_ERROR');
}

/// Failure representing HTTP 401 authentication rejection (`LGN-05`).
final class UnauthorizedFailure extends Failure {
  /// Creates an [UnauthorizedFailure] for invalid credentials or expired auth.
  const UnauthorizedFailure([super.message = AppStrings.invalidCredentialsError])
      : super(code: 'UNAUTHORIZED');
}

/// Failure representing HTTP 404 missing transaction, scheme, or holding.
final class NotFoundFailure extends Failure {
  /// Creates a [NotFoundFailure] describing the absent record.
  const NotFoundFailure([super.message = 'Requested record was not found.'])
      : super(code: 'NOT_FOUND');
}

/// Failure representing malformed JSON or unexpected payload structure.
final class ParseFailure extends Failure {
  /// Creates a [ParseFailure] when decoding fails safely.
  const ParseFailure([super.message = AppStrings.parseError])
      : super(code: 'PARSE_ERROR');
}

/// Catch-all failure for unexpected runtime errors.
final class UnknownFailure extends Failure {
  /// Creates an [UnknownFailure] with a generic safe message.
  const UnknownFailure([super.message = AppStrings.genericError])
      : super(code: 'UNKNOWN');
}

/// Internal exception thrown by data sources and mapped cleanly into [Failure].
class AppException implements Exception {
  const AppException({
    required this.type,
    required this.message,
    this.statusCode,
  });

  final AppExceptionType type;
  final String message;
  final int? statusCode;
}

enum AppExceptionType {
  network,
  timeout,
  unauthorized,
  notFound,
  server,
  parse,
  unknown,
}

/// Centralized mapper converting transport and parsing errors into [Failure]s.
abstract final class ErrorMapper {
  /// Maps a [DioException] into a user-friendly domain [Failure]
  /// without ever exposing raw stack traces or exception text (`LGN-06`).
  static Failure fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutFailure();
      case DioExceptionType.connectionError:
        return const NetworkFailure();
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode ?? 0;
        if (status == 401) {
          return const UnauthorizedFailure();
        }
        if (status == 404) {
          return const NotFoundFailure();
        }
        if (status >= 500) {
          return const ServerFailure();
        }
        return const UnknownFailure();
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const UnknownFailure();
      default:
        // Handles DioExceptionType.transformTimeout (Dio 5.9+) and any future
        // variants while remaining compatible with older Dio releases.
        if (error.type.name.toLowerCase().contains('timeout')) {
          return const TimeoutFailure();
        }
        return const UnknownFailure();
    }
  }

  /// Converts any thrown [error] object into a safe domain [Failure].
  static Failure fromObject(Object error) {
    if (error is Failure) {
      return error;
    }
    if (error is DioException) {
      return fromDioException(error);
    }
    if (error is FormatException || error is TypeError) {
      return const ParseFailure();
    }
    if (error is AppException) {
      return switch (error.type) {
        AppExceptionType.network => NetworkFailure(error.message),
        AppExceptionType.timeout => TimeoutFailure(error.message),
        AppExceptionType.unauthorized => UnauthorizedFailure(error.message),
        AppExceptionType.notFound => NotFoundFailure(error.message),
        AppExceptionType.server => ServerFailure(error.message),
        AppExceptionType.parse => ParseFailure(error.message),
        AppExceptionType.unknown => UnknownFailure(error.message),
      };
    }
    return const UnknownFailure();
  }
}

/// Discriminated union representing either a [Success] payload or an [Err].
sealed class Result<T> {
  const Result();
}

/// Successful repository outcome carrying [data] and optional cache metadata.
final class Success<T> extends Result<T> {
  /// Creates a [Success] result.
  const Success(this.data, {this.isFromCache = false, this.cachedAt});

  /// Validated domain value returned by the repository.
  final T data;

  /// `true` when the payload was restored from encrypted offline cache.
  final bool isFromCache;

  /// Timestamp indicating when the cached snapshot was saved, if applicable.
  final DateTime? cachedAt;
}

/// Failed repository outcome carrying a user-safe [Failure].
final class Err<T> extends Result<T> {
  /// Creates an [Err] result wrapping [failure].
  const Err(this.failure);

  /// Mapped domain failure explaining why the operation could not complete.
  final Failure failure;
}

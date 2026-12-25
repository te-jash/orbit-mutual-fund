import 'dart:developer' as developer;

import 'package:orbit_mutual_fund/core/config/app_config.dart';

/// Severity levels supported by [AppLogger].
enum LogLevel {
  /// Low-level lifecycle and routing metadata (debug/dev/staging only).
  debug(500, 'DEBUG'),

  /// Normal operational milestones such as startup or request completion.
  info(800, 'INFO'),

  /// Recoverable issues such as cache fallback or retry attempts.
  warning(900, 'WARN'),

  /// Non-sensitive error types and stack traces for debugging failures.
  error(1000, 'ERROR');

  const LogLevel(this.developerLevel, this.label);

  /// Numeric level expected by `dart:developer`'s `log`.
  final int developerLevel;

  /// Concise label shown in structured log output.
  final String label;
}

/// Callback signature allowing tests to capture emitted logs cleanly.
typedef LogSink = void Function(
  LogLevel level,
  String tag,
  String message, {
  Object? error,
  StackTrace? stackTrace,
});

/// Security-safe, environment-aware logger (`NFR 4.4`).
///
/// Logging is active **only** in debug builds or in `dev`/`staging`
/// environments (controlled by [AppConfig.enableLogging]). Even when active,
/// callers must log only metadata (endpoint paths, status codes, durations,
/// runtime type names). As defense in depth, [sanitize] redacts common
/// credential and bearer-token patterns before writing to the console.
class AppLogger {
  /// Creates an [AppLogger] controlled by [config].
  ///
  /// Supply an optional [sink] in tests to assert emitted records without
  /// touching `dart:developer`.
  AppLogger({
    required this.config,
    LogSink? sink,
  }) : _sink = sink ?? _defaultDeveloperSink;

  /// Environment configuration determining whether logging is active.
  final AppConfig config;

  final LogSink _sink;

  /// Whether log output is currently enabled for this build/environment.
  bool get isEnabled => config.enableLogging;

  static final RegExp _bearerTokenPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  static final RegExp _secretKeyValuePattern = RegExp(
    r"""(password|passwd|pwd|token|access_token|refresh_token|authorization|secret)\s*[:=]\s*(?!Bearer\b)(?:Basic\s+[^\s,;}\]]+|"[^"]*"|'[^']*'|[^\s,;}\]]+)""",
    caseSensitive: false,
  );

  /// Emits a debug-level metadata log when [isEnabled] is `true`.
  void debug(String tag, String message) {
    _emit(LogLevel.debug, tag, message);
  }

  /// Emits an info-level milestone log when [isEnabled] is `true`.
  void info(String tag, String message) {
    _emit(LogLevel.info, tag, message);
  }

  /// Emits a warning-level log when [isEnabled] is `true`.
  void warning(String tag, String message) {
    _emit(LogLevel.warning, tag, message);
  }

  /// Emits an error-level log with optional [error] type and [stackTrace]
  /// when [isEnabled] is `true`.
  void error(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _emit(
      LogLevel.error,
      tag,
      message,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Redacts bearer tokens and sensitive key/value pairs as defense in depth
  /// against accidental credential leakage (`NFR 4.4`).
  static String sanitize(String input) {
    return input
        .replaceAll(_bearerTokenPattern, 'Bearer [REDACTED]')
        .replaceAllMapped(
          _secretKeyValuePattern,
          (match) => '${match.group(1)}=[REDACTED]',
        );
  }

  void _emit(
    LogLevel level,
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!isEnabled) {
      return;
    }
    final sanitizedMessage =
        '[${config.environmentLabel}] [${level.label}] ${sanitize(message)}';
    _sink(
      level,
      tag,
      sanitizedMessage,
      error: error != null ? sanitize(error.toString()) : null,
      stackTrace: stackTrace,
    );
  }

  static void _defaultDeveloperSink(
    LogLevel level,
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: 'OrbitMF.$tag',
      level: level.developerLevel,
      error: error,
      stackTrace: stackTrace,
    );
  }
}

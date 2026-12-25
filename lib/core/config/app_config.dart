import 'package:flutter/foundation.dart';

/// Supported runtime environments configured via `--dart-define=APP_ENV=...`.
///
/// Defaults to [AppEnvironment.dev] in debug builds and [AppEnvironment.prod]
/// in release/profile builds when `APP_ENV` is not explicitly supplied.
enum AppEnvironment {
  /// Local development environment with verbose metadata logging enabled.
  dev,

  /// Pre-production / QA environment with metadata logging enabled.
  staging,

  /// Production environment with console logging disabled unless in debug mode.
  prod,
}

/// Immutable runtime configuration controlling environment-aware behavior
/// such as safe diagnostic logging without leaking sensitive financial data
/// (`NFR 4.4`).
class AppConfig {
  /// Creates an [AppConfig] for the given [environment].
  const AppConfig({
    required this.environment,
    this.isDebugMode = kDebugMode,
  });

  /// Resolves [AppConfig] from the compile-time `APP_ENV` Dart define.
  ///
  /// Example:
  /// ```bash
  /// flutter run --dart-define=APP_ENV=staging
  /// flutter build apk --release --dart-define=APP_ENV=prod
  /// ```
  factory AppConfig.fromEnvironment() {
    const rawEnv = String.fromEnvironment('APP_ENV');
    return AppConfig(
      environment: parseEnvironment(rawEnv, isDebugMode: kDebugMode),
      isDebugMode: kDebugMode,
    );
  }

  /// Active application environment (`dev`, `staging`, or `prod`).
  final AppEnvironment environment;

  /// Whether the app is running in a debug build (`kDebugMode`).
  final bool isDebugMode;

  /// Whether safe diagnostic logging should be active.
  ///
  /// Enabled in debug builds and in `dev`/`staging` environments; disabled in
  /// release/profile `prod` builds.
  bool get enableLogging =>
      isDebugMode ||
      environment == AppEnvironment.dev ||
      environment == AppEnvironment.staging;

  /// Uppercase environment label suitable for metadata log prefixes.
  String get environmentLabel => environment.name.toUpperCase();

  /// Parses [raw] into an [AppEnvironment], falling back safely to `dev` in
  /// debug mode or `prod` otherwise when unrecognized or empty.
  static AppEnvironment parseEnvironment(
    String raw, {
    required bool isDebugMode,
  }) {
    return switch (raw.trim().toLowerCase()) {
      'dev' || 'development' => AppEnvironment.dev,
      'staging' || 'stage' || 'stg' => AppEnvironment.staging,
      'prod' || 'production' => AppEnvironment.prod,
      _ => isDebugMode ? AppEnvironment.dev : AppEnvironment.prod,
    };
  }
}

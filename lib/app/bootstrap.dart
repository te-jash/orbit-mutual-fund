import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/core/config/app_config.dart';
import 'package:orbit_mutual_fund/core/di/injection_container.dart';
import 'package:orbit_mutual_fund/core/logging/app_logger.dart';
import 'package:orbit_mutual_fund/core/storage/encrypted_cache_manager.dart';
import 'package:orbit_mutual_fund/core/storage/secure_token_storage.dart';

/// Initializes environment config, safe logging, encrypted storage, dependency
/// injection, and the metadata-only BLoC observer.
///
/// No sensitive financial values, tokens, or credentials are ever logged (`NFR 4.4`).
Future<void> bootstrapDependencies({AppConfig? config}) async {
  await initDependencies(config: config);

  final logger = sl<AppLogger>();
  logger.info('Bootstrap', 'Starting Orbit Mutual Fund (${logger.config.environmentLabel})');

  // Ensure encrypted Hive box is ready before first repository call.
  final cacheManager = sl<EncryptedCacheManager>();
  await cacheManager.initialize();
  logger.debug('Bootstrap', 'Encrypted cache initialized');

  // Check token expiry silently on startup.
  final tokenStorage = sl<SecureTokenStorage>();
  final isExpired = await tokenStorage.isTokenExpired();
  if (isExpired) {
    await tokenStorage.clearSession();
    logger.info('Auth', 'Expired session cleared on startup');
  }

  Bloc.observer = _SafeBlocObserver(logger);
}

/// Metadata-only BLoC observer that logs lifecycle events and state runtime
/// types without ever inspecting or printing state contents (`NFR 4.4`).
class _SafeBlocObserver extends BlocObserver {
  const _SafeBlocObserver(this._logger);

  final AppLogger _logger;

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    _logger.debug('BLoC', '${bloc.runtimeType} created');
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    _logger.debug(
      'BLoC',
      '${bloc.runtimeType}: ${change.currentState.runtimeType} -> ${change.nextState.runtimeType}',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    _logger.error(
      'BLoC',
      '${bloc.runtimeType} emitted ${error.runtimeType}',
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    _logger.debug('BLoC', '${bloc.runtimeType} closed');
    super.onClose(bloc);
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_mutual_fund/core/config/app_config.dart';
import 'package:orbit_mutual_fund/core/logging/app_logger.dart';

void main() {
  group('AppConfig environment gating', () {
    test('enables logging for dev and staging even in release mode', () {
      const devRelease = AppConfig(
        environment: AppEnvironment.dev,
        isDebugMode: false,
      );
      const stagingRelease = AppConfig(
        environment: AppEnvironment.staging,
        isDebugMode: false,
      );
      expect(devRelease.enableLogging, isTrue);
      expect(stagingRelease.enableLogging, isTrue);
    });

    test('disables logging in prod release mode, enables in prod debug', () {
      const prodRelease = AppConfig(
        environment: AppEnvironment.prod,
        isDebugMode: false,
      );
      const prodDebug = AppConfig(
        environment: AppEnvironment.prod,
        isDebugMode: true,
      );
      expect(prodRelease.enableLogging, isFalse);
      expect(prodDebug.enableLogging, isTrue);
    });

    test('parses APP_ENV strings safely with expected fallbacks', () {
      expect(
        AppConfig.parseEnvironment('staging', isDebugMode: false),
        AppEnvironment.staging,
      );
      expect(
        AppConfig.parseEnvironment('DEV', isDebugMode: false),
        AppEnvironment.dev,
      );
      expect(
        AppConfig.parseEnvironment('unknown', isDebugMode: true),
        AppEnvironment.dev,
      );
      expect(
        AppConfig.parseEnvironment('unknown', isDebugMode: false),
        AppEnvironment.prod,
      );
    });
  });

  group('AppLogger behavior & redaction (NFR 4.4)', () {
    test('suppresses all output in prod release mode', () {
      final records = <String>[];
      final logger = AppLogger(
        config: const AppConfig(
          environment: AppEnvironment.prod,
          isDebugMode: false,
        ),
        sink: (level, tag, message, {error, stackTrace}) {
          records.add('$tag: $message');
        },
      );

      logger
        ..debug('HTTP', '-> GET /dashboard/summary')
        ..info('Bootstrap', 'Started')
        ..warning('HTTP', 'timeout')
        ..error('BLoC', 'failure');

      expect(records, isEmpty);
    });

    test('emits tagged messages in dev/staging and redacts secrets', () {
      final records = <String>[];
      final logger = AppLogger(
        config: const AppConfig(
          environment: AppEnvironment.staging,
          isDebugMode: false,
        ),
        sink: (level, tag, message, {error, stackTrace}) {
          records.add('$tag: $message');
        },
      );

      logger.info(
        'Auth',
        'Header Authorization: Bearer abc.def.ghi password=Demo@1234',
      );

      expect(records, hasLength(1));
      expect(records.single, contains('[STAGING] [INFO]'));
      expect(records.single, contains('Bearer [REDACTED]'));
      expect(records.single, contains('password=[REDACTED]'));
      expect(records.single, isNot(contains('abc.def.ghi')));
      expect(records.single, isNot(contains('Demo@1234')));
    });
  });
}

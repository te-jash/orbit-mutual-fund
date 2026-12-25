import 'package:dio/dio.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/logging/app_logger.dart';
import 'package:orbit_mutual_fund/core/network/mock_api_interceptor.dart';
import 'package:orbit_mutual_fund/core/network/mock_error_simulator.dart';
import 'package:orbit_mutual_fund/core/storage/secure_token_storage.dart';

/// Configures the centralized [Dio] HTTP client with timeouts, auth bearer
/// injection, optional metadata-only logging in debug/dev/staging builds, and
/// the mock REST interceptor.
///
/// Request headers, credentials, query values, and request/response bodies are
/// **never** logged so financial data remains protected (`NFR 4.4`).
class DioClient {
  /// Creates a configured [DioClient] with bearer auth, optional safe logging,
  /// and mock interceptors.
  DioClient({
    required SecureTokenStorage tokenStorage,
    required MockErrorSimulator errorSimulator,
    AppLogger? logger,
  }) : _dio = Dio(
          BaseOptions(
            baseUrl: ApiEndpoints.baseUrl,
            connectTimeout: AppConstants.apiTimeout,
            receiveTimeout: AppConstants.apiTimeout,
            sendTimeout: AppConstants.apiTimeout,
            headers: const <String, String>{
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        ) {
    _dio.interceptors.add(_AuthHeaderInterceptor(tokenStorage));
    if (logger != null && logger.isEnabled) {
      _dio.interceptors.add(_SafeLoggingInterceptor(logger));
    }
    _dio.interceptors.add(MockApiInterceptor(errorSimulator));
  }

  final Dio _dio;

  /// Shared configured [Dio] instance injected into repository implementations.
  Dio get instance => _dio;
}

class _AuthHeaderInterceptor extends Interceptor {
  _AuthHeaderInterceptor(this._tokenStorage);

  final SecureTokenStorage _tokenStorage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.path != ApiEndpoints.login) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }
}

/// Metadata-only HTTP interceptor active in debug, dev, and staging builds.
///
/// Logs method, path, query parameter **keys**, HTTP status, exception type,
/// and elapsed latency. Headers, credentials, query values, and request/response
/// bodies are intentionally excluded (`NFR 4.4`).
class _SafeLoggingInterceptor extends Interceptor {
  _SafeLoggingInterceptor(this._logger);

  static const String _startKey = '_orbit_req_start_ms';

  final AppLogger _logger;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] = DateTime.now().millisecondsSinceEpoch;
    final queryKeys = options.queryParameters.keys;
    final querySuffix =
        queryKeys.isEmpty ? '' : ' queryKeys=[${queryKeys.join(', ')}]';
    _logger.debug('HTTP', '-> ${options.method} ${options.path}$querySuffix');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final opts = response.requestOptions;
    final elapsed = _elapsedMs(opts);
    _logger.info(
      'HTTP',
      '<- ${opts.method} ${opts.path} ${response.statusCode ?? '-'}$elapsed',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final opts = err.requestOptions;
    final elapsed = _elapsedMs(opts);
    final status = err.response?.statusCode;
    final statusPart = status != null ? ' status=$status' : '';
    _logger.warning(
      'HTTP',
      'xx ${opts.method} ${opts.path} ${err.type.name}$statusPart$elapsed',
    );
    handler.next(err);
  }

  String _elapsedMs(RequestOptions options) {
    final started = options.extra[_startKey];
    if (started is int) {
      final ms = DateTime.now().millisecondsSinceEpoch - started;
      return ' (${ms}ms)';
    }
    return '';
  }
}

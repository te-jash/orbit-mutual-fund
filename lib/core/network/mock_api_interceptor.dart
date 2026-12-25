import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/network/mock_error_simulator.dart';

/// Intercepts Dio requests to simulate a realistic REST backend using local
/// JSON assets with asynchronous latency, pagination, filtering, and
/// configurable error scenarios (Section 5 of assessment PDF).
class MockApiInterceptor extends Interceptor {
  /// Creates a [MockApiInterceptor] driven by [_errorSimulator].
  ///
  /// Pass a custom [assetBundle] or zero [simulatedDelay] in automated tests.
  MockApiInterceptor(
    this._errorSimulator, {
    this.assetBundle,
    this.simulatedDelay = const Duration(milliseconds: 550),
  });

  final MockErrorSimulator _errorSimulator;

  /// Optional asset bundle override used when running outside the app runtime.
  final AssetBundle? assetBundle;

  /// Base artificial latency applied to each request before jitter.
  final Duration simulatedDelay;
  final Random _random = Random();

  // Cached decoded assets to avoid repeated rootBundle disk reads.
  Map<String, dynamic>? _dashboardCache;
  Map<String, dynamic>? _portfolioCache;
  Map<String, dynamic>? _sipsCache;
  Map<String, dynamic>? _schemesCache;
  List<Map<String, dynamic>>? _txnHistoryCache;
  Map<String, dynamic>? _txnDetailsCache;

  AssetBundle get _bundle => assetBundle ?? rootBundle;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Slight jitter mirrors concurrent real-world network responses.
    final jitterMs = simulatedDelay.inMilliseconds == 0
        ? 0
        : _random.nextInt(250);
    await Future<void>.delayed(
      simulatedDelay + Duration(milliseconds: jitterMs),
    );

    final path = options.path;
    final scenario = _errorSimulator.scenarioFor(path);

    if (scenario == MockErrorScenario.networkFailure) {
      return handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'Simulated network failure',
        ),
      );
    }

    if (scenario == MockErrorScenario.timeout) {
      return handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
          message: 'Simulated timeout',
        ),
      );
    }

    if (scenario == MockErrorScenario.serverError) {
      return handler.resolve(
        Response<dynamic>(
          requestOptions: options,
          statusCode: 500,
          data: <String, dynamic>{'error': 'Internal server error'},
        ),
      );
    }

    if (scenario == MockErrorScenario.invalidJson) {
      return handler.resolve(
        Response<dynamic>(
          requestOptions: options,
          statusCode: 200,
          data: '<<<CORRUPTED_NON_JSON_PAYLOAD>>>',
        ),
      );
    }

    try {
      final response = await _routeRequest(options, scenario);
      return handler.resolve(response);
    } on FormatException {
      return handler.resolve(
        Response<dynamic>(
          requestOptions: options,
          statusCode: 200,
          data: 'invalid-json',
        ),
      );
    } catch (_) {
      return handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          message: 'Mock asset loading failure',
        ),
      );
    }
  }

  Future<Response<dynamic>> _routeRequest(
    RequestOptions options,
    MockErrorScenario scenario,
  ) async {
    final path = options.path;

    // POST /auth/login
    if (path == ApiEndpoints.login && options.method.toUpperCase() == 'POST') {
      return _handleLogin(options);
    }

    // GET /dashboard/summary (5.2)
    if (path == ApiEndpoints.dashboardSummary) {
      if (scenario == MockErrorScenario.emptyResponse) {
        return _ok(options, <String, dynamic>{
          'investor': <String, dynamic>{
            'investorId': 'INV100245',
            'name': 'Demo Investor',
          },
          'asOnDate': '2026-11-20',
          'portfolioSummary': <String, dynamic>{
            'currentValue': 0.0,
            'investedAmount': 0.0,
            'returns': 0.0,
            'absoluteReturnPercent': 0.0,
            'schemeCount': 0,
            'folioCount': 0,
          },
          'performance': <String, dynamic>{
            'period': '1Y',
            'points': <dynamic>[],
          },
          'assetAllocation': <dynamic>[],
        });
      }
      _dashboardCache ??= await _loadJsonMap('assets/mock_api/dashboard_summary.json');
      return _ok(options, _dashboardCache);
    }

    // GET /portfolio/holdings (5.3)
    if (path == ApiEndpoints.portfolioHoldings) {
      if (scenario == MockErrorScenario.emptyResponse) {
        return _ok(options, <String, dynamic>{
          'asOnDate': '2026-11-20',
          'summary': <String, dynamic>{
            'currentValue': 0.0,
            'investedAmount': 0.0,
            'returns': 0.0,
            'absoluteReturnPercent': 0.0,
            'schemeCount': 0,
            'folioCount': 0,
          },
          'holdings': <dynamic>[],
        });
      }
      _portfolioCache ??= await _loadJsonMap('assets/mock_api/portfolio_holdings.json');
      return _ok(options, _portfolioCache);
    }

    // GET /sips/active (5.7)
    if (path == ApiEndpoints.activeSips) {
      if (scenario == MockErrorScenario.emptyResponse) {
        return _ok(options, <String, dynamic>{
          'summary': <String, dynamic>{
            'activeSipCount': 0,
            'totalMonthlyAmount': 0.0,
          },
          'sips': <dynamic>[],
        });
      }
      _sipsCache ??= await _loadJsonMap('assets/mock_api/active_sips.json');
      return _ok(options, _sipsCache);
    }

    // GET /schemes/:schemeCode?folioNumber=... (5.4)
    if (path.startsWith('/schemes/')) {
      final schemeCode = path.replaceFirst('/schemes/', '').trim();
      final folioNumber =
          options.queryParameters['folioNumber']?.toString().trim() ?? '';
      _schemesCache ??= await _loadJsonMap('assets/mock_api/scheme_details.json');
      final compositeKey = '${schemeCode}_$folioNumber';
      final match = _schemesCache![compositeKey] ?? _schemesCache![schemeCode];
      if (match == null) {
        return Response<dynamic>(
          requestOptions: options,
          statusCode: 404,
          data: <String, dynamic>{'error': 'Scheme or holding not found'},
        );
      }
      return _ok(options, match);
    }

    // GET /transactions/:transactionId (5.6)
    if (path.startsWith('/transactions/') && path != ApiEndpoints.transactions) {
      final transactionId = path.replaceFirst('/transactions/', '').trim();
      _txnDetailsCache ??=
          await _loadJsonMap('assets/mock_api/transaction_details.json');
      final match = _txnDetailsCache![transactionId];
      if (match == null) {
        return Response<dynamic>(
          requestOptions: options,
          statusCode: 404,
          data: <String, dynamic>{'error': 'Transaction not found'},
        );
      }
      return _ok(options, match);
    }

    // GET /transactions?page=1&pageSize=10&type=&status= (5.5)
    if (path == ApiEndpoints.transactions) {
      return _handleTransactionHistory(options, scenario);
    }

    return Response<dynamic>(
      requestOptions: options,
      statusCode: 404,
      data: <String, dynamic>{'error': 'Endpoint not found'},
    );
  }

  Response<dynamic> _handleLogin(RequestOptions options) {
    final body = options.data;
    final username =
        body is Map ? (body['username']?.toString().trim() ?? '') : '';
    final password = body is Map ? (body['password']?.toString() ?? '') : '';

    // Exact assessment demo credentials (Section 3.1).
    // Credentials are never logged or echoed back.
    if (username == 'demo.investor' && password == 'Demo@1234') {
      final expiresAt = DateTime.now().add(AppConstants.tokenValidity);
      final token = base64UrlEncode(
        utf8.encode('orbit_mock_session:${expiresAt.millisecondsSinceEpoch}'),
      );
      return _ok(options, <String, dynamic>{
        'token': token,
        'expiresAt': expiresAt.toIso8601String(),
        'investor': <String, dynamic>{
          'investorId': 'INV100245',
          'name': 'Demo Investor',
          'username': 'demo.investor',
        },
      });
    }

    return Response<dynamic>(
      requestOptions: options,
      statusCode: 401,
      data: <String, dynamic>{'error': AppStrings.invalidCredentialsError},
    );
  }

  Future<Response<dynamic>> _handleTransactionHistory(
    RequestOptions options,
    MockErrorScenario scenario,
  ) async {
    final page = int.tryParse(options.queryParameters['page']?.toString() ?? '1') ?? 1;
    final pageSize =
        int.tryParse(options.queryParameters['pageSize']?.toString() ?? '10') ?? 10;
    final typeFilter =
        options.queryParameters['type']?.toString().trim().toUpperCase();
    final statusFilter =
        options.queryParameters['status']?.toString().trim().toUpperCase();

    if (scenario == MockErrorScenario.paginationFailure && page > 1) {
      return Response<dynamic>(
        requestOptions: options,
        statusCode: 500,
        data: <String, dynamic>{'error': 'Failed to load next page'},
      );
    }

    if (scenario == MockErrorScenario.emptyResponse) {
      return _ok(options, <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        'totalCount': 0,
        'hasMore': false,
        'items': <dynamic>[],
      });
    }

    _txnHistoryCache ??= await _loadJsonList('assets/mock_api/transaction_history.json');

    var filtered = List<Map<String, dynamic>>.from(_txnHistoryCache!);
    if (typeFilter != null && typeFilter.isNotEmpty && typeFilter != 'ALL') {
      filtered = filtered
          .where((item) =>
              item['transactionType']?.toString().toUpperCase() == typeFilter)
          .toList();
    }
    if (statusFilter != null && statusFilter.isNotEmpty && statusFilter != 'ALL') {
      filtered = filtered
          .where(
              (item) => item['status']?.toString().toUpperCase() == statusFilter)
          .toList();
    }

    final totalCount = filtered.length;
    final start = (page - 1) * pageSize;
    final end = min(start + pageSize, totalCount);
    final items = start >= totalCount
        ? <Map<String, dynamic>>[]
        : filtered.sublist(start, end);

    return _ok(options, <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
      'totalCount': totalCount,
      'hasMore': end < totalCount,
      'items': items,
    });
  }

  Future<Map<String, dynamic>> _loadJsonMap(String assetPath) async {
    final raw = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const FormatException('Expected JSON object asset');
  }

  Future<List<Map<String, dynamic>>> _loadJsonList(String assetPath) async {
    final raw = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    throw const FormatException('Expected JSON array asset');
  }

  Response<dynamic> _ok(RequestOptions options, dynamic data) {
    return Response<dynamic>(
      requestOptions: options,
      statusCode: 200,
      data: data,
    );
  }
}

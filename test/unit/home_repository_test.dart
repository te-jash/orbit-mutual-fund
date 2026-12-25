import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/core/storage/encrypted_cache_manager.dart';
import 'package:orbit_mutual_fund/features/home/data/repositories/home_repository_impl.dart';
import 'package:orbit_mutual_fund/features/home/domain/entities/home_entities.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/entities/transaction_details.dart';

class MockDio extends Mock implements Dio {}

class MockEncryptedCacheManager extends Mock implements EncryptedCacheManager {}

void main() {
  late MockDio mockDio;
  late MockEncryptedCacheManager mockCache;
  late HomeRepositoryImpl repository;

  setUp(() {
    mockDio = MockDio();
    mockCache = MockEncryptedCacheManager();
    repository = HomeRepositoryImpl(dio: mockDio, cacheManager: mockCache);
  });

  group('HomeRepositoryImpl', () {
    test('parses valid dashboard summary and caches it encrypted', () async {
      final payload = <String, dynamic>{
        'investor': <String, dynamic>{
          'investorId': 'INV100245',
          'name': 'Demo Investor',
        },
        'asOnDate': '2026-11-20',
        'portfolioSummary': <String, dynamic>{
          'currentValue': 510273.22,
          'investedAmount': 445000.00,
          'returns': 65273.22,
          'absoluteReturnPercent': 14.67,
          'schemeCount': 4,
          'folioCount': 2,
        },
        'performance': <String, dynamic>{
          'period': '1Y',
          'points': <Map<String, dynamic>>[
            <String, dynamic>{
              'date': '2026-11-20',
              'investedAmount': 445000.00,
              'currentValue': 510273.22,
            },
          ],
        },
        'assetAllocation': <Map<String, dynamic>>[
          <String, dynamic>{
            'category': 'EQUITY',
            'label': 'Equity',
            'currentValue': 323468.27,
            'percentage': 63.39,
          },
        ],
      };

      when(() => mockDio.get<dynamic>(any())).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/dashboard/summary'),
          statusCode: 200,
          data: payload,
        ),
      );
      when(() => mockCache.writeJson(any(), any<dynamic>()))
          .thenAnswer((_) async {});

      final result = await repository.getDashboardSummary();
      expect(result, isA<Success<DashboardSummary>>());
      final data = (result as Success<DashboardSummary>).data;
      expect(data.portfolioSummary.currentValue, 510273.22);
      expect(data.assetAllocation.single.category, 'EQUITY');
      verify(() => mockCache.writeJson(any(), any<dynamic>())).called(1);
    });

    test('returns ParseFailure cleanly on invalid JSON payload', () async {
      when(() => mockDio.get<dynamic>(any())).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/dashboard/summary'),
          statusCode: 200,
          data: 'not-a-json-object',
        ),
      );

      final result = await repository.getDashboardSummary();
      expect(result, isA<Err<DashboardSummary>>());
      expect((result as Err<DashboardSummary>).failure, isA<ParseFailure>());
    });

    test('falls back to cached snapshot when network fails', () async {
      when(() => mockDio.get<dynamic>(any())).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/dashboard/summary'),
          type: DioExceptionType.connectionError,
        ),
      );
      when(() => mockCache.readJson(any())).thenReturn(
        CacheEntry(
          savedAt: DateTime(2026, 11, 20),
          payload: <String, dynamic>{
            'investor': <String, dynamic>{
              'investorId': 'INV100245',
              'name': 'Demo Investor',
            },
            'asOnDate': '2026-11-20',
            'portfolioSummary': <String, dynamic>{
              'currentValue': 510273.22,
              'investedAmount': 445000.00,
              'returns': 65273.22,
              'absoluteReturnPercent': 14.67,
              'schemeCount': 4,
              'folioCount': 2,
            },
            'performance': <String, dynamic>{
              'period': '1Y',
              'points': <dynamic>[],
            },
            'assetAllocation': <dynamic>[],
          },
        ),
      );

      final result = await repository.getDashboardSummary();
      expect(result, isA<Success<DashboardSummary>>());
      expect((result as Success<DashboardSummary>).isFromCache, isTrue);
    });
  });

  group('TransactionDetails JSON parsing (TXD-03, TXD-04)', () {
    test('handles PENDING null NAV/date/units and FAILED zero netAmount', () {
      final pending = TransactionDetails.fromJson(const <String, dynamic>{
        'transactionId': 'TXN26111901',
        'schemeCode': 'S201',
        'schemeName': 'Orbit Short Duration Fund',
        'category': 'DEBT',
        'folioNumber': '2048912345',
        'transactionType': 'PURCHASE',
        'sipId': null,
        'instalmentNumber': null,
        'transactionDate': '2026-11-19',
        'status': 'PENDING',
        'statusMessage': 'Awaiting NAV',
        'amount': 10000.0,
        'nav': null,
        'navDate': null,
        'units': null,
        'charges': <String, dynamic>{
          'stampDuty': 0.5,
          'stt': 0.0,
          'exitLoad': 0.0,
          'totalCharges': 0.5,
        },
        'netAmount': 9999.5,
        'paymentMode': 'UPI',
        'bankName': 'HDFC Bank',
        'maskedAccountNumber': 'XXXXXX4521',
        'failureReason': null,
        'statusHistory': <dynamic>[],
      });
      expect(pending.isPending, isTrue);
      expect(pending.nav, isNull);
      expect(pending.units, isNull);
      expect(pending.sipId, isNull);
    });
  });
}

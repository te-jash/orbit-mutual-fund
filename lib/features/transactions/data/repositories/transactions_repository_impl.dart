import 'package:dio/dio.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/core/storage/encrypted_cache_manager.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/entities/transaction_details.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/repositories/transactions_repository.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';

/// Concrete [TransactionsRepository] backed by [Dio] and encrypted Hive cache.
class TransactionsRepositoryImpl implements TransactionsRepository {
  /// Creates a [TransactionsRepositoryImpl].
  TransactionsRepositoryImpl({
    required Dio dio,
    required EncryptedCacheManager cacheManager,
  })  : _dio = dio,
        _cacheManager = cacheManager;

  final Dio _dio;
  final EncryptedCacheManager _cacheManager;

  @override
  Future<Result<PaginatedTransactions>> getTransactions({
    required int page,
    required int pageSize,
    String? typeFilter,
    String? statusFilter,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
      if (typeFilter != null && typeFilter.isNotEmpty) 'type': typeFilter,
      if (statusFilter != null && statusFilter.isNotEmpty) 'status': statusFilter,
    };

    final cacheKey =
        '${AppConstants.cacheTxnHistoryPrefix}p${page}_s${pageSize}_t${typeFilter ?? 'ALL'}_st${statusFilter ?? 'ALL'}';

    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.transactions,
        queryParameters: queryParams,
      );
      final map = JsonUtils.asMap(response.data);
      final paginated = PaginatedTransactions.fromJson(map);
      await _cacheManager.writeJson(cacheKey, map);
      return Success<PaginatedTransactions>(paginated);
    } catch (error) {
      final failure = ErrorMapper.fromObject(error);
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        final cached = _cacheManager.readJson(cacheKey);
        if (cached != null) {
          try {
            final paginated = PaginatedTransactions.fromJson(
              JsonUtils.asMap(cached.payload),
            );
            return Success<PaginatedTransactions>(
              paginated,
              isFromCache: true,
              cachedAt: cached.savedAt,
            );
          } catch (_) {
            // Fall through cleanly.
          }
        }
      }
      return Err<PaginatedTransactions>(failure);
    }
  }

  @override
  Future<Result<TransactionDetails>> getTransactionDetails(
    String transactionId,
  ) async {
    final cacheKey = '${AppConstants.cacheTxnDetailsPrefix}$transactionId';
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.transactionDetails(transactionId),
      );
      final map = JsonUtils.asMap(response.data);
      final details = TransactionDetails.fromJson(map);
      await _cacheManager.writeJson(cacheKey, map);
      return Success<TransactionDetails>(details);
    } catch (error) {
      final failure = ErrorMapper.fromObject(error);
      if (failure is NotFoundFailure) {
        return const Err<TransactionDetails>(
          NotFoundFailure(AppStrings.transactionNotFound),
        );
      }
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        final cached = _cacheManager.readJson(cacheKey);
        if (cached != null) {
          try {
            final details = TransactionDetails.fromJson(
              JsonUtils.asMap(cached.payload),
            );
            return Success<TransactionDetails>(
              details,
              isFromCache: true,
              cachedAt: cached.savedAt,
            );
          } catch (_) {
            // Fall through cleanly.
          }
        }
      }
      return Err<TransactionDetails>(failure);
    }
  }
}

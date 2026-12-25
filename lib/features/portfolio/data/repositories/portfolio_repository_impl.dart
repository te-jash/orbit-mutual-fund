import 'package:dio/dio.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/core/storage/encrypted_cache_manager.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/features/portfolio/domain/entities/portfolio_entities.dart';
import 'package:orbit_mutual_fund/features/portfolio/domain/repositories/portfolio_repository.dart';

/// Concrete [PortfolioRepository] backed by [Dio] and encrypted Hive cache.
class PortfolioRepositoryImpl implements PortfolioRepository {
  /// Creates a [PortfolioRepositoryImpl].
  PortfolioRepositoryImpl({
    required Dio dio,
    required EncryptedCacheManager cacheManager,
  })  : _dio = dio,
        _cacheManager = cacheManager;

  final Dio _dio;
  final EncryptedCacheManager _cacheManager;

  @override
  Future<Result<PortfolioResponse>> getPortfolioHoldings() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.portfolioHoldings);
      final map = JsonUtils.asMap(response.data);
      final model = PortfolioResponse.fromJson(map);
      await _cacheManager.writeJson(AppConstants.cachePortfolioHoldings, map);
      return Success<PortfolioResponse>(model);
    } catch (error) {
      final failure = ErrorMapper.fromObject(error);
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        final cached =
            _cacheManager.readJson(AppConstants.cachePortfolioHoldings);
        if (cached != null) {
          try {
            final model = PortfolioResponse.fromJson(
              JsonUtils.asMap(cached.payload),
            );
            return Success<PortfolioResponse>(
              model,
              isFromCache: true,
              cachedAt: cached.savedAt,
            );
          } catch (_) {
            // Fall through cleanly.
          }
        }
      }
      return Err<PortfolioResponse>(failure);
    }
  }
}

import 'package:dio/dio.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/core/storage/encrypted_cache_manager.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/features/home/domain/entities/home_entities.dart';
import 'package:orbit_mutual_fund/features/home/domain/repositories/home_repository.dart';

/// Concrete [HomeRepository] backed by [Dio] with encrypted Hive offline fallback.
class HomeRepositoryImpl implements HomeRepository {
  /// Creates a [HomeRepositoryImpl].
  HomeRepositoryImpl({
    required Dio dio,
    required EncryptedCacheManager cacheManager,
  })  : _dio = dio,
        _cacheManager = cacheManager;

  final Dio _dio;
  final EncryptedCacheManager _cacheManager;

  @override
  Future<Result<DashboardSummary>> getDashboardSummary() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.dashboardSummary);
      final map = JsonUtils.asMap(response.data);
      final model = DashboardSummary.fromJson(map);
      await _cacheManager.writeJson(AppConstants.cacheDashboardSummary, map);
      return Success<DashboardSummary>(model);
    } catch (error) {
      final failure = ErrorMapper.fromObject(error);
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        final cached = _cacheManager.readJson(AppConstants.cacheDashboardSummary);
        if (cached != null) {
          try {
            final model = DashboardSummary.fromJson(JsonUtils.asMap(cached.payload));
            return Success<DashboardSummary>(
              model,
              isFromCache: true,
              cachedAt: cached.savedAt,
            );
          } catch (_) {
            // Fall through to returning network failure if cache is corrupt.
          }
        }
      }
      return Err<DashboardSummary>(failure);
    }
  }

  @override
  Future<Result<ActiveSipsResponse>> getActiveSips() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.activeSips);
      final map = JsonUtils.asMap(response.data);
      final model = ActiveSipsResponse.fromJson(map);
      await _cacheManager.writeJson(AppConstants.cacheActiveSips, map);
      return Success<ActiveSipsResponse>(model);
    } catch (error) {
      final failure = ErrorMapper.fromObject(error);
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        final cached = _cacheManager.readJson(AppConstants.cacheActiveSips);
        if (cached != null) {
          try {
            final model = ActiveSipsResponse.fromJson(JsonUtils.asMap(cached.payload));
            return Success<ActiveSipsResponse>(
              model,
              isFromCache: true,
              cachedAt: cached.savedAt,
            );
          } catch (_) {
            // Fall through cleanly.
          }
        }
      }
      return Err<ActiveSipsResponse>(failure);
    }
  }
}

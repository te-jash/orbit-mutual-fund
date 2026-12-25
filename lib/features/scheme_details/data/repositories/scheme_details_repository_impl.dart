import 'package:dio/dio.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/core/storage/encrypted_cache_manager.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/features/scheme_details/domain/entities/scheme_details.dart';
import 'package:orbit_mutual_fund/features/scheme_details/domain/repositories/scheme_details_repository.dart';

/// Concrete [SchemeDetailsRepository] backed by [Dio] and encrypted Hive cache.
class SchemeDetailsRepositoryImpl implements SchemeDetailsRepository {
  /// Creates a [SchemeDetailsRepositoryImpl].
  SchemeDetailsRepositoryImpl({
    required Dio dio,
    required EncryptedCacheManager cacheManager,
  })  : _dio = dio,
        _cacheManager = cacheManager;

  final Dio _dio;
  final EncryptedCacheManager _cacheManager;

  @override
  Future<Result<SchemeDetails>> getSchemeDetails({
    required String schemeCode,
    required String folioNumber,
  }) async {
    final cacheKey =
        '${AppConstants.cacheSchemeDetailsPrefix}${schemeCode}_$folioNumber';
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.schemeDetails(schemeCode),
        queryParameters: <String, dynamic>{'folioNumber': folioNumber},
      );
      final map = JsonUtils.asMap(response.data);
      final details = SchemeDetails.fromJson(map);
      await _cacheManager.writeJson(cacheKey, map);
      return Success<SchemeDetails>(details);
    } catch (error) {
      final failure = ErrorMapper.fromObject(error);
      if (failure is NotFoundFailure) {
        return const Err<SchemeDetails>(
          NotFoundFailure(AppStrings.schemeNotFound),
        );
      }
      if (failure is NetworkFailure || failure is TimeoutFailure) {
        final cached = _cacheManager.readJson(cacheKey);
        if (cached != null) {
          try {
            final details = SchemeDetails.fromJson(
              JsonUtils.asMap(cached.payload),
            );
            return Success<SchemeDetails>(
              details,
              isFromCache: true,
              cachedAt: cached.savedAt,
            );
          } catch (_) {
            // Fall through cleanly.
          }
        }
      }
      return Err<SchemeDetails>(failure);
    }
  }
}

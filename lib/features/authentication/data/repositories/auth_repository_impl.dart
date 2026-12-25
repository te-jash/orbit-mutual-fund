import 'package:dio/dio.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/core/storage/secure_token_storage.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/entities/auth_session.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/repositories/auth_repository.dart';

/// Concrete [AuthRepository] backed by [Dio] and [SecureTokenStorage].
///
/// Passwords and issued tokens are intentionally never logged (`NFR 4.4`).
class AuthRepositoryImpl implements AuthRepository {
  /// Creates an [AuthRepositoryImpl].
  AuthRepositoryImpl({
    required Dio dio,
    required SecureTokenStorage tokenStorage,
  })  : _dio = dio,
        _tokenStorage = tokenStorage;

  final Dio _dio;
  final SecureTokenStorage _tokenStorage;

  @override
  Future<Result<AuthSession>> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.login,
        data: <String, dynamic>{
          'username': username.trim(),
          'password': password,
        },
      );

      final data = JsonUtils.asMap(response.data);
      final token = JsonUtils.asString(data['token']);
      final expiresAt = DateTime.tryParse(JsonUtils.asString(data['expiresAt'])) ??
          DateTime.now().add(AppConstants.tokenValidity);
      final investor = JsonUtils.asMap(data['investor']);

      if (token.isEmpty) {
        return const Err<AuthSession>(ParseFailure());
      }

      final session = AuthSession(
        token: token,
        expiresAt: expiresAt,
        investorName: JsonUtils.asString(investor['name'], fallback: 'Investor'),
        investorId: JsonUtils.asString(investor['investorId']),
        username: JsonUtils.asString(investor['username'], fallback: username.trim()),
      );

      await _tokenStorage.saveSession(
        token: session.token,
        username: session.username,
        expiresAt: session.expiresAt,
      );

      return Success<AuthSession>(session);
    } catch (error) {
      return Err<AuthSession>(ErrorMapper.fromObject(error));
    }
  }

  @override
  Future<bool> hasValidSession() => _tokenStorage.hasValidSession();

  @override
  Future<void> logout() => _tokenStorage.clearSession();
}

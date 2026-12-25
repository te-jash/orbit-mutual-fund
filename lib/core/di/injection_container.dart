import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:orbit_mutual_fund/core/config/app_config.dart';
import 'package:orbit_mutual_fund/core/logging/app_logger.dart';
import 'package:orbit_mutual_fund/core/network/dio_client.dart';
import 'package:orbit_mutual_fund/core/network/mock_error_simulator.dart';
import 'package:orbit_mutual_fund/core/routing/app_router.dart';
import 'package:orbit_mutual_fund/core/storage/encrypted_cache_manager.dart';
import 'package:orbit_mutual_fund/core/storage/secure_token_storage.dart';
import 'package:orbit_mutual_fund/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/repositories/auth_repository.dart';
import 'package:orbit_mutual_fund/features/authentication/presentation/bloc/login_cubit.dart';
import 'package:orbit_mutual_fund/features/calculator/domain/returns_calculator.dart';
import 'package:orbit_mutual_fund/features/calculator/presentation/cubit/calculator_cubit.dart';
import 'package:orbit_mutual_fund/features/home/data/repositories/home_repository_impl.dart';
import 'package:orbit_mutual_fund/features/home/domain/repositories/home_repository.dart';
import 'package:orbit_mutual_fund/features/home/presentation/cubit/active_sips_cubit.dart';
import 'package:orbit_mutual_fund/features/home/presentation/cubit/portfolio_summary_cubit.dart';
import 'package:orbit_mutual_fund/features/home/presentation/cubit/recent_transactions_cubit.dart';
import 'package:orbit_mutual_fund/features/portfolio/data/repositories/portfolio_repository_impl.dart';
import 'package:orbit_mutual_fund/features/portfolio/domain/repositories/portfolio_repository.dart';
import 'package:orbit_mutual_fund/features/portfolio/presentation/cubit/portfolio_cubit.dart';
import 'package:orbit_mutual_fund/features/scheme_details/data/repositories/scheme_details_repository_impl.dart';
import 'package:orbit_mutual_fund/features/scheme_details/domain/repositories/scheme_details_repository.dart';
import 'package:orbit_mutual_fund/features/scheme_details/presentation/cubit/scheme_details_cubit.dart';
import 'package:orbit_mutual_fund/features/transactions/data/repositories/transactions_repository_impl.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/repositories/transactions_repository.dart';
import 'package:orbit_mutual_fund/features/transactions/presentation/bloc/transaction_details_cubit.dart';
import 'package:orbit_mutual_fund/features/transactions/presentation/bloc/transaction_history_bloc.dart';

/// Global [GetIt] service locator used across the composition root.
final GetIt sl = GetIt.instance;

/// Registers config, logging, storage, networking, routing, repositories,
/// domain engines, and BLoC/Cubit factories. Must be called once before [runApp].
Future<void> initDependencies({AppConfig? config}) async {
  // Environment Configuration & Safe Logger (debug / dev / staging only)
  final resolvedConfig = config ?? AppConfig.fromEnvironment();
  sl..registerLazySingleton<AppConfig>(() => resolvedConfig)
    ..registerLazySingleton<AppLogger>(
    () => AppLogger(config: sl<AppConfig>()),
  )
  // Core Storage & Security
  ..registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
  )
  ..registerLazySingleton<SecureTokenStorage>(
    () => SecureTokenStorage(sl<FlutterSecureStorage>()),
  )
  ..registerLazySingleton<EncryptedCacheManager>(
    () => EncryptedCacheManager(sl<SecureTokenStorage>()),
  )

  // Networking & Mock Error Simulator
  ..registerLazySingleton<MockErrorSimulator>(MockErrorSimulator.new)
  ..registerLazySingleton<DioClient>(
    () => DioClient(
      tokenStorage: sl<SecureTokenStorage>(),
      errorSimulator: sl<MockErrorSimulator>(),
      logger: sl<AppLogger>(),
    ),
  )
  ..registerLazySingleton<Dio>(() => sl<DioClient>().instance)

  // Routing
  ..registerLazySingleton<AppRouter>(
    () => AppRouter(tokenStorage: sl<SecureTokenStorage>()),
  )

  // Repositories
  ..registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      dio: sl<Dio>(),
      tokenStorage: sl<SecureTokenStorage>(),
    ),
  )
  ..registerLazySingleton<HomeRepository>(
    () => HomeRepositoryImpl(
      dio: sl<Dio>(),
      cacheManager: sl<EncryptedCacheManager>(),
    ),
  )
  ..registerLazySingleton<TransactionsRepository>(
    () => TransactionsRepositoryImpl(
      dio: sl<Dio>(),
      cacheManager: sl<EncryptedCacheManager>(),
    ),
  )
  ..registerLazySingleton<PortfolioRepository>(
    () => PortfolioRepositoryImpl(
      dio: sl<Dio>(),
      cacheManager: sl<EncryptedCacheManager>(),
    ),
  )
  ..registerLazySingleton<SchemeDetailsRepository>(
    () => SchemeDetailsRepositoryImpl(
      dio: sl<Dio>(),
      cacheManager: sl<EncryptedCacheManager>(),
    ),
  )

  // Domain Engines
  ..registerLazySingleton<ReturnsCalculator>(ReturnsCalculator.new)

  // BLoCs & Cubits (factories so scoped screens dispose cleanly)
  ..registerFactory<LoginCubit>(() => LoginCubit(sl<AuthRepository>()))
  ..registerFactory<PortfolioSummaryCubit>(
    () => PortfolioSummaryCubit(sl<HomeRepository>()),
  )
  ..registerFactory<ActiveSipsCubit>(
    () => ActiveSipsCubit(sl<HomeRepository>()),
  )
  ..registerFactory<RecentTransactionsCubit>(
    () => RecentTransactionsCubit(sl<TransactionsRepository>()),
  )
  ..registerFactory<TransactionHistoryBloc>(
    () => TransactionHistoryBloc(sl<TransactionsRepository>()),
  )
  ..registerFactory<TransactionDetailsCubit>(
    () => TransactionDetailsCubit(sl<TransactionsRepository>()),
  )
  ..registerFactory<PortfolioCubit>(
    () => PortfolioCubit(sl<PortfolioRepository>()),
  )
  ..registerFactory<SchemeDetailsCubit>(
    () => SchemeDetailsCubit(sl<SchemeDetailsRepository>()),
  )
  ..registerFactory<CalculatorCubit>(
    () => CalculatorCubit(calculator: sl<ReturnsCalculator>()),
  );
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/di/injection_container.dart';
import 'package:orbit_mutual_fund/core/routing/app_router.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/theme/theme_cubit.dart';
import 'package:orbit_mutual_fund/features/calculator/presentation/cubit/calculator_cubit.dart';
import 'package:orbit_mutual_fund/features/home/presentation/cubit/active_sips_cubit.dart';
import 'package:orbit_mutual_fund/features/home/presentation/cubit/portfolio_summary_cubit.dart';
import 'package:orbit_mutual_fund/features/home/presentation/cubit/recent_transactions_cubit.dart';
import 'package:orbit_mutual_fund/features/portfolio/presentation/cubit/portfolio_cubit.dart';

/// Root application widget configuring Material 3 light/dark themes, GoRouter,
/// and tab-scoped BLoC/Cubit instances preserved across navigation switches.
class OrbitMutualFundApp extends StatefulWidget {
  /// Creates the root [OrbitMutualFundApp] widget.
  const OrbitMutualFundApp({super.key});

  @override
  State<OrbitMutualFundApp> createState() => _OrbitMutualFundAppState();
}

class _OrbitMutualFundAppState extends State<OrbitMutualFundApp> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = sl<AppRouter>();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(
          create: (_) => ThemeCubit(),
        ),
        // Preserved across bottom navigation tab switches (NAV-03).
        BlocProvider<PortfolioSummaryCubit>(
          create: (_) => sl<PortfolioSummaryCubit>(),
        ),
        BlocProvider<ActiveSipsCubit>(
          create: (_) => sl<ActiveSipsCubit>(),
        ),
        BlocProvider<RecentTransactionsCubit>(
          create: (_) => sl<RecentTransactionsCubit>(),
        ),
        BlocProvider<PortfolioCubit>(
          create: (_) => sl<PortfolioCubit>(),
        ),
        BlocProvider<CalculatorCubit>(
          create: (_) => sl<CalculatorCubit>(),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp.router(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            routerConfig: _appRouter.router,
            builder: (context, child) {
              // Clamp extreme system font scaling safely while supporting up to 1.3x (COM-05).
              final mediaQuery = MediaQuery.of(context);
              final clampedScale =
                  mediaQuery.textScaler.scale(1.0).clamp(0.85, 1.3);
              return MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: TextScaler.linear(clampedScale),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
          );
        },
      ),
    );
  }
}

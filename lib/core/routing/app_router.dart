import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/routing/route_names.dart';
import 'package:orbit_mutual_fund/core/storage/secure_token_storage.dart';
import 'package:orbit_mutual_fund/core/widgets/state_widgets.dart';
import 'package:orbit_mutual_fund/features/authentication/presentation/pages/login_page.dart';
import 'package:orbit_mutual_fund/features/calculator/presentation/pages/calculator_page.dart';
import 'package:orbit_mutual_fund/features/home/presentation/pages/home_page.dart';
import 'package:orbit_mutual_fund/features/portfolio/presentation/pages/portfolio_page.dart';
import 'package:orbit_mutual_fund/features/scheme_details/presentation/pages/scheme_details_page.dart';
import 'package:orbit_mutual_fund/features/transactions/presentation/pages/transaction_details_page.dart';
import 'package:orbit_mutual_fund/features/transactions/presentation/pages/transaction_history_page.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';

/// GoRouter configuration using [StatefulShellRoute.indexedStack] so all three
/// tabs preserve independent stacks, scroll positions, and calculator inputs
/// with the bottom navigation bar visible on nested routes (NAV-01 to NAV-05).
class AppRouter {
  /// Creates an [AppRouter] that gates protected routes using [_tokenStorage].
  AppRouter({required SecureTokenStorage tokenStorage})
      : _tokenStorage = tokenStorage;

  final SecureTokenStorage _tokenStorage;

  final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');
  final GlobalKey<NavigatorState> _homeNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'home');
  final GlobalKey<NavigatorState> _portfolioNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'portfolio');
  final GlobalKey<NavigatorState> _calculatorNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'calculator');

  /// Configured [GoRouter] instance wired into `MaterialApp.router`.
  late final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RouteNames.login,
    redirect: (context, state) async {
      final isLogin = state.matchedLocation == RouteNames.login;
      final hasSession = await _tokenStorage.hasValidSession();
      if (!hasSession && !isLogin) {
        return RouteNames.login;
      }
      if (hasSession && isLogin) {
        return RouteNames.home;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: RouteNames.login,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LoginPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MainShellScaffold(
            navigationShell: navigationShell,
            branchNavigatorKeys: <GlobalKey<NavigatorState>>[
              _homeNavigatorKey,
              _portfolioNavigatorKey,
              _calculatorNavigatorKey,
            ],
          );
        },
        branches: <StatefulShellBranch>[
          // Branch 0: Home (SCR-02 -> SCR-03 -> SCR-04)
          StatefulShellBranch(
            navigatorKey: _homeNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: RouteNames.home,
                builder: (context, state) {
                  final shell = StatefulNavigationShell.of(context);
                  return HomePage(
                    onSwitchTab: (index) => shell.goBranch(index),
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: 'transactions',
                    builder: (context, state) => const TransactionHistoryPage(),
                    routes: <RouteBase>[
                      GoRoute(
                        path: ':transactionId',
                        builder: (context, state) {
                          final id = state.pathParameters['transactionId'] ?? '';
                          final preview = state.extra is TransactionSummary
                              ? state.extra as TransactionSummary
                              : null;
                          return TransactionDetailsPage(
                            transactionId: id,
                            preview: preview,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          // Branch 1: Portfolio (SCR-05 -> SCR-06)
          StatefulShellBranch(
            navigatorKey: _portfolioNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: RouteNames.portfolio,
                builder: (context, state) => const PortfolioPage(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'schemes/:schemeCode',
                    builder: (context, state) {
                      final schemeCode =
                          state.pathParameters['schemeCode'] ?? '';
                      final folioNumber =
                          state.uri.queryParameters['folioNumber'] ?? '';
                      return SchemeDetailsPage(
                        schemeCode: schemeCode,
                        folioNumber: folioNumber,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          // Branch 2: Calculator (SCR-07)
          StatefulShellBranch(
            navigatorKey: _calculatorNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: RouteNames.calculator,
                builder: (context, state) => const CalculatorPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _MainShellScaffold extends StatelessWidget {
  const _MainShellScaffold({
    required this.navigationShell,
    required this.branchNavigatorKeys,
  });

  final StatefulNavigationShell navigationShell;
  final List<GlobalKey<NavigatorState>> branchNavigatorKeys;

  Future<void> _handleBackPress(BuildContext context) async {
    final currentBranchKey = branchNavigatorKeys[navigationShell.currentIndex];
    final branchNavigator = currentBranchKey.currentState;

    // NAV-04: Pop nested route inside the active tab stack first.
    if (branchNavigator != null && branchNavigator.canPop()) {
      branchNavigator.pop();
      return;
    }

    // NAV-04: On non-Home tab root, switch back to Home tab.
    if (navigationShell.currentIndex != 0) {
      navigationShell.goBranch(0);
      return;
    }

    // NAV-04: On Home root, confirm exit cleanly.
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.exitAppTitle),
        content: const Text(AppStrings.exitAppMessage),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(84, 38),
            ),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackPress(context);
        }
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: CustomBottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) {
            // NAV-05: Tapping already-selected tab pops back to its root screen.
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
        ),
      ),
    );
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_colors.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/routing/route_names.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/theme/theme_cubit.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/core/widgets/common_widgets.dart';
import 'package:orbit_mutual_fund/core/widgets/loading_skeleton.dart';
import 'package:orbit_mutual_fund/core/widgets/state_widgets.dart';
import 'package:orbit_mutual_fund/features/calculator/domain/returns_calculator.dart';
import 'package:orbit_mutual_fund/features/calculator/presentation/cubit/calculator_cubit.dart';
import 'package:orbit_mutual_fund/features/home/presentation/cubit/active_sips_cubit.dart';
import 'package:orbit_mutual_fund/features/home/presentation/cubit/portfolio_summary_cubit.dart';
import 'package:orbit_mutual_fund/features/home/presentation/cubit/recent_transactions_cubit.dart';
import 'package:orbit_mutual_fund/features/home/presentation/widgets/asset_allocation_chart.dart';
import 'package:orbit_mutual_fund/features/home/presentation/widgets/performance_chart.dart';
import 'package:orbit_mutual_fund/features/home/presentation/widgets/quick_actions_grid.dart';
import 'package:orbit_mutual_fund/features/home/presentation/widgets/sip_card.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';
import 'package:orbit_mutual_fund/shared/widgets/transaction_tile.dart';

/// Home Dashboard (SCR-02).
///
/// Loads Portfolio Summary (5.2), Active SIPs (5.7), and Recent Transactions (5.5)
/// concurrently with independent Loading / Success / Empty / Error + Retry states
/// (HOM-15, HOM-16).
class HomePage extends StatefulWidget {
  /// Creates the [HomePage] dashboard tab with [onSwitchTab] for cross-tab
  /// actions (`View Portfolio`, empty-SIP Calculator CTA).
  const HomePage({
    super.key,
    required this.onSwitchTab,
  });

  final ValueChanged<int> onSwitchTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    // Load all three independent data sources concurrently (HOM-15).
    // Cubits guard against refetching when data is already loaded (NAV-03).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _loadAll(forceRefresh: false);
    });
  }

  Future<void> _loadAll({required bool forceRefresh}) async {
    await Future.wait<void>(<Future<void>>[
      context.read<PortfolioSummaryCubit>().load(forceRefresh: forceRefresh),
      context.read<ActiveSipsCubit>().load(forceRefresh: forceRefresh),
      context.read<RecentTransactionsCubit>().load(forceRefresh: forceRefresh),
    ]);
  }

  void _showComingSoon(String actionLabel) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$actionLabel — ${AppStrings.comingSoon}'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: colors.primaryAccent,
          // HOM-16: Pull-to-refresh reloads all three sections concurrently.
          onRefresh: () => _loadAll(forceRefresh: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // 1. Greeting Header
                _GreetingHeader(
                  onOpenCalculator: () => widget.onSwitchTab(2),
                ),
                const SizedBox(height: AppSpacing.lg),

                // 2. Section A: Portfolio Summary + Performance Chart
                _PortfolioSummarySection(
                  onViewPortfolio: () => widget.onSwitchTab(1),
                ),
                const SizedBox(height: AppSpacing.xl),

                // 3. Section B: Quick Actions (UI only — HOM-06)
                const SectionHeader(title: AppStrings.quickActionsTitle),
                const SizedBox(height: AppSpacing.md),
                QuickActionsGrid(onActionTap: _showComingSoon),
                const SizedBox(height: AppSpacing.xl),

                // 4. Section C: Asset Allocation (HOM-07, HOM-08)
                const _AssetAllocationSection(),

                // 5. Section D: My SIPs (HOM-09, HOM-10, HOM-11)
                _ActiveSipsSection(
                  onStartSipCalculator: () {
                    context
                        .read<CalculatorCubit>()
                        .selectMode(CalculatorMode.sip);
                    widget.onSwitchTab(2);
                  },
                ),
                const SizedBox(height: AppSpacing.xl),

                // 6. Section E: Recent Transactions (HOM-12, HOM-13, HOM-14)
                const _RecentTransactionsSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.onOpenCalculator});

  final VoidCallback onOpenCalculator;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<PortfolioSummaryCubit, PortfolioSummaryState, String>(
      selector: (state) {
        if (state is PortfolioSummaryLoaded) {
          return state.summary.investor.name;
        }
        if (state is PortfolioSummaryEmpty) {
          return state.investorName;
        }
        return 'Investor';
      },
      builder: (context, investorName) {
        final colors = context.appColors;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Semantics(
                    header: true,
                    child: Text(
                      'Hello, $investorName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppStrings.appName,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
              icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                color: colors.primaryAccent,
              ),
              onPressed: () {
                context.read<ThemeCubit>().toggleTheme(
                      Theme.of(context).brightness,
                    );
              },
            ),
            BlocBuilder<PortfolioSummaryCubit, PortfolioSummaryState>(
              builder: (context, state) {
                if (state is! PortfolioSummaryLoaded) {
                  return const SizedBox.shrink();
                }
                return IconButton(
                  tooltip:
                      state.isPrivacyMasked ? 'Show amounts' : 'Hide amounts',
                  icon: Icon(
                    state.isPrivacyMasked
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: colors.primaryAccent,
                  ),
                  onPressed: () =>
                      context.read<PortfolioSummaryCubit>().togglePrivacyMask(),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _PortfolioSummarySection extends StatelessWidget {
  const _PortfolioSummarySection({required this.onViewPortfolio});

  final VoidCallback onViewPortfolio;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PortfolioSummaryCubit, PortfolioSummaryState>(
      builder: (context, state) {
        if (state is PortfolioSummaryInitial ||
            state is PortfolioSummaryLoading) {
          return const CardSkeleton(height: 260);
        }

        if (state is PortfolioSummaryError) {
          return ErrorStateWidget(
            compact: true,
            message: state.message,
            onRetry: () => context
                .read<PortfolioSummaryCubit>()
                .load(forceRefresh: true),
          );
        }

        if (state is PortfolioSummaryEmpty) {
          return EmptyStateWidget(
            compact: true,
            icon: Icons.account_balance_wallet_outlined,
            message: AppStrings.noInvestmentsYet,
            actionLabel: AppStrings.viewPortfolio,
            onAction: onViewPortfolio,
          );
        }

        final loaded = state as PortfolioSummaryLoaded;
        final summary = loaded.summary;
        final metrics = summary.portfolioSummary;
        final isPositive = metrics.returns >= 0;
        final isMasked = loaded.isPrivacyMasked;
        final returnColor = isPositive
            ? const Color(0xFF6EF09A)
            : const Color(0xFFFF9B9B);

        return Column(
          children: <Widget>[
            if (loaded.isFromCache)
              const CacheNoticeBanner(message: AppStrings.offlineCacheBanner),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    AppColors.primaryNavy,
                    AppColors.secondaryBlue,
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primaryNavy.withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${AppStrings.portfolioSummaryTitle} • As on ${AppFormatters.formatDate(summary.asOnDate)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    label: isMasked
                        ? 'Current portfolio value hidden'
                        : 'Current portfolio value ${AppFormatters.formatCurrency(metrics.currentValue)}',
                    excludeSemantics: true,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        isMasked
                            ? AppFormatters.maskedAmount()
                            : AppFormatters.formatCurrency(
                                metrics.currentValue,
                              ),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Invested Amount',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isMasked
                                  ? AppFormatters.maskedAmount()
                                  : AppFormatters.formatCurrency(
                                      metrics.investedAmount,
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            const Text(
                              'Total Returns',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isMasked
                                  ? '••••'
                                  : '${AppFormatters.formatCurrency(metrics.returns, signed: true)} (${AppFormatters.formatPercent(metrics.absoluteReturnPercent)})',
                              textAlign: TextAlign.end,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: isMasked ? Colors.white : returnColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  PerformanceChart(
                    points: summary.performancePoints,
                    isMasked: isMasked,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Divider(color: Colors.white.withValues(alpha: 0.18)),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onViewPortfolio,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                      label: const Text(
                        AppStrings.viewPortfolio,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AssetAllocationSection extends StatelessWidget {
  const _AssetAllocationSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PortfolioSummaryCubit, PortfolioSummaryState>(
      builder: (context, state) {
        if (state is! PortfolioSummaryLoaded) {
          return const SizedBox.shrink();
        }
        // HOM-08: Never render an empty chart.
        if (state.summary.assetAllocation.isEmpty) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SectionHeader(title: AppStrings.assetAllocationTitle),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AssetAllocationChart(
                    items: state.summary.assetAllocation,
                    isMasked: state.isPrivacyMasked,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActiveSipsSection extends StatelessWidget {
  const _ActiveSipsSection({required this.onStartSipCalculator});

  final VoidCallback onStartSipCalculator;

  @override
  Widget build(BuildContext context) {
    final asOnDate = context.select<PortfolioSummaryCubit, DateTime?>(
      (cubit) => cubit.state is PortfolioSummaryLoaded
          ? AppFormatters.tryParseDate(
              (cubit.state as PortfolioSummaryLoaded).summary.asOnDate,
            )
          : null,
    );

    return BlocBuilder<ActiveSipsCubit, ActiveSipsState>(
      builder: (context, state) {
        if (state is ActiveSipsInitial || state is ActiveSipsLoading) {
          return const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SectionHeader(title: AppStrings.mySipsTitle),
              SizedBox(height: AppSpacing.md),
              CardSkeleton(height: 132),
            ],
          );
        }

        if (state is ActiveSipsError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SectionHeader(title: AppStrings.mySipsTitle),
              const SizedBox(height: AppSpacing.md),
              ErrorStateWidget(
                compact: true,
                message: state.message,
                onRetry: () =>
                    context.read<ActiveSipsCubit>().load(forceRefresh: true),
              ),
            ],
          );
        }

        if (state is ActiveSipsEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SectionHeader(title: AppStrings.mySipsTitle),
              const SizedBox(height: AppSpacing.md),
              // HOM-10: Empty state opens Calculator tab in SIP mode.
              EmptyStateWidget(
                compact: true,
                icon: Icons.autorenew_rounded,
                message: AppStrings.noActiveSips,
                actionLabel: AppStrings.startSipCalculatorCta,
                onAction: onStartSipCalculator,
              ),
            ],
          );
        }

        final loaded = state as ActiveSipsLoaded;
        final summary = loaded.response.summary;
        final sips = loaded.response.sips;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SectionHeader(
              title: '${AppStrings.mySipsTitle} (${summary.activeSipCount})',
              subtitle:
                  'Monthly Total: ${AppFormatters.formatCurrency(summary.totalMonthlyAmount)}',
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 172,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: sips.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, index) {
                  final sip = sips[index];
                  return ActiveSipCard(
                    sip: sip,
                    asOnDate: asOnDate,
                    onTap: () => showSipDetailsBottomSheet(context, sip),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RecentTransactionsSection extends StatelessWidget {
  const _RecentTransactionsSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RecentTransactionsCubit, RecentTransactionsState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SectionHeader(
              title: AppStrings.recentTransactionsTitle,
              actionLabel: AppStrings.viewAll,
              onActionTap: () => context.push(RouteNames.transactions),
            ),
            const SizedBox(height: AppSpacing.md),
            if (state is RecentTransactionsInitial ||
                state is RecentTransactionsLoading)
              const ListSkeleton(itemCount: 3)
            else if (state is RecentTransactionsError)
              ErrorStateWidget(
                compact: true,
                message: state.message,
                onRetry: () => context
                    .read<RecentTransactionsCubit>()
                    .load(forceRefresh: true),
              )
            else if (state is RecentTransactionsEmpty)
              const EmptyStateWidget(
                compact: true,
                icon: Icons.receipt_long_outlined,
                message: AppStrings.noTransactionsYet,
              )
            else
              Card(
                child: Column(
                  children: _buildRows(
                    context,
                    (state as RecentTransactionsLoaded).transactions,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _buildRows(
    BuildContext context,
    List<TransactionSummary> items,
  ) {
    final widgets = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final txn = items[i];
      widgets.add(
        TransactionTile(
          transaction: txn,
          onTap: () => context.push(
            RouteNames.transactionDetails(txn.transactionId),
            extra: txn,
          ),
        ),
      );
      if (i < items.length - 1) {
        widgets.add(const Divider(indent: 62));
      }
    }
    return widgets;
  }
}

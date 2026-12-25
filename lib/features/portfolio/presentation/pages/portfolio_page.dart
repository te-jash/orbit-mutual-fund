import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_colors.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/routing/route_names.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/core/widgets/common_widgets.dart';
import 'package:orbit_mutual_fund/core/widgets/loading_skeleton.dart';
import 'package:orbit_mutual_fund/core/widgets/state_widgets.dart';
import 'package:orbit_mutual_fund/features/portfolio/domain/entities/portfolio_entities.dart';
import 'package:orbit_mutual_fund/features/portfolio/presentation/cubit/portfolio_cubit.dart';

/// Portfolio Tab (SCR-05) with summary header, holdings list, pull-to-refresh,
/// and optional client-side sort & category filter (POR-01 to POR-05).
class PortfolioPage extends StatefulWidget {
  /// Creates the [PortfolioPage] holdings tab (`SCR-05`).
  const PortfolioPage({super.key});

  @override
  State<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends State<PortfolioPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<PortfolioCubit>().load(forceRefresh: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.portfolioTitle),
      ),
      body: BlocBuilder<PortfolioCubit, PortfolioState>(
        builder: (context, state) {
          if (state is PortfolioInitial || state is PortfolioLoading) {
            return const SingleChildScrollView(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: <Widget>[
                  CardSkeleton(height: 165),
                  SizedBox(height: AppSpacing.lg),
                  ListSkeleton(itemCount: 4),
                ],
              ),
            );
          }

          if (state is PortfolioError) {
            return RefreshIndicator(
              onRefresh: () =>
                  context.read<PortfolioCubit>().load(forceRefresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: <Widget>[
                  ErrorStateWidget(
                    message: state.message,
                    onRetry: () =>
                        context.read<PortfolioCubit>().load(forceRefresh: true),
                  ),
                ],
              ),
            );
          }

          if (state is PortfolioEmpty) {
            return RefreshIndicator(
              onRefresh: () =>
                  context.read<PortfolioCubit>().load(forceRefresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: const <Widget>[
                  EmptyStateWidget(
                    icon: Icons.account_balance_wallet_outlined,
                    message: AppStrings.noInvestmentsYet,
                  ),
                ],
              ),
            );
          }

          final loaded = state as PortfolioLoaded;
          final summary = loaded.portfolio.summary;
          final holdings = loaded.visibleHoldings;
          final isPositive = summary.returns >= 0;

          return RefreshIndicator(
            color: colors.primaryAccent,
            onRefresh: () =>
                context.read<PortfolioCubit>().load(forceRefresh: true),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (loaded.isFromCache)
                          const CacheNoticeBanner(
                            message: AppStrings.offlineCacheBanner,
                          ),

                        // POR-01: Summary header
                        Container(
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
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Current Value • As on ${AppFormatters.formatDate(loaded.portfolio.asOnDate)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  AppFormatters.formatCurrency(
                                    summary.currentValue,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _HeaderMetric(
                                      label: 'Invested',
                                      value: AppFormatters.formatCurrency(
                                        summary.investedAmount,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _HeaderMetric(
                                      label: 'Returns',
                                      alignEnd: true,
                                      value:
                                          '${AppFormatters.formatCurrency(summary.returns, signed: true)} (${AppFormatters.formatPercent(summary.absoluteReturnPercent)})',
                                      valueColor: isPositive
                                          ? const Color(0xFF6EF09A)
                                          : const Color(0xFFFF9B9B),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Divider(
                                  color: Colors.white.withValues(alpha: 0.18)),
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: 16,
                                runSpacing: 4,
                                children: <Widget>[
                                  _CountChip(
                                    icon: Icons.layers_outlined,
                                    label:
                                        '${summary.schemeCount} ${summary.schemeCount == 1 ? 'Scheme' : 'Schemes'}',
                                  ),
                                  _CountChip(
                                    icon: Icons.folder_outlined,
                                    label:
                                        '${summary.folioCount} ${summary.folioCount == 1 ? 'Folio' : 'Folios'}',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Optional sort & filter controls (POR-05)
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  'Holdings',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                            PopupMenuButton<PortfolioSortOption>(
                              initialValue: loaded.sortOption,
                              onSelected: (option) => context
                                  .read<PortfolioCubit>()
                                  .setSortOption(option),
                              itemBuilder: (_) => PortfolioSortOption.values
                                  .map(
                                    (option) =>
                                        PopupMenuItem<PortfolioSortOption>(
                                      value: option,
                                      child: Text(option.label),
                                    ),
                                  )
                                  .toList(),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.sort_rounded,
                                      size: 16,
                                      color: colors.primaryAccent,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      loaded.sortOption.label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: colors.primaryAccent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: loaded.availableCategories.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final cat = loaded.availableCategories[index];
                              final label = cat == 'ALL'
                                  ? 'All'
                                  : EnumMappers.categoryLabel(cat);
                              return ChoiceChip(
                                label: Text(label),
                                selected: loaded.categoryFilter == cat,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => context
                                    .read<PortfolioCubit>()
                                    .setCategoryFilter(cat),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                ),
                if (holdings.isEmpty)
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: EmptyStateWidget(
                        compact: true,
                        icon: Icons.filter_alt_off_outlined,
                        message: 'No holdings match this category filter.',
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    // Lazy sliver builder keeps large portfolios responsive (NFR 4.5).
                    sliver: SliverList.builder(
                      itemCount: holdings.length,
                      itemBuilder: (context, index) {
                        final holding = holdings[index];
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom:
                                index == holdings.length - 1 ? 0 : AppSpacing.md,
                          ),
                          child: InvestmentHoldingCard(
                            holding: holding,
                            onTap: () => context.push(
                              RouteNames.schemeDetails(
                                holding.schemeCode,
                                holding.folioNumber,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeaderMetric extends StatelessWidget {
  const _HeaderMetric({
    required this.label,
    required this.value,
    this.valueColor = Colors.white,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: Colors.white70),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: Colors.white70),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Reusable Investment Holding Card (POR-02).
class InvestmentHoldingCard extends StatelessWidget {
  /// Creates an [InvestmentHoldingCard] for [holding].
  const InvestmentHoldingCard({
    super.key,
    required this.holding,
    required this.onTap,
  });

  final HoldingItem holding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isPositive = holding.returns >= 0;
    final returnColor = isPositive ? colors.positive : colors.negative;
    final categoryLabel = EnumMappers.categoryLabel(holding.category);
    final categoryColor = EnumMappers.categoryColor(holding.category);
    final sipSummary = holding.hasActiveSip ? ', SIP active' : '';
    final semanticLabel =
        '${holding.schemeName}, $categoryLabel ${holding.subCategory}, '
        'Folio ${holding.folioNumber}$sipSummary. '
        'Current value ${AppFormatters.formatCurrency(holding.currentValue)}, '
        'Invested ${AppFormatters.formatCurrency(holding.investedAmount)}, '
        'Returns ${AppFormatters.formatCurrency(holding.returns, signed: true)} '
        '(${AppFormatters.formatPercent(holding.absoluteReturnPercent)}).';

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: semanticLabel,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: BorderSide(color: colors.divider),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: categoryColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$categoryLabel • ${holding.subCategory}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: categoryColor,
                        ),
                      ),
                    ),
                    if (holding.hasActiveSip)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.positiveSoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'SIP active',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: colors.positive,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  holding.schemeName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Folio: ${holding.folioNumber}',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.sm + 2),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _MetricColumn(
                        label: 'Current',
                        value:
                            AppFormatters.formatCurrency(holding.currentValue),
                      ),
                    ),
                    Expanded(
                      child: _MetricColumn(
                        label: 'Invested',
                        value: AppFormatters.formatCurrency(
                          holding.investedAmount,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _MetricColumn(
                        label: 'Returns',
                        alignEnd: true,
                        value: AppFormatters.formatCurrency(
                          holding.returns,
                          signed: true,
                        ),
                        subValue: AppFormatters.formatPercent(
                          holding.absoluteReturnPercent,
                        ),
                        valueColor: returnColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    this.subValue,
    this.valueColor,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final String? subValue;
  final Color? valueColor;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final effectiveValueColor = valueColor ?? colors.textPrimary;

    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: effectiveValueColor,
            ),
          ),
        ),
        if (subValue != null)
          Text(
            subValue!,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: effectiveValueColor,
            ),
          ),
      ],
    );
  }
}

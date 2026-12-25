import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/di/injection_container.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/core/widgets/common_widgets.dart';
import 'package:orbit_mutual_fund/core/widgets/loading_skeleton.dart';
import 'package:orbit_mutual_fund/core/widgets/state_widgets.dart';
import 'package:orbit_mutual_fund/features/scheme_details/domain/entities/scheme_details.dart';
import 'package:orbit_mutual_fund/features/scheme_details/presentation/cubit/scheme_details_cubit.dart';

/// Scheme Details (SCR-06) displaying scheme header, My Holding, Fund Info,
/// conditional Active SIP card (SCH-03), NAV sparkline, and not-found handling (SCH-04).
class SchemeDetailsPage extends StatelessWidget {
  /// Creates a [SchemeDetailsPage] fetching Section 5.4 details for
  /// [schemeCode] within [folioNumber].
  const SchemeDetailsPage({
    super.key,
    required this.schemeCode,
    required this.folioNumber,
  });

  final String schemeCode;
  final String folioNumber;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SchemeDetailsCubit>(
      create: (_) => sl<SchemeDetailsCubit>()
        ..load(schemeCode: schemeCode, folioNumber: folioNumber),
      child: _SchemeDetailsView(
        schemeCode: schemeCode,
        folioNumber: folioNumber,
      ),
    );
  }
}

class _SchemeDetailsView extends StatelessWidget {
  const _SchemeDetailsView({
    required this.schemeCode,
    required this.folioNumber,
  });

  final String schemeCode;
  final String folioNumber;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.schemeDetailsTitle),
      ),
      body: BlocBuilder<SchemeDetailsCubit, SchemeDetailsState>(
        builder: (context, state) {
          if (state is SchemeDetailsLoading) {
            return const SingleChildScrollView(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: <Widget>[
                  CardSkeleton(height: 140),
                  SizedBox(height: AppSpacing.md),
                  CardSkeleton(height: 200),
                  SizedBox(height: AppSpacing.md),
                  CardSkeleton(height: 180),
                ],
              ),
            );
          }

          if (state is SchemeDetailsNotFound) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: EmptyStateWidget(
                  icon: Icons.search_off_rounded,
                  title: 'Scheme Not Found',
                  message: state.message,
                  actionLabel: 'Go Back',
                  onAction: () => context.pop(),
                ),
              ),
            );
          }

          if (state is SchemeDetailsError) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: ErrorStateWidget(
                  message: state.message,
                  onRetry: () => context.read<SchemeDetailsCubit>().load(
                        schemeCode: schemeCode,
                        folioNumber: folioNumber,
                      ),
                ),
              ),
            );
          }

          final loaded = state as SchemeDetailsLoaded;
          final colors = context.appColors;
          final s = loaded.details;
          final h = s.holding;
          final f = s.fundInfo;
          final isPositive = h.returns >= 0;
          final riskColor = EnumMappers.riskLevelColorFor(s.riskLevel, colors);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (loaded.isFromCache)
                  const CacheNoticeBanner(
                    message: AppStrings.offlineCacheBanner,
                  ),

                // Scheme Information Header
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          s.schemeName,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: <Widget>[
                            _TagChip(
                              label:
                                  '${EnumMappers.categoryLabel(s.category)} • ${s.subCategory}',
                              color: EnumMappers.categoryColor(s.category),
                            ),
                            _TagChip(
                              label:
                                  '${EnumMappers.planLabel(s.plan)} • ${EnumMappers.optionLabel(s.option)}',
                              color: colors.secondaryAccent,
                            ),
                            _TagChip(
                              label: EnumMappers.riskLevelLabel(s.riskLevel),
                              color: riskColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // My Holding
                _SectionCard(
                  title: 'My Holding',
                  children: <Widget>[
                    _InfoRow(label: 'Folio Number', value: h.folioNumber),
                    _InfoRow(
                      label: 'Units Held',
                      value: AppFormatters.formatUnits(h.units),
                    ),
                    _InfoRow(
                      label: 'Average NAV',
                      value: '₹${AppFormatters.formatNav(h.averageNav)}',
                    ),
                    _InfoRow(
                      label: 'Current NAV',
                      value:
                          '₹${AppFormatters.formatNav(h.currentNav)} (${AppFormatters.formatDate(h.navDate)})',
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(),
                    ),
                    _InfoRow(
                      label: 'Invested Amount',
                      value: AppFormatters.formatCurrency(h.investedAmount),
                    ),
                    _InfoRow(
                      label: 'Current Value',
                      value: AppFormatters.formatCurrency(h.currentValue),
                      valueColor: colors.primaryAccent,
                      bold: true,
                    ),
                    _InfoRow(
                      label: 'Returns',
                      value:
                          '${AppFormatters.formatCurrency(h.returns, signed: true)} (${AppFormatters.formatPercent(h.absoluteReturnPercent)})',
                      valueColor: isPositive ? colors.positive : colors.negative,
                      bold: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // SCH-03: Show Active SIP card ONLY when activeSip != null.
                if (s.activeSip != null) ...<Widget>[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colors.positiveSoft,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.cardRadius),
                      border: Border.all(
                        color: colors.positive.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.autorenew_rounded,
                              size: 18,
                              color: colors.positive,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Active SIP',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: colors.positive,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _InfoRow(
                          label: 'Instalment Amount',
                          value: AppFormatters.formatCurrency(
                            s.activeSip!.amount,
                          ),
                          bold: true,
                        ),
                        _InfoRow(
                          label: 'Frequency',
                          value: EnumMappers.frequencyLabel(
                            s.activeSip!.frequency,
                          ),
                        ),
                        _InfoRow(
                          label: 'Next Instalment Date',
                          value: AppFormatters.formatDate(
                            s.activeSip!.nextInstalmentDate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // NAV History Sparkline (if available)
                if (s.navHistory.length >= 2) ...<Widget>[
                  _SectionCard(
                    title: 'NAV Trend',
                    children: <Widget>[
                      SizedBox(
                        height: 140,
                        child: _NavSparkline(points: s.navHistory),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Fund Information
                _SectionCard(
                  title: 'Fund Information',
                  children: <Widget>[
                    _InfoRow(label: 'Benchmark', value: f.benchmark),
                    _InfoRow(label: 'Fund Manager', value: f.fundManager),
                    _InfoRow(
                      label: 'Expense Ratio',
                      value: '${f.expenseRatioPercent.toStringAsFixed(2)}%',
                    ),
                    _InfoRow(label: 'Exit Load', value: f.exitLoad),
                    _InfoRow(
                      label: 'Minimum SIP',
                      value: AppFormatters.formatCurrency(f.minSipAmount),
                    ),
                    _InfoRow(
                      label: 'Minimum Lumpsum',
                      value: AppFormatters.formatCurrency(f.minLumpsumAmount),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NavSparkline extends StatelessWidget {
  const _NavSparkline({required this.points});

  final List<NavHistoryPoint> points;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final spots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;
    for (var i = 0; i < points.length; i++) {
      final nav = points[i].nav;
      spots.add(FlSpot(i.toDouble(), nav));
      minY = min(minY, nav);
      maxY = max(maxY, nav);
    }
    final pad = max((maxY - minY) * 0.2, 0.5);

    return Semantics(
      label:
          'NAV trend chart from ${AppFormatters.formatDate(points.first.date)} to ${AppFormatters.formatDate(points.last.date)}, latest NAV ₹${AppFormatters.formatNav(points.last.nav)}',
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (points.length - 1).toDouble(),
          minY: minY - pad,
          maxY: maxY + pad,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    value.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 10,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final idx = value.round();
                  if (idx < 0 || idx >= points.length) {
                    return const SizedBox.shrink();
                  }
                  if (idx != 0 &&
                      idx != points.length - 1 &&
                      idx != points.length ~/ 2) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(
                      AppFormatters.formatShortMonth(points[idx].date),
                      style: TextStyle(
                        fontSize: 10,
                        color: colors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: <LineChartBarData>[
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: colors.primaryAccent,
              barWidth: 2.5,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: colors.secondaryAccent.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: valueColor ?? colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

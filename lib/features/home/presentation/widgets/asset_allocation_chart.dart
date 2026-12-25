import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/features/home/domain/entities/home_entities.dart';

/// Doughnut chart + legend for Asset Allocation (HOM-07, HOM-08).
/// Unknown API categories render cleanly with neutral grey and API label.
class AssetAllocationChart extends StatelessWidget {
  /// Creates an [AssetAllocationChart] rendering [items].
  ///
  /// Currency values in the legend are obscured when [isMasked] is `true`.
  const AssetAllocationChart({
    super.key,
    required this.items,
    this.isMasked = false,
  });

  final List<AssetAllocationItem> items;
  final bool isMasked;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = context.appColors;
    final chartSummary = items
        .map(
          (i) =>
              '${EnumMappers.categoryLabel(i.category, apiLabel: i.label)} ${AppFormatters.formatPercent(i.percentage, signed: false)}',
        )
        .join(', ');

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 310;
        final chart = Semantics(
          label: 'Asset allocation chart: $chartSummary',
          excludeSemantics: true,
          child: SizedBox(
            width: 116,
            height: 116,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 34,
                sectionsSpace: 2,
                startDegreeOffset: -90,
                sections: items.map((item) {
                  final color = EnumMappers.categoryColor(item.category);
                  return PieChartSectionData(
                    color: color,
                    value: item.percentage <= 0 ? 0.01 : item.percentage,
                    radius: 20,
                    showTitle: false,
                  );
                }).toList(),
              ),
            ),
          ),
        );

        final legend = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: items.map((item) {
            final color = EnumMappers.categoryColor(item.category);
            final displayLabel = EnumMappers.categoryLabel(
              item.category,
              apiLabel: item.label,
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      displayLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        AppFormatters.formatPercent(
                          item.percentage,
                          signed: false,
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        isMasked
                            ? AppFormatters.maskedAmount()
                            : AppFormatters.formatCurrency(item.currentValue),
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        );

        if (isCompact) {
          return Column(
            children: <Widget>[
              chart,
              const SizedBox(height: AppSpacing.md),
              legend,
            ],
          );
        }

        return Row(
          children: <Widget>[
            chart,
            const SizedBox(width: AppSpacing.lg),
            Expanded(child: legend),
          ],
        );
      },
    );
  }
}

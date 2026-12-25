import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_colors.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/features/home/domain/entities/home_entities.dart';

/// Performance line/area chart plotting current value and invested amount
/// series over time using fl_chart 0.69.x (HOM-03, optional HOM-05 tooltip).
class PerformanceChart extends StatelessWidget {
  /// Creates a [PerformanceChart] from ordered [points].
  ///
  /// Axis values and tooltips are suppressed when [isMasked] is `true`.
  const PerformanceChart({
    super.key,
    required this.points,
    this.isMasked = false,
  });

  final List<PerformancePoint> points;
  final bool isMasked;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const SizedBox(
        height: 44,
        child: Center(
          child: Text(
            'More performance history will appear soon.',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ),
      );
    }

    final currentSpots = <FlSpot>[];
    final investedSpots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      currentSpots.add(FlSpot(i.toDouble(), pt.currentValue));
      investedSpots.add(FlSpot(i.toDouble(), pt.investedAmount));
      minY = min(minY, min(pt.currentValue, pt.investedAmount));
      maxY = max(maxY, max(pt.currentValue, pt.investedAmount));
    }

    final spread = max(maxY - minY, 1000.0);
    final paddedMin = max(0.0, minY - spread * 0.12);
    final paddedMax = maxY + spread * 0.12;
    final labelStep = max(1, (points.length / 4).floor());

    final latestPoint = points.last;
    final chartLabel = isMasked
        ? 'Portfolio performance chart, values hidden'
        : 'Portfolio performance chart showing current value ${AppFormatters.formatWholeCurrency(latestPoint.currentValue)} versus invested ${AppFormatters.formatWholeCurrency(latestPoint.investedAmount)} as of ${AppFormatters.formatDate(latestPoint.date)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          label: chartLabel,
          child: SizedBox(
            height: 158,
            child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (points.length - 1).toDouble(),
              minY: paddedMin,
              maxY: paddedMax,
              clipData: const FlClipData.all(),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: (paddedMax - paddedMin) / 3,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: Colors.white.withValues(alpha: 0.14),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    interval: (paddedMax - paddedMin) / 3,
                    getTitlesWidget: (value, meta) {
                      if (isMasked) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        child: Text(
                          AppFormatters.formatCompactInr(value),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                          ),
                        ),
                      );
                    },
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
                      final isEdge = idx == 0 || idx == points.length - 1;
                      if (!isEdge && idx % labelStep != 0) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        child: Text(
                          AppFormatters.formatShortMonth(points[idx].date),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 9.5,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                enabled: !isMasked,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) =>
                      AppColors.textPrimary.withValues(alpha: 0.92),
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final idx = spot.x.round().clamp(0, points.length - 1);
                      final date = AppFormatters.formatDate(points[idx].date);
                      final isCurrent = spot.barIndex == 0;
                      final label = isCurrent ? 'Current' : 'Invested';
                      return LineTooltipItem(
                        isCurrent
                            ? '$date\n$label: ${AppFormatters.formatWholeCurrency(spot.y)}'
                            : '$label: ${AppFormatters.formatWholeCurrency(spot.y)}',
                        TextStyle(
                          color: isCurrent ? Colors.white : Colors.white70,
                          fontSize: 11,
                          fontWeight:
                              isCurrent ? FontWeight.w600 : FontWeight.w400,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
              lineBarsData: <LineChartBarData>[
                LineChartBarData(
                  spots: currentSpots,
                  isCurved: true,
                  curveSmoothness: 0.25,
                  color: const Color(0xFF7DD3FC),
                  barWidth: 2.5,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        const Color(0xFF7DD3FC).withValues(alpha: 0.32),
                        const Color(0xFF7DD3FC).withValues(alpha: 0.02),
                      ],
                    ),
                  ),
                ),
                LineChartBarData(
                  spots: investedSpots,
                  isCurved: true,
                  curveSmoothness: 0.2,
                  color: Colors.white.withValues(alpha: 0.65),
                  barWidth: 1.75,
                  dashArray: const <int>[5, 4],
                  dotData: const FlDotData(show: false),
                ),
              ],
            ),
          ),
        ),
        ),
        const SizedBox(height: 8),
        const Wrap(
          spacing: 16,
          runSpacing: 4,
          children: <Widget>[
            _ChartLegendDot(color: Color(0xFF7DD3FC), label: 'Current Value'),
            _ChartLegendDot(
              color: Colors.white70,
              label: 'Invested Amount',
              dashed: true,
            ),
          ],
        ),
      ],
    );
  }
}

class _ChartLegendDot extends StatelessWidget {
  const _ChartLegendDot({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 12,
          height: dashed ? 2 : 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white70,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_colors.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/core/widgets/common_widgets.dart';
import 'package:orbit_mutual_fund/features/calculator/domain/returns_calculator.dart';
import 'package:orbit_mutual_fund/features/calculator/presentation/cubit/calculator_cubit.dart';

/// Returns Calculator (SCR-07) with independent SIP & Lumpsum inputs (CAL-01),
/// synced sliders & doughnut chart (CAL-08), inline validation hiding results
/// when invalid (CAL-03), and exact assessment disclaimer (CAL-07).
class CalculatorPage extends StatefulWidget {
  /// Creates the [CalculatorPage] tab (`SCR-07`).
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  late final TextEditingController _amountController;
  late final TextEditingController _returnController;
  late final TextEditingController _yearsController;
  CalculatorMode? _syncedMode;

  @override
  void initState() {
    super.initState();
    final initial = context.read<CalculatorCubit>().state;
    _syncedMode = initial.mode;
    _amountController = TextEditingController(text: initial.active.rawAmount);
    _returnController = TextEditingController(text: initial.active.rawReturn);
    _yearsController = TextEditingController(text: initial.active.rawYears);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _returnController.dispose();
    _yearsController.dispose();
    super.dispose();
  }

  void _syncControllersIfNeeded(CalculatorState state) {
    if (_syncedMode != state.mode) {
      _syncedMode = state.mode;
      _amountController.text = state.active.rawAmount;
      _returnController.text = state.active.rawReturn;
      _yearsController.text = state.active.rawYears;
    }
  }

  void _setControllerText(TextEditingController controller, String value) {
    if (controller.text == value) {
      return;
    }
    controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.calculatorTitle),
      ),
      body: BlocConsumer<CalculatorCubit, CalculatorState>(
        listener: (context, state) => _syncControllersIfNeeded(state),
        builder: (context, state) {
          _syncControllersIfNeeded(state);
          final cubit = context.read<CalculatorCubit>();
          final colors = context.appColors;
          final isSip = state.mode == CalculatorMode.sip;
          final active = state.active;

          final minAmt = isSip
              ? CalculatorBounds.sipMinAmount.toDouble()
              : CalculatorBounds.lumpsumMinAmount.toDouble();
          final maxAmt = isSip
              ? CalculatorBounds.sipMaxAmount.toDouble()
              : CalculatorBounds.lumpsumMaxAmount.toDouble();
          final amtStep = isSip ? 500.0 : 5000.0;

          final sliderAmtValue = (active.sliderAmount ?? minAmt).clamp(minAmt, maxAmt);
          final sliderRetValue = (active.sliderReturn ?? CalculatorBounds.minReturnPercent)
              .clamp(
                CalculatorBounds.minReturnPercent,
                CalculatorBounds.maxReturnPercent,
              );
          final sliderYearsValue = (active.sliderYears ?? CalculatorBounds.minYears.toDouble())
              .clamp(
                CalculatorBounds.minYears.toDouble(),
                CalculatorBounds.maxYears.toDouble(),
              );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // CAL-01: Segmented SIP / Lumpsum toggle
                SegmentedButton<CalculatorMode>(
                  segments: const <ButtonSegment<CalculatorMode>>[
                    ButtonSegment<CalculatorMode>(
                      value: CalculatorMode.sip,
                      label: Text(AppStrings.sipMode),
                      icon: Icon(Icons.autorenew_rounded, size: 18),
                    ),
                    ButtonSegment<CalculatorMode>(
                      value: CalculatorMode.lumpsum,
                      label: Text(AppStrings.lumpsumMode),
                      icon: Icon(Icons.savings_outlined, size: 18),
                    ),
                  ],
                  selected: <CalculatorMode>{state.mode},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      cubit.selectMode(selection.first);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.lg),

                // Input card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        CustomTextField(
                          controller: _amountController,
                          label: isSip
                              ? 'Monthly Investment (₹)'
                              : 'Total Investment (₹)',
                          hint: isSip ? '500 – 1,00,000' : '1,000 – 1,00,00,000',
                          prefixText: '₹ ',
                          errorText: active.amountError,
                          keyboardType: TextInputType.number,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: cubit.updateAmount,
                        ),
                        Slider(
                          value: sliderAmtValue,
                          min: minAmt,
                          max: maxAmt,
                          divisions: ((maxAmt - minAmt) / amtStep).round(),
                          activeColor: AppColors.primaryNavy,
                          onChanged: (val) {
                            final rounded = (val / amtStep).round() * amtStep.round();
                            final text = rounded.clamp(minAmt.round(), maxAmt.round()).toString();
                            _setControllerText(_amountController, text);
                            cubit.updateAmount(text);
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        CustomTextField(
                          controller: _returnController,
                          label: 'Expected Annual Return (%)',
                          hint: '1 – 30',
                          suffixText: '%',
                          errorText: active.returnError,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                          ],
                          onChanged: cubit.updateReturn,
                        ),
                        Slider(
                          value: sliderRetValue,
                          min: CalculatorBounds.minReturnPercent,
                          max: CalculatorBounds.maxReturnPercent,
                          divisions: 58,
                          activeColor: AppColors.secondaryBlue,
                          onChanged: (val) {
                            final stepped = (val * 2).round() / 2;
                            final text = stepped % 1 == 0
                                ? stepped.toInt().toString()
                                : stepped.toStringAsFixed(1);
                            _setControllerText(_returnController, text);
                            cubit.updateReturn(text);
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        CustomTextField(
                          controller: _yearsController,
                          label: 'Investment Duration (Years)',
                          hint: '1 – 40',
                          suffixText: 'Yrs',
                          errorText: active.yearsError,
                          keyboardType: TextInputType.number,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: cubit.updateYears,
                        ),
                        Slider(
                          value: sliderYearsValue,
                          min: CalculatorBounds.minYears.toDouble(),
                          max: CalculatorBounds.maxYears.toDouble(),
                          divisions:
                              CalculatorBounds.maxYears - CalculatorBounds.minYears,
                          activeColor: AppColors.positive,
                          onChanged: (val) {
                            final text = val.round().toString();
                            _setControllerText(_yearsController, text);
                            cubit.updateYears(text);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // CAL-03: Hide results while any input is invalid.
                if (active.result != null) ...<Widget>[
                  _ResultCard(result: active.result!),
                  if (active.schedule.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    _YearWiseGrowthCard(rows: active.schedule),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                ] else ...<Widget>[
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: colors.warningSoft,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.cardRadius),
                        border: Border.all(
                          color: colors.warning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.info_outline_rounded,
                            color: colors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Fix the highlighted input errors to view estimated returns.',
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],

                // CAL-07: Mandatory disclaimer text verbatim.
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.divider),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.gavel_outlined,
                        size: 16,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppStrings.calculatorDisclaimer,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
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

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final CalculationResult result;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final total = result.maturityValue <= 0 ? 1.0 : result.maturityValue;
    final investedRatio = (result.investedAmount / total) * 100;
    final returnsRatio = (result.estimatedReturns / total) * 100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                'Estimated Projection',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final chart = Semantics(
                  label:
                      'Projection breakdown: Invested ${AppFormatters.formatWholeCurrency(result.investedAmount)}, estimated returns ${AppFormatters.formatWholeCurrency(result.estimatedReturns)}, maturity value ${AppFormatters.formatWholeCurrency(result.maturityValue)}',
                  excludeSemantics: true,
                  child: SizedBox(
                    width: 112,
                    height: 112,
                    child: PieChart(
                      PieChartData(
                        centerSpaceRadius: 34,
                        sectionsSpace: 2,
                        startDegreeOffset: -90,
                        sections: <PieChartSectionData>[
                          PieChartSectionData(
                            color: colors.secondaryAccent,
                            value: investedRatio <= 0 ? 0.01 : investedRatio,
                            radius: 18,
                            showTitle: false,
                          ),
                          PieChartSectionData(
                            color: colors.positive,
                            value: returnsRatio <= 0 ? 0.01 : returnsRatio,
                            radius: 18,
                            showTitle: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                );

                final metrics = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _ResultRow(
                      label: 'Invested Amount',
                      value: AppFormatters.formatWholeCurrency(
                        result.investedAmount,
                      ),
                      dotColor: colors.secondaryAccent,
                    ),
                    const SizedBox(height: 10),
                    _ResultRow(
                      label: 'Estimated Returns',
                      value: AppFormatters.formatWholeCurrency(
                        result.estimatedReturns,
                      ),
                      dotColor: colors.positive,
                      valueColor: colors.positive,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(),
                    ),
                    _ResultRow(
                      label: 'Maturity Value',
                      value: AppFormatters.formatWholeCurrency(
                        result.maturityValue,
                      ),
                      valueColor: colors.primaryAccent,
                      emphasize: true,
                    ),
                  ],
                );

                if (constraints.maxWidth < 310) {
                  return Column(
                    children: <Widget>[
                      chart,
                      const SizedBox(height: AppSpacing.md),
                      metrics,
                    ],
                  );
                }

                return Row(
                  children: <Widget>[
                    chart,
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(child: metrics),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Collapsible year-by-year compounding schedule card (`CAL-08`).
class _YearWiseGrowthCard extends StatelessWidget {
  const _YearWiseGrowthCard({required this.rows});

  final List<YearWiseGrowthRow> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 2,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          leading: Icon(
            Icons.table_rows_outlined,
            size: 20,
            color: colors.primaryAccent,
          ),
          title: Text(
            'Year-wise Growth Breakdown',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          subtitle: Text(
            'Tap to inspect Year 1 to Year ${rows.length}',
            style: TextStyle(
              fontSize: 11.5,
              color: colors.textSecondary,
            ),
          ),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 40,
                    child: Text(
                      'Yr',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Invested',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Est. Gain',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Balance',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            ...List<Widget>.generate(rows.length, (index) {
              final row = rows[index];
              final isLast = index == rows.length - 1;
              return Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 10,
                    ),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: 40,
                          child: Text(
                            '${row.year}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  isLast ? FontWeight.w700 : FontWeight.w500,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              AppFormatters.formatWholeCurrency(
                                row.investedAmount,
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              AppFormatters.formatWholeCurrency(
                                row.estimatedReturns,
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: colors.positive,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              AppFormatters.formatWholeCurrency(
                                row.maturityValue,
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight:
                                    isLast ? FontWeight.w800 : FontWeight.w600,
                                color: isLast
                                    ? colors.primaryAccent
                                    : colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast) Divider(color: colors.divider),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.label,
    required this.value,
    this.dotColor,
    this.valueColor,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final Color? dotColor;
  final Color? valueColor;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (dotColor != null) ...<Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: emphasize ? 12.5 : 12,
                  color: colors.textSecondary,
                  fontWeight: emphasize ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontSize: emphasize ? 20 : 15,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w700,
              color: valueColor ?? colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

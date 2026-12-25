import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/features/calculator/domain/returns_calculator.dart';

/// Immutable input, validation, and output snapshot for a single calculator mode.
class CalculatorInputSet extends Equatable {
  /// Creates a [CalculatorInputSet].
  const CalculatorInputSet({
    required this.rawAmount,
    required this.rawReturn,
    required this.rawYears,
    this.amountError,
    this.returnError,
    this.yearsError,
    this.result,
    this.schedule = const <YearWiseGrowthRow>[],
  });

  final String rawAmount;
  final String rawReturn;
  final String rawYears;
  final String? amountError;
  final String? returnError;
  final String? yearsError;
  final CalculationResult? result;
  final List<YearWiseGrowthRow> schedule;

  bool get hasErrors =>
      amountError != null || returnError != null || yearsError != null;

  double? get sliderAmount => double.tryParse(rawAmount.trim().replaceAll(',', ''));
  double? get sliderReturn => double.tryParse(rawReturn.trim());
  double? get sliderYears => double.tryParse(rawYears.trim());

  @override
  List<Object?> get props => <Object?>[
        rawAmount,
        rawReturn,
        rawYears,
        amountError,
        returnError,
        yearsError,
        result?.investedAmount,
        result?.estimatedReturns,
        result?.maturityValue,
        schedule.length,
      ];
}

/// Combined state holding independent SIP and Lumpsum inputs (`CAL-01`).
class CalculatorState extends Equatable {
  /// Creates a [CalculatorState].
  const CalculatorState({
    required this.mode,
    required this.sip,
    required this.lumpsum,
  });

  final CalculatorMode mode;
  final CalculatorInputSet sip;
  final CalculatorInputSet lumpsum;

  CalculatorInputSet get active => mode == CalculatorMode.sip ? sip : lumpsum;

  CalculatorState copyWith({
    CalculatorMode? mode,
    CalculatorInputSet? sip,
    CalculatorInputSet? lumpsum,
  }) {
    return CalculatorState(
      mode: mode ?? this.mode,
      sip: sip ?? this.sip,
      lumpsum: lumpsum ?? this.lumpsum,
    );
  }

  @override
  List<Object?> get props => <Object?>[mode, sip, lumpsum];
}

/// Preserves independent SIP and Lumpsum inputs across mode and tab switches (`CAL-01`, `NAV-03`).
///
/// Results update live whenever inputs are valid and hide immediately on any
/// invalid input (`CAL-03`, `CAL-04`).
class CalculatorCubit extends Cubit<CalculatorState> {
  /// Creates a [CalculatorCubit] seeded with the PDF default inputs.
  CalculatorCubit({ReturnsCalculator calculator = const ReturnsCalculator()})
      : _calculator = calculator,
        super(
          CalculatorState(
            mode: CalculatorMode.sip,
            sip: _evaluate(
              calculator,
              CalculatorMode.sip,
              CalculatorBounds.sipDefaultAmount.toString(),
              CalculatorBounds.defaultReturnPercent.toStringAsFixed(0),
              CalculatorBounds.defaultYears.toString(),
            ),
            lumpsum: _evaluate(
              calculator,
              CalculatorMode.lumpsum,
              CalculatorBounds.lumpsumDefaultAmount.toString(),
              CalculatorBounds.defaultReturnPercent.toStringAsFixed(0),
              CalculatorBounds.defaultYears.toString(),
            ),
          ),
        );

  final ReturnsCalculator _calculator;

  static CalculatorInputSet _evaluate(
    ReturnsCalculator calculator,
    CalculatorMode mode,
    String rawAmount,
    String rawReturn,
    String rawYears,
  ) {
    final errors = calculator.validateInputs(
      mode: mode,
      rawAmount: rawAmount,
      rawReturn: rawReturn,
      rawYears: rawYears,
    );

    if (errors.hasErrors) {
      return CalculatorInputSet(
        rawAmount: rawAmount,
        rawReturn: rawReturn,
        rawYears: rawYears,
        amountError: errors.amountError,
        returnError: errors.returnError,
        yearsError: errors.yearsError,
        result: null,
      );
    }

    final amount = double.parse(rawAmount.trim().replaceAll(',', ''));
    final rate = double.parse(rawReturn.trim());
    final years = int.parse(rawYears.trim());

    final result = mode == CalculatorMode.sip
        ? calculator.calculateSip(
            monthlyInvestment: amount,
            annualReturnPercent: rate,
            years: years,
          )
        : calculator.calculateLumpsum(
            investmentAmount: amount,
            annualReturnPercent: rate,
            years: years,
          );

    final schedule = mode == CalculatorMode.sip
        ? calculator.calculateSipSchedule(
            monthlyInvestment: amount,
            annualReturnPercent: rate,
            years: years,
          )
        : calculator.calculateLumpsumSchedule(
            investmentAmount: amount,
            annualReturnPercent: rate,
            years: years,
          );

    return CalculatorInputSet(
      rawAmount: rawAmount,
      rawReturn: rawReturn,
      rawYears: rawYears,
      result: result,
      schedule: schedule,
    );
  }

  /// Switches between [CalculatorMode.sip] and [CalculatorMode.lumpsum]
  /// without discarding either mode's existing inputs.
  void selectMode(CalculatorMode mode) {
    if (state.mode == mode) {
      return;
    }
    emit(state.copyWith(mode: mode));
  }

  /// Updates the active mode's investment amount and recomputes live results.
  void updateAmount(String rawAmount) {
    final active = state.active;
    final next = _evaluate(
      _calculator,
      state.mode,
      rawAmount,
      active.rawReturn,
      active.rawYears,
    );
    emit(
      state.mode == CalculatorMode.sip
          ? state.copyWith(sip: next)
          : state.copyWith(lumpsum: next),
    );
  }

  /// Updates the active mode's expected annual return (%) and recomputes.
  void updateReturn(String rawReturn) {
    final active = state.active;
    final next = _evaluate(
      _calculator,
      state.mode,
      active.rawAmount,
      rawReturn,
      active.rawYears,
    );
    emit(
      state.mode == CalculatorMode.sip
          ? state.copyWith(sip: next)
          : state.copyWith(lumpsum: next),
    );
  }

  /// Updates the active mode's investment duration (years) and recomputes.
  void updateYears(String rawYears) {
    final active = state.active;
    final next = _evaluate(
      _calculator,
      state.mode,
      active.rawAmount,
      active.rawReturn,
      rawYears,
    );
    emit(
      state.mode == CalculatorMode.sip
          ? state.copyWith(sip: next)
          : state.copyWith(lumpsum: next),
    );
  }
}

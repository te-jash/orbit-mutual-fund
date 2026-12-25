import 'dart:math' as math;

/// Supported calculation modes for SCR-07.
/// Pure Dart file — intentionally ZERO Flutter imports (CAL-05).
enum CalculatorMode {
  sip,
  lumpsum,
}

/// Permitted bounds & defaults matching page 13 of the assessment PDF.
abstract final class CalculatorBounds {
  static const int sipMinAmount = 500;
  static const int sipMaxAmount = 100000;
  static const int sipDefaultAmount = 10000;

  static const int lumpsumMinAmount = 1000;
  static const int lumpsumMaxAmount = 10000000;
  static const int lumpsumDefaultAmount = 100000;

  static const double minReturnPercent = 1.0;
  static const double maxReturnPercent = 30.0;
  static const double defaultReturnPercent = 12.0;

  static const int minYears = 1;
  static const int maxYears = 40;
  static const int defaultYears = 10;
}

/// Full double-precision calculation output (round only on display — CAL-06).
class CalculationResult {
  const CalculationResult({
    required this.investedAmount,
    required this.estimatedReturns,
    required this.maturityValue,
  });

  /// Total principal invested in rupees (unrounded).
  final double investedAmount;

  /// Estimated wealth gain (`maturityValue - investedAmount`, unrounded).
  final double estimatedReturns;

  /// Total projected maturity value in rupees (unrounded).
  final double maturityValue;

  /// Invested amount rounded to the nearest whole rupee for display.
  int get roundedInvested => investedAmount.round();

  /// Estimated returns rounded to the nearest whole rupee for display.
  int get roundedEstimatedReturns => estimatedReturns.round();

  /// Maturity value rounded to the nearest whole rupee for display.
  int get roundedMaturityValue => maturityValue.round();
}

/// Annual projection snapshot powering the optional year-wise growth table (`CAL-08`).
class YearWiseGrowthRow {
  /// Creates a [YearWiseGrowthRow] for compounding [year] (`1..N`).
  const YearWiseGrowthRow({
    required this.year,
    required this.investedAmount,
    required this.estimatedReturns,
    required this.maturityValue,
  });

  /// Elapsed investment year (1-indexed).
  final int year;

  /// Cumulative principal invested up to the end of [year] (unrounded).
  final double investedAmount;

  /// Cumulative estimated returns up to the end of [year] (unrounded).
  final double estimatedReturns;

  /// Total projected balance at the end of [year] (unrounded).
  final double maturityValue;

  /// Invested amount rounded to the nearest whole rupee.
  int get roundedInvested => investedAmount.round();

  /// Estimated returns rounded to the nearest whole rupee.
  int get roundedEstimatedReturns => estimatedReturns.round();

  /// Maturity value rounded to the nearest whole rupee.
  int get roundedMaturityValue => maturityValue.round();
}

/// Field-level validation errors for calculator inputs (CAL-03).
class CalculatorValidationErrors {
  const CalculatorValidationErrors({
    this.amountError,
    this.returnError,
    this.yearsError,
  });

  final String? amountError;
  final String? returnError;
  final String? yearsError;

  bool get hasErrors =>
      amountError != null || returnError != null || yearsError != null;
}

/// Pure Dart mutual fund returns calculator (CAL-05).
///
/// Formulas:
/// - SIP (monthly annuity due):
///   `M = P × [((1 + i)^n - 1) / i] × (1 + i)`, where `i = r / 12 / 100`, `n = years × 12`
/// - Lumpsum (annual compounding):
///   `M = P × (1 + r / 100)^t`
class ReturnsCalculator {
  /// Creates a stateless [ReturnsCalculator].
  const ReturnsCalculator();

  static final RegExp _wholeNumberPattern = RegExp(r'^\d+$');
  static final RegExp _decimalUpToTwoPattern = RegExp(r'^\d+(\.\d{1,2})?$');

  /// Computes SIP maturity using the monthly annuity-due formula at full
  /// `double` precision (`CAL-06`).
  CalculationResult calculateSip({
    required double monthlyInvestment,
    required double annualReturnPercent,
    required int years,
  }) {
    final i = annualReturnPercent / 12.0 / 100.0;
    final n = years * 12;
    final invested = monthlyInvestment * n;
    final factor = (math.pow(1.0 + i, n).toDouble() - 1.0) / i;
    final maturity = monthlyInvestment * factor * (1.0 + i);
    final returns = maturity - invested;
    return CalculationResult(
      investedAmount: invested,
      estimatedReturns: returns,
      maturityValue: maturity,
    );
  }

  /// Generates a year-by-year SIP growth schedule from year 1 through [years] (`CAL-08`).
  List<YearWiseGrowthRow> calculateSipSchedule({
    required double monthlyInvestment,
    required double annualReturnPercent,
    required int years,
  }) {
    return List<YearWiseGrowthRow>.generate(
      years,
      (index) {
        final year = index + 1;
        final result = calculateSip(
          monthlyInvestment: monthlyInvestment,
          annualReturnPercent: annualReturnPercent,
          years: year,
        );
        return YearWiseGrowthRow(
          year: year,
          investedAmount: result.investedAmount,
          estimatedReturns: result.estimatedReturns,
          maturityValue: result.maturityValue,
        );
      },
      growable: false,
    );
  }

  /// Computes lumpsum maturity using annual compounding at full `double`
  /// precision (`CAL-06`).
  CalculationResult calculateLumpsum({
    required double investmentAmount,
    required double annualReturnPercent,
    required int years,
  }) {
    final invested = investmentAmount;
    final maturity =
        investmentAmount * math.pow(1.0 + annualReturnPercent / 100.0, years).toDouble();
    final returns = maturity - invested;
    return CalculationResult(
      investedAmount: invested,
      estimatedReturns: returns,
      maturityValue: maturity,
    );
  }

  /// Generates a year-by-year lumpsum growth schedule from year 1 through [years] (`CAL-08`).
  List<YearWiseGrowthRow> calculateLumpsumSchedule({
    required double investmentAmount,
    required double annualReturnPercent,
    required int years,
  }) {
    return List<YearWiseGrowthRow>.generate(
      years,
      (index) {
        final year = index + 1;
        final result = calculateLumpsum(
          investmentAmount: investmentAmount,
          annualReturnPercent: annualReturnPercent,
          years: year,
        );
        return YearWiseGrowthRow(
          year: year,
          investedAmount: result.investedAmount,
          estimatedReturns: result.estimatedReturns,
          maturityValue: result.maturityValue,
        );
      },
      growable: false,
    );
  }

  /// Validates raw text inputs for [mode] against `CalculatorBounds` (`CAL-03`).
  CalculatorValidationErrors validateInputs({
    required CalculatorMode mode,
    required String rawAmount,
    required String rawReturn,
    required String rawYears,
  }) {
    final amountError = _validateAmount(mode, rawAmount);
    final returnError = _validateReturn(rawReturn);
    final yearsError = _validateYears(rawYears);
    return CalculatorValidationErrors(
      amountError: amountError,
      returnError: returnError,
      yearsError: yearsError,
    );
  }

  String? _validateAmount(CalculatorMode mode, String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    if (cleaned.isEmpty) {
      return 'Please enter an investment amount';
    }
    if (!_wholeNumberPattern.hasMatch(cleaned)) {
      return 'Enter a whole rupee amount';
    }
    final parsed = int.tryParse(cleaned);
    if (parsed == null) {
      return 'Enter a valid number';
    }
    if (mode == CalculatorMode.sip) {
      if (parsed < CalculatorBounds.sipMinAmount ||
          parsed > CalculatorBounds.sipMaxAmount) {
        return 'Enter an amount between ₹500 and ₹1,00,000';
      }
    } else {
      if (parsed < CalculatorBounds.lumpsumMinAmount ||
          parsed > CalculatorBounds.lumpsumMaxAmount) {
        return 'Enter an amount between ₹1,000 and ₹1,00,00,000';
      }
    }
    return null;
  }

  String? _validateReturn(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) {
      return 'Please enter expected annual return';
    }
    if (!_decimalUpToTwoPattern.hasMatch(cleaned)) {
      return 'Enter a valid % (up to 2 decimal places)';
    }
    final parsed = double.tryParse(cleaned);
    if (parsed == null ||
        parsed < CalculatorBounds.minReturnPercent ||
        parsed > CalculatorBounds.maxReturnPercent) {
      return 'Enter a return rate between 1% and 30%';
    }
    return null;
  }

  String? _validateYears(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) {
      return 'Please enter investment duration';
    }
    if (!_wholeNumberPattern.hasMatch(cleaned)) {
      return 'Enter whole years only';
    }
    final parsed = int.tryParse(cleaned);
    if (parsed == null ||
        parsed < CalculatorBounds.minYears ||
        parsed > CalculatorBounds.maxYears) {
      return 'Enter a duration between 1 and 40 years';
    }
    return null;
  }
}

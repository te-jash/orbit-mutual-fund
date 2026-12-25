import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_mutual_fund/features/calculator/domain/returns_calculator.dart';

void main() {
  const calculator = ReturnsCalculator();

  group('ReturnsCalculator — PDF Reference Test Cases (CAL-06)', () {
    test('SIP: ₹10,000, 12%, 10 years', () {
      final result = calculator.calculateSip(
        monthlyInvestment: 10000,
        annualReturnPercent: 12,
        years: 10,
      );
      expect(result.roundedInvested, 1200000);
      expect(result.roundedEstimatedReturns, 1123391);
      expect(result.roundedMaturityValue, 2323391);
    });

    test('SIP: ₹5,000, 10%, 15 years', () {
      final result = calculator.calculateSip(
        monthlyInvestment: 5000,
        annualReturnPercent: 10,
        years: 15,
      );
      expect(result.roundedInvested, 900000);
      expect(result.roundedEstimatedReturns, 1189621);
      expect(result.roundedMaturityValue, 2089621);
    });

    test('SIP: ₹2,500, 8%, 5 years', () {
      final result = calculator.calculateSip(
        monthlyInvestment: 2500,
        annualReturnPercent: 8,
        years: 5,
      );
      expect(result.roundedInvested, 150000);
      expect(result.roundedEstimatedReturns, 34917);
      expect(result.roundedMaturityValue, 184917);
    });

    test('Lumpsum: ₹1,00,000, 12%, 10 years', () {
      final result = calculator.calculateLumpsum(
        investmentAmount: 100000,
        annualReturnPercent: 12,
        years: 10,
      );
      expect(result.roundedInvested, 100000);
      expect(result.roundedEstimatedReturns, 210585);
      expect(result.roundedMaturityValue, 310585);
    });

    test('Lumpsum: ₹50,000, 8%, 5 years', () {
      final result = calculator.calculateLumpsum(
        investmentAmount: 50000,
        annualReturnPercent: 8,
        years: 5,
      );
      expect(result.roundedInvested, 50000);
      expect(result.roundedEstimatedReturns, 23466);
      expect(result.roundedMaturityValue, 73466);
    });

    test('Lumpsum: ₹2,50,000, 10%, 20 years', () {
      final result = calculator.calculateLumpsum(
        investmentAmount: 250000,
        annualReturnPercent: 10,
        years: 20,
      );
      expect(result.roundedInvested, 250000);
      expect(result.roundedEstimatedReturns, 1431875);
      expect(result.roundedMaturityValue, 1681875);
    });
  });

  group('ReturnsCalculator — Input Validation (CAL-02, CAL-03)', () {
    test('rejects SIP amount below ₹500 and above ₹1,00,000', () {
      expect(
        calculator
            .validateInputs(
              mode: CalculatorMode.sip,
              rawAmount: '499',
              rawReturn: '12',
              rawYears: '10',
            )
            .amountError,
        'Enter an amount between ₹500 and ₹1,00,000',
      );
      expect(
        calculator
            .validateInputs(
              mode: CalculatorMode.sip,
              rawAmount: '100001',
              rawReturn: '12',
              rawYears: '10',
            )
            .amountError,
        'Enter an amount between ₹500 and ₹1,00,000',
      );
    });

    test('rejects non-whole amount and >2 decimal return rate', () {
      expect(
        calculator
            .validateInputs(
              mode: CalculatorMode.lumpsum,
              rawAmount: '5000.50',
              rawReturn: '12.345',
              rawYears: '5.5',
            )
            .hasErrors,
        isTrue,
      );
    });

    test('accepts valid lumpsum boundaries', () {
      expect(
        calculator
            .validateInputs(
              mode: CalculatorMode.lumpsum,
              rawAmount: '10000000',
              rawReturn: '30',
              rawYears: '40',
            )
            .hasErrors,
        isFalse,
      );
    });
  });

  group('ReturnsCalculator — Year-wise Growth Schedule (CAL-08)', () {
    test('SIP schedule produces 1..N rows matching year-10 reference case', () {
      final rows = calculator.calculateSipSchedule(
        monthlyInvestment: 10000,
        annualReturnPercent: 12,
        years: 10,
      );
      expect(rows, hasLength(10));
      expect(rows.first.year, 1);
      expect(rows.last.year, 10);
      expect(rows.last.roundedInvested, 1200000);
      expect(rows.last.roundedEstimatedReturns, 1123391);
      expect(rows.last.roundedMaturityValue, 2323391);
    });

    test('Lumpsum schedule produces 1..N rows matching year-10 reference case',
        () {
      final rows = calculator.calculateLumpsumSchedule(
        investmentAmount: 100000,
        annualReturnPercent: 12,
        years: 10,
      );
      expect(rows, hasLength(10));
      expect(rows.first.year, 1);
      expect(rows.last.year, 10);
      expect(rows.last.roundedInvested, 100000);
      expect(rows.last.roundedEstimatedReturns, 210585);
      expect(rows.last.roundedMaturityValue, 310585);
    });
  });
}

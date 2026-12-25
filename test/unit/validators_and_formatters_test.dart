import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/core/utils/validators.dart';

void main() {
  group('AppValidators (LGN-01, LGN-02)', () {
    test('validates empty, length, and allowed character rules for username', () {
      expect(AppValidators.validateUsername('   '), AppStrings.usernameEmptyError);
      expect(AppValidators.validateUsername('abc'), AppStrings.usernameLengthError);
      expect(
        AppValidators.validateUsername('user@invalid'),
        AppStrings.usernameFormatError,
      );
      expect(AppValidators.validateUsername('  demo.investor_1 '), isNull);
    });

    test('validates empty and minimum 8 character rules for password', () {
      expect(AppValidators.validatePassword(''), AppStrings.passwordEmptyError);
      expect(
        AppValidators.validatePassword('Short1!'),
        AppStrings.passwordLengthError,
      );
      expect(AppValidators.validatePassword('Demo@1234'), isNull);
    });
  });

  group('AppFormatters (COM-02, COM-03)', () {
    test('formats INR with Indian grouping and 2 decimals or whole rupees', () {
      expect(AppFormatters.formatCurrency(510273.22), '₹5,10,273.22');
      expect(AppFormatters.formatCurrency(65273.22, signed: true), '+₹65,273.22');
      expect(AppFormatters.formatCurrency(-1250.5, signed: true), '-₹1,250.50');
      expect(AppFormatters.formatWholeCurrency(2323391), '₹23,23,391');
    });

    test('formats dates, signed percentages, NAV, and units', () {
      expect(AppFormatters.formatDate('2026-11-16'), '16 Nov 2026');
      expect(AppFormatters.formatPercent(14.67), '+14.67%');
      expect(AppFormatters.formatPercent(-3.5), '-3.50%');
      expect(AppFormatters.formatNav(102.4567), '102.4567');
      expect(AppFormatters.formatUnits(1785.432), '1785.432');
    });
  });

  group('EnumMappers (COM-04)', () {
    test('maps known enums and falls back safely to Other', () {
      expect(EnumMappers.transactionTypeLabel('REDEMPTION'), 'Redemption');
      expect(EnumMappers.transactionTypeLabel('SWITCH_IN'), 'Switch In');
      expect(EnumMappers.transactionTypeLabel('FUTURE_TYPE'), 'Other');
      expect(EnumMappers.transactionStatusLabel('SUCCESS'), 'Success');
      expect(EnumMappers.transactionStatusLabel('MYSTERY'), 'Other');
      expect(
        EnumMappers.categoryLabel('COMMODITY', apiLabel: 'Gold ETF'),
        'Gold ETF',
      );
      expect(EnumMappers.categoryLabel('UNKNOWN_CAT'), 'Other');
    });
  });
}

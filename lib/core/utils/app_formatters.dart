import 'package:intl/intl.dart';

/// Shared formatting helper enforcing COM-02 and COM-03 across the app.
abstract final class AppFormatters {
  static final NumberFormat _inrTwoDecimals = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _inrWhole = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _indianGroupingWhole = NumberFormat.decimalPattern(
    'en_IN',
  );

  static final DateFormat _displayDate = DateFormat('dd MMM yyyy');
  static final DateFormat _displayDateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _shortMonth = DateFormat('MMM yy');

  /// Portfolio and transaction amounts: ₹5,10,273.22 (COM-02).
  static String formatCurrency(num value, {bool signed = false}) {
    final absFormatted = _inrTwoDecimals.format(value.abs());
    if (!signed) {
      return value < 0 ? '-$absFormatted' : absFormatted;
    }
    return value >= 0 ? '+$absFormatted' : '-$absFormatted';
  }

  /// Calculator and whole-rupee amounts: ₹23,23,391 (COM-02).
  static String formatWholeCurrency(num value, {bool signed = false}) {
    final rounded = value.round();
    final absFormatted = _inrWhole.format(rounded.abs());
    if (!signed) {
      return rounded < 0 ? '-$absFormatted' : absFormatted;
    }
    return rounded >= 0 ? '+$absFormatted' : '-$absFormatted';
  }

  /// Indian integer grouping without symbol, e.g. 1,00,000.
  static String formatIndianNumber(num value) {
    return _indianGroupingWhole.format(value.round());
  }

  /// Percentages with 2 decimals and explicit sign: +14.67% (COM-03).
  static String formatPercent(num value, {bool signed = true}) {
    final formatted = value.abs().toStringAsFixed(2);
    if (!signed) {
      return '$formatted%';
    }
    return value >= 0 ? '+$formatted%' : '-$formatted%';
  }

  /// NAV with 4 decimal places (COM-03).
  static String formatNav(num value) {
    return value.toStringAsFixed(4);
  }

  /// Units with 3 decimal places (COM-03).
  static String formatUnits(num value) {
    return value.toStringAsFixed(3);
  }

  /// Dates as `16 Nov 2026` (COM-03).
  static String formatDate(String? isoDate) {
    final parsed = tryParseDate(isoDate);
    if (parsed == null) {
      return '—';
    }
    return _displayDate.format(parsed);
  }

  /// Formats a [DateTime] as `16 Nov 2026`.
  static String formatDateTimeObj(DateTime date) {
    return _displayDate.format(date);
  }

  /// Formats an ISO timestamp for status history timelines.
  static String formatTimestamp(String? isoTimestamp) {
    final parsed = tryParseDate(isoTimestamp);
    if (parsed == null) {
      return '—';
    }
    return _displayDateTime.format(parsed.toLocal());
  }

  /// Short month label for chart axes (e.g., `Nov 26`).
  static String formatShortMonth(String? isoDate) {
    final parsed = tryParseDate(isoDate);
    if (parsed == null) {
      return '';
    }
    return _shortMonth.format(parsed);
  }

  /// Compact axis label for INR values (e.g., `₹4.5L`).
  static String formatCompactInr(num value) {
    final absVal = value.abs();
    if (absVal >= 10000000) {
      return '₹${(value / 10000000).toStringAsFixed(1)}Cr';
    }
    if (absVal >= 100000) {
      return '₹${(value / 100000).toStringAsFixed(1)}L';
    }
    if (absVal >= 1000) {
      return '₹${(value / 1000).toStringAsFixed(0)}k';
    }
    return '₹${value.toStringAsFixed(0)}';
  }

  /// Safely parses an ISO-8601 date string, returning `null` on empty or
  /// malformed input instead of throwing.
  static DateTime? tryParseDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    return DateTime.tryParse(raw.trim());
  }

  /// Masks an amount for the optional privacy toggle (HOM-05).
  static String maskedAmount() => '₹•,••,•••';
}

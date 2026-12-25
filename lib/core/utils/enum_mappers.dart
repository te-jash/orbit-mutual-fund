import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_colors.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';

/// Centralized enum-to-label and color mappers with safe fallbacks so unknown
/// API enum values never crash the app (`COM-04`).
abstract final class EnumMappers {
  /// Maps an API `transactionType` enum string to a display label.
  static String transactionTypeLabel(String? raw) {
    return switch (raw?.toUpperCase()) {
      'PURCHASE' => 'Purchase',
      'SIP' => 'SIP',
      'REDEMPTION' => 'Redemption',
      'SWITCH_IN' => 'Switch In',
      'SWITCH_OUT' => 'Switch Out',
      _ => 'Other',
    };
  }

  /// Maps an API transaction `status` enum string to a concise badge label.
  static String transactionStatusLabel(String? raw) {
    return switch (raw?.toUpperCase()) {
      'SUCCESS' || 'SUCCESSFUL' => 'Success',
      'PENDING' => 'Pending',
      'FAILED' => 'Failed',
      _ => 'Other',
    };
  }

  /// Returns the light-mode foreground/background color pair for [raw].
  static (Color fg, Color bg) transactionStatusColors(String? raw) =>
      transactionStatusColorsFor(raw, AppSemanticColors.light);

  /// Returns a theme-aware foreground/background color pair for [raw].
  static (Color fg, Color bg) transactionStatusColorsFor(
    String? raw,
    AppSemanticColors palette,
  ) {
    return switch (raw?.toUpperCase()) {
      'SUCCESS' || 'SUCCESSFUL' => (palette.positive, palette.positiveSoft),
      'PENDING' => (palette.warning, palette.warningSoft),
      'FAILED' => (palette.negative, palette.negativeSoft),
      _ => (palette.textSecondary, palette.surfaceVariant),
    };
  }

  /// Maps an asset category code to a readable label, preferring [apiLabel]
  /// when supplied for forward-compatible unknown categories (`HOM-07`).
  static String categoryLabel(String? raw, {String? apiLabel}) {
    if (apiLabel != null && apiLabel.trim().isNotEmpty) {
      return apiLabel.trim();
    }
    return switch (raw?.toUpperCase()) {
      'EQUITY' => 'Equity',
      'DEBT' => 'Debt',
      'HYBRID' => 'Hybrid',
      _ => 'Other',
    };
  }

  /// Returns the semantic chart/chip color for an asset category code.
  static Color categoryColor(String? raw) {
    return switch (raw?.toUpperCase()) {
      'EQUITY' => AppColors.equity,
      'DEBT' => AppColors.debt,
      'HYBRID' => AppColors.hybrid,
      _ => AppColors.unknownCategory,
    };
  }

  static String planLabel(String? raw) {
    return switch (raw?.toUpperCase()) {
      'DIRECT' => 'Direct',
      'REGULAR' => 'Regular',
      _ => 'Other',
    };
  }

  static String optionLabel(String? raw) {
    return switch (raw?.toUpperCase()) {
      'GROWTH' => 'Growth',
      'IDCW' => 'IDCW',
      'DIVIDEND' => 'Dividend',
      _ => 'Other',
    };
  }

  static String riskLevelLabel(String? raw) {
    return switch (raw?.toUpperCase()) {
      'LOW' => 'Low Risk',
      'LOW_TO_MODERATE' => 'Low to Moderate',
      'MODERATE' => 'Moderate Risk',
      'MODERATELY_HIGH' => 'Moderately High',
      'HIGH' => 'High Risk',
      'VERY_HIGH' => 'Very High Risk',
      _ => 'Other',
    };
  }

  static Color riskLevelColor(String? raw) =>
      riskLevelColorFor(raw, AppSemanticColors.light);

  /// Returns a theme-aware semantic color for scheme [raw] risk level.
  static Color riskLevelColorFor(String? raw, AppSemanticColors palette) {
    return switch (raw?.toUpperCase()) {
      'LOW' || 'LOW_TO_MODERATE' => palette.positive,
      'MODERATE' || 'MODERATELY_HIGH' => palette.warning,
      'HIGH' || 'VERY_HIGH' => palette.negative,
      _ => palette.textSecondary,
    };
  }

  static String frequencyLabel(String? raw) {
    return switch (raw?.toUpperCase()) {
      'MONTHLY' => 'Monthly',
      'QUARTERLY' => 'Quarterly',
      'WEEKLY' => 'Weekly',
      'DAILY' => 'Daily',
      _ => 'Other',
    };
  }

  static String paymentModeLabel(String? raw) {
    return switch (raw?.toUpperCase()) {
      'MANDATE' => 'Bank Mandate',
      'UPI' => 'UPI',
      'NET_BANKING' || 'NETBANKING' => 'Net Banking',
      'NEFT' => 'NEFT / RTGS',
      _ => 'Other',
    };
  }

  static String sipStatusLabel(String? raw) {
    return switch (raw?.toUpperCase()) {
      'ACTIVE' => 'Active',
      'PAUSED' => 'Paused',
      'CANCELLED' => 'Cancelled',
      'COMPLETED' => 'Completed',
      _ => 'Other',
    };
  }
}

/// Safe JSON extraction helpers preventing type-cast crashes on malformed payloads.
abstract final class JsonUtils {
  /// Extracts a `double` from numeric or numeric-string JSON values.
  static double asDouble(dynamic value, {double fallback = 0.0}) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value.trim()) ?? fallback;
    }
    return fallback;
  }

  static double? asNullableDouble(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value.trim());
    }
    return null;
  }

  static int asInt(dynamic value, {int fallback = 0}) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim()) ?? fallback;
    }
    return fallback;
  }

  static int? asNullableInt(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }

  static String asString(dynamic value, {String fallback = ''}) {
    if (value is String) {
      return value;
    }
    if (value != null) {
      return value.toString();
    }
    return fallback;
  }

  static String? asNullableString(dynamic value) {
    if (value == null) {
      return null;
    }
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  static bool asBool(dynamic value, {bool fallback = false}) {
    if (value is bool) {
      return value;
    }
    return fallback;
  }

  static Map<String, dynamic> asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    throw const FormatException('Expected JSON object');
  }

  static List<dynamic> asList(dynamic value) {
    if (value is List) {
      return value;
    }
    throw const FormatException('Expected JSON array');
  }
}

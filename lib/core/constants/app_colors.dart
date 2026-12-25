import 'package:material_ui/material_ui.dart';

/// Design color tokens aligned with the Orbit Mutual Fund specification.
///
/// Centralizing tokens prevents ad-hoc hex values across widgets and keeps
/// gain/loss semantics consistent (`HOM-02`, `POR-02`).
abstract final class AppColors {
  /// Primary brand navy used for key CTAs, active tabs, and summary cards.
  static const Color primaryNavy = Color(0xFF0F388B);

  /// Darker brand navy shade for gradients and pressed states.
  static const Color primaryNavyDark = Color(0xFF0A2761);

  /// Secondary blue used for links, accents, and secondary chart series.
  static const Color secondaryBlue = Color(0xFF1369B3);

  /// Lighter sky accent used for highlights on dark surfaces.
  static const Color accentSky = Color(0xFF3A8DDE);

  /// Soft cool-tinted scaffold background matching the reference palette.
  static const Color background = Color(0xFFEBF5F9);

  /// Elevated card and navigation bar surface color.
  static const Color surface = Color(0xFFFFFFFF);

  /// Subtle tinted surface for nested callouts and empty-state icons.
  static const Color surfaceVariant = Color(0xFFF3F8FB);

  /// Semantic positive/gain color (`returns >= 0`, `SUCCESS` status).
  static const Color positive = Color(0xFF1E9E4A);

  /// Soft background tint paired with [positive] text or icons.
  static const Color positiveSoft = Color(0xFFE6F6EC);

  /// Semantic negative/loss color (`returns < 0`, `FAILED` status, errors).
  static const Color negative = Color(0xFFD93A3A);

  /// Soft background tint paired with [negative] text or icons.
  static const Color negativeSoft = Color(0xFFFCEAEA);

  /// Semantic caution color (`PENDING` status, offline banner, due-soon tag).
  static const Color warning = Color(0xFFD9820B);

  /// Soft background tint paired with [warning] text or icons.
  static const Color warningSoft = Color(0xFFFFF4E0);

  /// High-contrast primary body and heading text color.
  static const Color textPrimary = Color(0xFF102033);

  /// Secondary label and metadata text color.
  static const Color textSecondary = Color(0xFF53657B);

  /// Muted placeholder, hint, and end-of-list caption color.
  static const Color textMuted = Color(0xFF7D8FA3);

  /// Default hairline border color for inputs and outlined controls.
  static const Color border = Color(0xFFD4E2EC);

  /// Subtle divider color separating list rows and card sections.
  static const Color divider = Color(0xFFE3EDF4);

  /// Base shimmer tone for loading skeleton placeholders.
  static const Color skeletonBase = Color(0xFFDCE7EE);

  /// Highlight shimmer tone for loading skeleton placeholders.
  static const Color skeletonHighlight = Color(0xFFEEF4F8);

  /// Chart color representing `EQUITY` asset allocation.
  static const Color equity = Color(0xFF0F388B);

  /// Chart color representing `DEBT` asset allocation.
  static const Color debt = Color(0xFF1369B3);

  /// Chart color representing `HYBRID` asset allocation.
  static const Color hybrid = Color(0xFF1E9E4A);

  /// Neutral fallback color for unrecognized API categories (`HOM-07`).
  static const Color unknownCategory = Color(0xFF7D8FA3);

  // Dark Mode Palette Tokens (COM-06)
  /// Deep navy-slate scaffold background for dark mode.
  static const Color darkBackground = Color(0xFF0B1220);

  /// Elevated dark card and navigation surface color.
  static const Color darkSurface = Color(0xFF131D2E);

  /// Subtle raised surface for nested dark callouts and icon wells.
  static const Color darkSurfaceVariant = Color(0xFF1B2940);

  /// Accessible sky-blue primary accent for text/icons on dark surfaces.
  static const Color darkPrimaryAccent = Color(0xFF6BA6FF);

  /// Crisp light primary text color for dark mode.
  static const Color darkTextPrimary = Color(0xFFF0F4F8);

  /// Muted secondary label color for dark mode.
  static const Color darkTextSecondary = Color(0xFFA0B1C5);

  /// Subtle placeholder/caption color for dark mode.
  static const Color darkTextMuted = Color(0xFF6E8299);

  /// Hairline border color on dark surfaces.
  static const Color darkBorder = Color(0xFF283952);

  /// Subtle row divider color on dark surfaces.
  static const Color darkDivider = Color(0xFF1F2E44);

  /// Base shimmer tone for dark-mode loading skeletons.
  static const Color darkSkeletonBase = Color(0xFF1A263A);

  /// Highlight shimmer tone for dark-mode loading skeletons.
  static const Color darkSkeletonHighlight = Color(0xFF24344D);

  /// High-contrast positive/gain accent for dark surfaces.
  static const Color darkPositive = Color(0xFF4AD47A);

  /// Translucent positive badge background for dark mode.
  static const Color darkPositiveSoft = Color(0xFF143524);

  /// High-contrast negative/loss accent for dark surfaces.
  static const Color darkNegative = Color(0xFFF06A6A);

  /// Translucent negative badge background for dark mode.
  static const Color darkNegativeSoft = Color(0xFF3A1A1E);

  /// High-contrast caution accent for dark surfaces.
  static const Color darkWarning = Color(0xFFF5B041);

  /// Translucent caution badge background for dark mode.
  static const Color darkWarningSoft = Color(0xFF382A12);
}

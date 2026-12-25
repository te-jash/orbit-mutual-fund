/// Centralized route path constants shared by [AppRouter] and navigation calls.
abstract final class RouteNames {
  /// Unauthenticated login screen (`SCR-01`), outside the bottom-nav shell.
  static const String login = '/login';

  /// Root route for the Home dashboard tab (`SCR-02`).
  static const String home = '/home';

  /// Nested transaction history route inside the Home tab stack (`SCR-03`).
  static const String transactions = '/home/transactions';

  /// Builds the nested transaction details route path (`SCR-04`).
  static String transactionDetails(String transactionId) =>
      '/home/transactions/$transactionId';

  /// Root route for the Portfolio holdings tab (`SCR-05`).
  static const String portfolio = '/portfolio';

  /// Builds the nested scheme details route path with folio query (`SCR-06`).
  static String schemeDetails(String schemeCode, String folioNumber) =>
      '/portfolio/schemes/$schemeCode?folioNumber=$folioNumber';

  /// Root route for the Returns Calculator tab (`SCR-07`).
  static const String calculator = '/calculator';
}

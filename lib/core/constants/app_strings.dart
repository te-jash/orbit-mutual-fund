/// Localization-ready centralized UI strings (`COM-06`).
///
/// Groups user-facing copy by screen so validation messages, disclaimers, and
/// empty states match the assessment specification verbatim.
abstract final class AppStrings {
  static const String appName = 'Orbit Mutual Fund';
  static const String appTagline = 'Personal Investment Tracker';

  // Login (SCR-01)
  static const String loginTitle = 'Welcome Back';
  static const String loginSubtitle = 'Sign in to track your Orbit Mutual Fund portfolio.';
  static const String usernameLabel = 'Username';
  static const String usernameHint = 'Enter your username';
  static const String passwordLabel = 'Password';
  static const String passwordHint = 'Enter your password';
  static const String loginButton = 'Sign In';
  static const String usernameEmptyError = 'Please enter your username';
  static const String usernameLengthError = 'Username must be 4–30 characters';
  static const String usernameFormatError =
      'Username can contain only letters, numbers, . and _';
  static const String passwordEmptyError = 'Please enter your password';
  static const String passwordLengthError =
      'Password must be at least 8 characters';
  static const String invalidCredentialsError = 'Invalid username or password';

  // Navigation (NAV-01)
  static const String navHome = 'Home';
  static const String navPortfolio = 'Portfolio';
  static const String navCalculator = 'Calculator';
  static const String exitAppTitle = 'Exit App?';
  static const String exitAppMessage =
      'Are you sure you want to close Orbit Mutual Fund?';

  // Home Dashboard (SCR-02)
  static const String portfolioSummaryTitle = 'Portfolio Summary';
  static const String viewPortfolio = 'View Portfolio';
  static const String quickActionsTitle = 'Quick Actions';
  static const String actionInvest = 'Invest';
  static const String actionRedeem = 'Redeem';
  static const String actionStartSip = 'Start SIP';
  static const String actionStatements = 'View Statements';
  static const String comingSoon = 'Coming soon';
  static const String assetAllocationTitle = 'Asset Allocation';
  static const String assetAllocationEmpty = 'No allocation data available yet.';
  static const String mySipsTitle = 'My SIPs';
  static const String noActiveSips = 'You have no active SIPs';
  static const String startSipCalculatorCta = 'Plan a SIP';
  static const String recentTransactionsTitle = 'Recent Transactions';
  static const String viewAll = 'View All';

  // Transactions (SCR-03, SCR-04)
  static const String transactionHistoryTitle = 'Transaction History';
  static const String transactionDetailsTitle = 'Transaction Details';
  static const String noTransactionsYet = 'No transactions yet';
  static const String endOfList = 'You have reached the end of the list';
  static const String awaitingAllotment = 'Awaiting allotment';
  static const String transactionNotFound =
      'We could not find this transaction. It may have been removed or the ID is invalid.';

  // Portfolio & Scheme Details (SCR-05, SCR-06)
  static const String portfolioTitle = 'Portfolio';
  static const String noInvestmentsYet = "You don't have any investments yet";
  static const String schemeDetailsTitle = 'Scheme Details';
  static const String schemeNotFound =
      'We could not find details for this scheme and folio.';

  // Calculator (SCR-07)
  static const String calculatorTitle = 'Returns Calculator';
  static const String sipMode = 'SIP';
  static const String lumpsumMode = 'Lumpsum';
  static const String calculatorDisclaimer =
      'Calculations are estimates for illustration only. Mutual fund returns are not guaranteed.';

  // Common States & Errors
  static const String retry = 'Retry';
  static const String offlineCacheBanner = 'Showing cached data (offline)';
  static const String genericError =
      'Something went wrong. Please try again.';
  static const String networkError =
      'No internet connection. Please check your network and try again.';
  static const String timeoutError =
      'The request timed out. Please try again.';
  static const String serverError =
      'Our servers are temporarily unavailable. Please try again shortly.';
  static const String parseError =
      'We received unexpected data from the server. Please try again.';
}

/// REST endpoint path constants used by repositories and [MockApiInterceptor].
abstract final class ApiEndpoints {
  /// Base URL for the Orbit Mutual Fund mock REST service.
  static const String baseUrl = 'https://mock.orbitmf.local/api/v1';

  /// Authenticates an investor and issues a session token.
  static const String login = '/auth/login';

  /// Returns Section 5.2 dashboard summary, performance series, and allocation.
  static const String dashboardSummary = '/dashboard/summary';

  /// Returns Section 5.3 portfolio summary metrics and holdings list.
  static const String portfolioHoldings = '/portfolio/holdings';

  /// Returns the endpoint path for Section 5.4 scheme details.
  static String schemeDetails(String schemeCode) => '/schemes/$schemeCode';

  /// Returns Section 5.5 paginated transaction history.
  static const String transactions = '/transactions';

  /// Returns the endpoint path for Section 5.6 transaction details.
  static String transactionDetails(String transactionId) =>
      '/transactions/$transactionId';

  /// Returns Section 5.7 active SIP summary and sorted mandates.
  static const String activeSips = '/sips/active';
}

/// Application-wide numeric thresholds, timeouts, and storage keys.
abstract final class AppConstants {
  static const int defaultPageSize = 10;
  static const int recentTransactionsLimit = 5;
  static const Duration apiTimeout = Duration(seconds: 15);
  static const Duration tokenValidity = Duration(hours: 24);
  static const int dueSoonDaysThreshold = 7;

  // Hive box & cache keys
  static const String secureKeyStorageName = 'orbit_mf_hive_aes_key_v1';
  static const String authTokenKey = 'orbit_mf_auth_token_v1';
  static const String authExpiryKey = 'orbit_mf_auth_expiry_v1';
  static const String authUsernameKey = 'orbit_mf_auth_user_v1';
  static const String encryptedCacheBox = 'orbit_mf_encrypted_cache_v1';

  static const String cacheDashboardSummary = 'cache_dashboard_summary';
  static const String cacheActiveSips = 'cache_active_sips';
  static const String cacheRecentTxns = 'cache_recent_txns';
  static const String cachePortfolioHoldings = 'cache_portfolio_holdings';
  static const String cacheTxnHistoryPrefix = 'cache_txn_history_';
  static const String cacheTxnDetailsPrefix = 'cache_txn_details_';
  static const String cacheSchemeDetailsPrefix = 'cache_scheme_details_';
}

import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/portfolio/domain/entities/portfolio_entities.dart';

/// Domain repository contract for mutual fund portfolio holdings (`5.3`).
abstract interface class PortfolioRepository {
  /// Fetches portfolio summary metrics and individual scheme holdings.
  Future<Result<PortfolioResponse>> getPortfolioHoldings();
}

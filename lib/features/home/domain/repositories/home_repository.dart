import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/home/domain/entities/home_entities.dart';

/// Domain repository contract supplying independent Home Dashboard sections.
abstract interface class HomeRepository {
  /// Fetches Section 5.2 portfolio summary, performance points, and allocation.
  Future<Result<DashboardSummary>> getDashboardSummary();

  /// Fetches Section 5.7 active SIP summary and sorted mandate list.
  Future<Result<ActiveSipsResponse>> getActiveSips();
}

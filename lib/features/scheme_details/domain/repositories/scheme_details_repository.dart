import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/scheme_details/domain/entities/scheme_details.dart';

/// Domain repository contract for mutual fund scheme details (`5.4`).
abstract interface class SchemeDetailsRepository {
  /// Fetches scheme metadata, holding snapshot, fund info, and optional SIP
  /// for the given [schemeCode] and [folioNumber].
  Future<Result<SchemeDetails>> getSchemeDetails({
    required String schemeCode,
    required String folioNumber,
  });
}

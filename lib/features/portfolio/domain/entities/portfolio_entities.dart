import 'package:equatable/equatable.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/features/home/domain/entities/home_entities.dart';

/// Single mutual fund scheme holding within an investor folio (`5.3`).
class HoldingItem extends Equatable {
  /// Creates a [HoldingItem].
  const HoldingItem({
    required this.schemeCode,
    required this.schemeName,
    required this.category,
    required this.subCategory,
    required this.folioNumber,
    required this.units,
    required this.currentNav,
    required this.navDate,
    required this.investedAmount,
    required this.currentValue,
    required this.returns,
    required this.absoluteReturnPercent,
    required this.hasActiveSip,
  });

  factory HoldingItem.fromJson(Map<String, dynamic> json) {
    return HoldingItem(
      schemeCode: JsonUtils.asString(json['schemeCode']),
      schemeName: JsonUtils.asString(json['schemeName']),
      category: JsonUtils.asString(json['category']),
      subCategory: JsonUtils.asString(json['subCategory']),
      folioNumber: JsonUtils.asString(json['folioNumber']),
      units: JsonUtils.asDouble(json['units']),
      currentNav: JsonUtils.asDouble(json['currentNav']),
      navDate: JsonUtils.asString(json['navDate']),
      investedAmount: JsonUtils.asDouble(json['investedAmount']),
      currentValue: JsonUtils.asDouble(json['currentValue']),
      returns: JsonUtils.asDouble(json['returns']),
      absoluteReturnPercent: JsonUtils.asDouble(json['absoluteReturnPercent']),
      hasActiveSip: JsonUtils.asBool(json['hasActiveSip']),
    );
  }

  final String schemeCode;
  final String schemeName;
  final String category;
  final String subCategory;
  final String folioNumber;
  final double units;
  final double currentNav;
  final String navDate;
  final double investedAmount;
  final double currentValue;
  final double returns;
  final double absoluteReturnPercent;
  final bool hasActiveSip;

  @override
  List<Object?> get props => <Object?>[
        schemeCode,
        schemeName,
        category,
        subCategory,
        folioNumber,
        units,
        currentNav,
        navDate,
        investedAmount,
        currentValue,
        returns,
        absoluteReturnPercent,
        hasActiveSip,
      ];
}

/// Model for Section 5.3 Portfolio Holdings response.
class PortfolioResponse extends Equatable {
  /// Creates a [PortfolioResponse].
  const PortfolioResponse({
    required this.asOnDate,
    required this.summary,
    required this.holdings,
  });

  factory PortfolioResponse.fromJson(Map<String, dynamic> json) {
    final rawHoldings = json['holdings'] is List
        ? json['holdings'] as List<dynamic>
        : const <dynamic>[];
    return PortfolioResponse(
      asOnDate: JsonUtils.asString(json['asOnDate']),
      summary: PortfolioSummaryMetrics.fromJson(
        JsonUtils.asMap(json['summary']),
      ),
      holdings: rawHoldings
          .map((item) => HoldingItem.fromJson(JsonUtils.asMap(item)))
          .toList(),
    );
  }

  final String asOnDate;
  final PortfolioSummaryMetrics summary;
  final List<HoldingItem> holdings;

  @override
  List<Object?> get props => <Object?>[asOnDate, summary, holdings];
}

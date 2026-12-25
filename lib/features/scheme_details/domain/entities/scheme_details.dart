import 'package:equatable/equatable.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';

/// Investor holding snapshot embedded inside Section 5.4 scheme details.
class SchemeHoldingSnapshot extends Equatable {
  /// Creates a [SchemeHoldingSnapshot].
  const SchemeHoldingSnapshot({
    required this.folioNumber,
    required this.units,
    required this.averageNav,
    required this.currentNav,
    required this.navDate,
    required this.investedAmount,
    required this.currentValue,
    required this.returns,
    required this.absoluteReturnPercent,
  });

  factory SchemeHoldingSnapshot.fromJson(Map<String, dynamic> json) {
    return SchemeHoldingSnapshot(
      folioNumber: JsonUtils.asString(json['folioNumber']),
      units: JsonUtils.asDouble(json['units']),
      averageNav: JsonUtils.asDouble(json['averageNav']),
      currentNav: JsonUtils.asDouble(json['currentNav']),
      navDate: JsonUtils.asString(json['navDate']),
      investedAmount: JsonUtils.asDouble(json['investedAmount']),
      currentValue: JsonUtils.asDouble(json['currentValue']),
      returns: JsonUtils.asDouble(json['returns']),
      absoluteReturnPercent: JsonUtils.asDouble(json['absoluteReturnPercent']),
    );
  }

  final String folioNumber;
  final double units;
  final double averageNav;
  final double currentNav;
  final String navDate;
  final double investedAmount;
  final double currentValue;
  final double returns;
  final double absoluteReturnPercent;

  @override
  List<Object?> get props => <Object?>[
        folioNumber,
        units,
        averageNav,
        currentNav,
        navDate,
        investedAmount,
        currentValue,
        returns,
        absoluteReturnPercent,
      ];
}

/// Static fund metadata displayed under Fund Information on `SCR-06`.
class FundInfo extends Equatable {
  /// Creates a [FundInfo] record.
  const FundInfo({
    required this.benchmark,
    required this.fundManager,
    required this.expenseRatioPercent,
    required this.exitLoad,
    required this.minSipAmount,
    required this.minLumpsumAmount,
  });

  factory FundInfo.fromJson(Map<String, dynamic> json) {
    return FundInfo(
      benchmark: JsonUtils.asString(json['benchmark']),
      fundManager: JsonUtils.asString(json['fundManager']),
      expenseRatioPercent: JsonUtils.asDouble(json['expenseRatioPercent']),
      exitLoad: JsonUtils.asString(json['exitLoad']),
      minSipAmount: JsonUtils.asDouble(json['minSipAmount']),
      minLumpsumAmount: JsonUtils.asDouble(json['minLumpsumAmount']),
    );
  }

  final String benchmark;
  final String fundManager;
  final double expenseRatioPercent;
  final String exitLoad;
  final double minSipAmount;
  final double minLumpsumAmount;

  @override
  List<Object?> get props => <Object?>[
        benchmark,
        fundManager,
        expenseRatioPercent,
        exitLoad,
        minSipAmount,
        minLumpsumAmount,
      ];
}

/// Active SIP summary linked to a scheme holding (`null` when none exists).
class SchemeActiveSip extends Equatable {
  /// Creates a [SchemeActiveSip].
  const SchemeActiveSip({
    required this.sipId,
    required this.amount,
    required this.frequency,
    required this.nextInstalmentDate,
  });

  factory SchemeActiveSip.fromJson(Map<String, dynamic> json) {
    return SchemeActiveSip(
      sipId: JsonUtils.asString(json['sipId']),
      amount: JsonUtils.asDouble(json['amount']),
      frequency: JsonUtils.asString(json['frequency']),
      nextInstalmentDate: JsonUtils.asString(json['nextInstalmentDate']),
    );
  }

  final String sipId;
  final double amount;
  final String frequency;
  final String nextInstalmentDate;

  @override
  List<Object?> get props => <Object?>[sipId, amount, frequency, nextInstalmentDate];
}

/// Historical daily NAV coordinate used by the `SCR-06` trend sparkline.
class NavHistoryPoint extends Equatable {
  /// Creates a [NavHistoryPoint].
  const NavHistoryPoint({required this.date, required this.nav});

  factory NavHistoryPoint.fromJson(Map<String, dynamic> json) {
    return NavHistoryPoint(
      date: JsonUtils.asString(json['date']),
      nav: JsonUtils.asDouble(json['nav']),
    );
  }

  final String date;
  final double nav;

  @override
  List<Object?> get props => <Object?>[date, nav];
}

/// Model for Section 5.4 Scheme Details API response.
class SchemeDetails extends Equatable {
  const SchemeDetails({
    required this.schemeCode,
    required this.schemeName,
    required this.category,
    required this.subCategory,
    required this.plan,
    required this.option,
    required this.riskLevel,
    required this.holding,
    required this.fundInfo,
    this.activeSip,
    required this.navHistory,
  });

  factory SchemeDetails.fromJson(Map<String, dynamic> json) {
    final rawNavHistory = json['navHistory'] is List
        ? json['navHistory'] as List<dynamic>
        : const <dynamic>[];
    final rawSip = json['activeSip'];

    return SchemeDetails(
      schemeCode: JsonUtils.asString(json['schemeCode']),
      schemeName: JsonUtils.asString(json['schemeName']),
      category: JsonUtils.asString(json['category']),
      subCategory: JsonUtils.asString(json['subCategory']),
      plan: JsonUtils.asString(json['plan']),
      option: JsonUtils.asString(json['option']),
      riskLevel: JsonUtils.asString(json['riskLevel']),
      holding: SchemeHoldingSnapshot.fromJson(JsonUtils.asMap(json['holding'])),
      fundInfo: FundInfo.fromJson(JsonUtils.asMap(json['fundInfo'])),
      activeSip: rawSip == null
          ? null
          : SchemeActiveSip.fromJson(JsonUtils.asMap(rawSip)),
      navHistory: rawNavHistory
          .map((item) => NavHistoryPoint.fromJson(JsonUtils.asMap(item)))
          .toList(),
    );
  }

  final String schemeCode;
  final String schemeName;
  final String category;
  final String subCategory;
  final String plan;
  final String option;
  final String riskLevel;
  final SchemeHoldingSnapshot holding;
  final FundInfo fundInfo;
  final SchemeActiveSip? activeSip;
  final List<NavHistoryPoint> navHistory;

  @override
  List<Object?> get props => <Object?>[
        schemeCode,
        schemeName,
        category,
        subCategory,
        plan,
        option,
        riskLevel,
        holding,
        fundInfo,
        activeSip,
        navHistory,
      ];
}

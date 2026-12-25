import 'package:equatable/equatable.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';

/// Basic investor profile returned with Section 5.2 portfolio summary.
class InvestorInfo extends Equatable {
  /// Creates an [InvestorInfo].
  const InvestorInfo({required this.investorId, required this.name});

  factory InvestorInfo.fromJson(Map<String, dynamic> json) {
    return InvestorInfo(
      investorId: JsonUtils.asString(json['investorId']),
      name: JsonUtils.asString(json['name'], fallback: 'Investor'),
    );
  }

  final String investorId;
  final String name;

  @override
  List<Object?> get props => <Object?>[investorId, name];
}

/// Aggregated portfolio KPIs shared by Home (`5.2`) and Portfolio (`5.3`).
class PortfolioSummaryMetrics extends Equatable {
  /// Creates a [PortfolioSummaryMetrics] snapshot.
  const PortfolioSummaryMetrics({
    required this.currentValue,
    required this.investedAmount,
    required this.returns,
    required this.absoluteReturnPercent,
    required this.schemeCount,
    required this.folioCount,
  });

  factory PortfolioSummaryMetrics.fromJson(Map<String, dynamic> json) {
    return PortfolioSummaryMetrics(
      currentValue: JsonUtils.asDouble(json['currentValue']),
      investedAmount: JsonUtils.asDouble(json['investedAmount']),
      returns: JsonUtils.asDouble(json['returns']),
      absoluteReturnPercent: JsonUtils.asDouble(json['absoluteReturnPercent']),
      schemeCount: JsonUtils.asInt(json['schemeCount']),
      folioCount: JsonUtils.asInt(json['folioCount']),
    );
  }

  final double currentValue;
  final double investedAmount;
  final double returns;
  final double absoluteReturnPercent;
  final int schemeCount;
  final int folioCount;

  @override
  List<Object?> get props => <Object?>[
        currentValue,
        investedAmount,
        returns,
        absoluteReturnPercent,
        schemeCount,
        folioCount,
      ];
}

/// Single date point for the two-series Home performance chart (`HOM-03`).
class PerformancePoint extends Equatable {
  /// Creates a [PerformancePoint].
  const PerformancePoint({
    required this.date,
    required this.investedAmount,
    required this.currentValue,
  });

  factory PerformancePoint.fromJson(Map<String, dynamic> json) {
    return PerformancePoint(
      date: JsonUtils.asString(json['date']),
      investedAmount: JsonUtils.asDouble(json['investedAmount']),
      currentValue: JsonUtils.asDouble(json['currentValue']),
    );
  }

  final String date;
  final double investedAmount;
  final double currentValue;

  @override
  List<Object?> get props => <Object?>[date, investedAmount, currentValue];
}

/// Asset class allocation slice plotted in the doughnut chart (`HOM-07`).
class AssetAllocationItem extends Equatable {
  /// Creates an [AssetAllocationItem].
  const AssetAllocationItem({
    required this.category,
    required this.label,
    required this.currentValue,
    required this.percentage,
  });

  factory AssetAllocationItem.fromJson(Map<String, dynamic> json) {
    return AssetAllocationItem(
      category: JsonUtils.asString(json['category']),
      label: JsonUtils.asString(json['label']),
      currentValue: JsonUtils.asDouble(json['currentValue']),
      percentage: JsonUtils.asDouble(json['percentage']),
    );
  }

  final String category;
  final String label;
  final double currentValue;
  final double percentage;

  @override
  List<Object?> get props =>
      <Object?>[category, label, currentValue, percentage];
}

/// Model for Section 5.2 Portfolio Summary API response.
class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.investor,
    required this.asOnDate,
    required this.portfolioSummary,
    required this.performancePeriod,
    required this.performancePoints,
    required this.assetAllocation,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final performance = JsonUtils.asMap(json['performance']);
    final rawPoints = performance['points'] is List
        ? performance['points'] as List<dynamic>
        : const <dynamic>[];
    final rawAllocation = json['assetAllocation'] is List
        ? json['assetAllocation'] as List<dynamic>
        : const <dynamic>[];

    return DashboardSummary(
      investor: InvestorInfo.fromJson(JsonUtils.asMap(json['investor'])),
      asOnDate: JsonUtils.asString(json['asOnDate']),
      portfolioSummary: PortfolioSummaryMetrics.fromJson(
        JsonUtils.asMap(json['portfolioSummary']),
      ),
      performancePeriod: JsonUtils.asString(performance['period'], fallback: '1Y'),
      performancePoints: rawPoints
          .map((item) => PerformancePoint.fromJson(JsonUtils.asMap(item)))
          .toList(),
      assetAllocation: rawAllocation
          .map((item) => AssetAllocationItem.fromJson(JsonUtils.asMap(item)))
          .toList(),
    );
  }

  final InvestorInfo investor;
  final String asOnDate;
  final PortfolioSummaryMetrics portfolioSummary;
  final String performancePeriod;
  final List<PerformancePoint> performancePoints;
  final List<AssetAllocationItem> assetAllocation;

  bool get isEmpty =>
      portfolioSummary.schemeCount == 0 &&
      portfolioSummary.currentValue == 0 &&
      portfolioSummary.investedAmount == 0;

  @override
  List<Object?> get props => <Object?>[
        investor,
        asOnDate,
        portfolioSummary,
        performancePeriod,
        performancePoints,
        assetAllocation,
      ];
}

/// Header totals for active SIP mandates (`5.7`).
class ActiveSipSummary extends Equatable {
  /// Creates an [ActiveSipSummary].
  const ActiveSipSummary({
    required this.activeSipCount,
    required this.totalMonthlyAmount,
  });

  factory ActiveSipSummary.fromJson(Map<String, dynamic> json) {
    return ActiveSipSummary(
      activeSipCount: JsonUtils.asInt(json['activeSipCount']),
      totalMonthlyAmount: JsonUtils.asDouble(json['totalMonthlyAmount']),
    );
  }

  final int activeSipCount;
  final double totalMonthlyAmount;

  @override
  List<Object?> get props => <Object?>[activeSipCount, totalMonthlyAmount];
}

/// Individual active SIP mandate displayed on Home (`HOM-09`, `HOM-11`).
class ActiveSipItem extends Equatable {
  /// Creates an [ActiveSipItem].
  const ActiveSipItem({
    required this.sipId,
    required this.schemeCode,
    required this.schemeName,
    required this.folioNumber,
    required this.amount,
    required this.frequency,
    required this.startDate,
    required this.endDate,
    required this.nextInstalmentDate,
    required this.instalmentsPaid,
    required this.totalInstalments,
    required this.status,
  });

  factory ActiveSipItem.fromJson(Map<String, dynamic> json) {
    return ActiveSipItem(
      sipId: JsonUtils.asString(json['sipId']),
      schemeCode: JsonUtils.asString(json['schemeCode']),
      schemeName: JsonUtils.asString(json['schemeName']),
      folioNumber: JsonUtils.asString(json['folioNumber']),
      amount: JsonUtils.asDouble(json['amount']),
      frequency: JsonUtils.asString(json['frequency']),
      startDate: JsonUtils.asString(json['startDate']),
      endDate: JsonUtils.asString(json['endDate']),
      nextInstalmentDate: JsonUtils.asString(json['nextInstalmentDate']),
      instalmentsPaid: JsonUtils.asInt(json['instalmentsPaid']),
      totalInstalments: JsonUtils.asInt(json['totalInstalments']),
      status: JsonUtils.asString(json['status']),
    );
  }

  final String sipId;
  final String schemeCode;
  final String schemeName;
  final String folioNumber;
  final double amount;
  final String frequency;
  final String startDate;
  final String endDate;
  final String nextInstalmentDate;
  final int instalmentsPaid;
  final int totalInstalments;
  final String status;

  @override
  List<Object?> get props => <Object?>[
        sipId,
        schemeCode,
        schemeName,
        folioNumber,
        amount,
        frequency,
        startDate,
        endDate,
        nextInstalmentDate,
        instalmentsPaid,
        totalInstalments,
        status,
      ];
}

/// Model for Section 5.7 Active SIPs API response.
class ActiveSipsResponse extends Equatable {
  const ActiveSipsResponse({
    required this.summary,
    required this.sips,
  });

  factory ActiveSipsResponse.fromJson(Map<String, dynamic> json) {
    final rawSips = json['sips'] is List
        ? json['sips'] as List<dynamic>
        : const <dynamic>[];
    return ActiveSipsResponse(
      summary: ActiveSipSummary.fromJson(JsonUtils.asMap(json['summary'])),
      sips: rawSips
          .map((item) => ActiveSipItem.fromJson(JsonUtils.asMap(item)))
          .toList(),
    );
  }

  final ActiveSipSummary summary;
  final List<ActiveSipItem> sips;

  @override
  List<Object?> get props => <Object?>[summary, sips];
}

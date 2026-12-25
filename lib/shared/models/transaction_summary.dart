import 'package:equatable/equatable.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';

/// Shared transaction summary model used by both Home Recent Transactions
/// and Transaction History pagination (Section 5.5).
class TransactionSummary extends Equatable {
  /// Creates a [TransactionSummary].
  const TransactionSummary({
    required this.transactionId,
    required this.schemeCode,
    required this.schemeName,
    required this.folioNumber,
    required this.transactionType,
    required this.transactionDate,
    required this.amount,
    required this.status,
  });

  /// Defensively parses a [TransactionSummary] from decoded JSON.
  factory TransactionSummary.fromJson(Map<String, dynamic> json) {
    return TransactionSummary(
      transactionId: JsonUtils.asString(json['transactionId']),
      schemeCode: JsonUtils.asString(json['schemeCode']),
      schemeName: JsonUtils.asString(json['schemeName']),
      folioNumber: JsonUtils.asString(json['folioNumber']),
      transactionType: JsonUtils.asString(json['transactionType']),
      transactionDate: JsonUtils.asString(json['transactionDate']),
      amount: JsonUtils.asDouble(json['amount']),
      status: JsonUtils.asString(json['status']),
    );
  }

  final String transactionId;
  final String schemeCode;
  final String schemeName;
  final String folioNumber;
  final String transactionType;
  final String transactionDate;
  final double amount;
  final String status;

  /// Serializes this summary back to a JSON map for caching or debugging.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'transactionId': transactionId,
        'schemeCode': schemeCode,
        'schemeName': schemeName,
        'folioNumber': folioNumber,
        'transactionType': transactionType,
        'transactionDate': transactionDate,
        'amount': amount,
        'status': status,
      };

  @override
  List<Object?> get props => <Object?>[
        transactionId,
        schemeCode,
        schemeName,
        folioNumber,
        transactionType,
        transactionDate,
        amount,
        status,
      ];
}

/// Paginated wrapper returned by the transaction history endpoint.
class PaginatedTransactions extends Equatable {
  /// Creates a [PaginatedTransactions] response slice.
  const PaginatedTransactions({
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.hasMore,
    required this.items,
  });

  /// Defensively parses a paginated transactions envelope from decoded JSON.
  factory PaginatedTransactions.fromJson(Map<String, dynamic> json) {
    final rawItems = JsonUtils.asList(json['items']);
    final items = rawItems
        .map((item) => TransactionSummary.fromJson(JsonUtils.asMap(item)))
        .toList();
    return PaginatedTransactions(
      page: JsonUtils.asInt(json['page'], fallback: 1),
      pageSize: JsonUtils.asInt(json['pageSize'], fallback: 10),
      totalCount: JsonUtils.asInt(json['totalCount'], fallback: items.length),
      hasMore: JsonUtils.asBool(json['hasMore']),
      items: items,
    );
  }

  final int page;
  final int pageSize;
  final int totalCount;
  final bool hasMore;
  final List<TransactionSummary> items;

  @override
  List<Object?> get props =>
      <Object?>[page, pageSize, totalCount, hasMore, items];
}

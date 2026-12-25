import 'package:equatable/equatable.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';

/// Itemized statutory and exit charges returned by Section 5.6.
class TransactionCharges extends Equatable {
  /// Creates a [TransactionCharges] breakdown.
  const TransactionCharges({
    required this.stampDuty,
    required this.stt,
    required this.exitLoad,
    required this.totalCharges,
  });

  factory TransactionCharges.fromJson(Map<String, dynamic> json) {
    return TransactionCharges(
      stampDuty: JsonUtils.asDouble(json['stampDuty']),
      stt: JsonUtils.asDouble(json['stt']),
      exitLoad: JsonUtils.asDouble(json['exitLoad']),
      totalCharges: JsonUtils.asDouble(json['totalCharges']),
    );
  }

  final double stampDuty;
  final double stt;
  final double exitLoad;
  final double totalCharges;

  @override
  List<Object?> get props => <Object?>[stampDuty, stt, exitLoad, totalCharges];
}

/// Single timestamped milestone in a transaction's lifecycle (`TXD-06`).
class StatusHistoryItem extends Equatable {
  /// Creates a [StatusHistoryItem].
  const StatusHistoryItem({
    required this.label,
    required this.timestamp,
  });

  factory StatusHistoryItem.fromJson(Map<String, dynamic> json) {
    return StatusHistoryItem(
      label: JsonUtils.asString(json['label']),
      timestamp: JsonUtils.asString(json['timestamp']),
    );
  }

  final String label;
  final String timestamp;

  @override
  List<Object?> get props => <Object?>[label, timestamp];
}

/// Complete transaction details model (Section 5.6).
///
/// Preserves nullable fields faithfully: PENDING/FAILED omit NAV, navDate, units;
/// non-SIP omit sipId and instalmentNumber; FAILED carries failureReason and netAmount = 0.
class TransactionDetails extends Equatable {
  const TransactionDetails({
    required this.transactionId,
    required this.schemeCode,
    required this.schemeName,
    required this.category,
    required this.folioNumber,
    required this.transactionType,
    this.sipId,
    this.instalmentNumber,
    required this.transactionDate,
    required this.status,
    required this.statusMessage,
    required this.amount,
    this.nav,
    this.navDate,
    this.units,
    required this.charges,
    required this.netAmount,
    required this.paymentMode,
    required this.bankName,
    required this.maskedAccountNumber,
    this.failureReason,
    required this.statusHistory,
  });

  factory TransactionDetails.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['statusHistory'] is List
        ? json['statusHistory'] as List<dynamic>
        : const <dynamic>[];
    return TransactionDetails(
      transactionId: JsonUtils.asString(json['transactionId']),
      schemeCode: JsonUtils.asString(json['schemeCode']),
      schemeName: JsonUtils.asString(json['schemeName']),
      category: JsonUtils.asString(json['category']),
      folioNumber: JsonUtils.asString(json['folioNumber']),
      transactionType: JsonUtils.asString(json['transactionType']),
      sipId: JsonUtils.asNullableString(json['sipId']),
      instalmentNumber: JsonUtils.asNullableInt(json['instalmentNumber']),
      transactionDate: JsonUtils.asString(json['transactionDate']),
      status: JsonUtils.asString(json['status']),
      statusMessage: JsonUtils.asString(json['statusMessage']),
      amount: JsonUtils.asDouble(json['amount']),
      nav: JsonUtils.asNullableDouble(json['nav']),
      navDate: JsonUtils.asNullableString(json['navDate']),
      units: JsonUtils.asNullableDouble(json['units']),
      charges: TransactionCharges.fromJson(JsonUtils.asMap(json['charges'])),
      netAmount: JsonUtils.asDouble(json['netAmount']),
      paymentMode: JsonUtils.asString(json['paymentMode']),
      bankName: JsonUtils.asString(json['bankName']),
      maskedAccountNumber: JsonUtils.asString(json['maskedAccountNumber']),
      failureReason: JsonUtils.asNullableString(json['failureReason']),
      statusHistory: rawHistory
          .map((item) => StatusHistoryItem.fromJson(JsonUtils.asMap(item)))
          .toList(),
    );
  }

  final String transactionId;
  final String schemeCode;
  final String schemeName;
  final String category;
  final String folioNumber;
  final String transactionType;
  final String? sipId;
  final int? instalmentNumber;
  final String transactionDate;
  final String status;
  final String statusMessage;
  final double amount;
  final double? nav;
  final String? navDate;
  final double? units;
  final TransactionCharges charges;
  final double netAmount;
  final String paymentMode;
  final String bankName;
  final String maskedAccountNumber;
  final String? failureReason;
  final List<StatusHistoryItem> statusHistory;

  bool get isPending => status.toUpperCase() == 'PENDING';
  bool get isFailed => status.toUpperCase() == 'FAILED';

  @override
  List<Object?> get props => <Object?>[
        transactionId,
        schemeCode,
        schemeName,
        category,
        folioNumber,
        transactionType,
        sipId,
        instalmentNumber,
        transactionDate,
        status,
        statusMessage,
        amount,
        nav,
        navDate,
        units,
        charges,
        netAmount,
        paymentMode,
        bankName,
        maskedAccountNumber,
        failureReason,
        statusHistory,
      ];
}

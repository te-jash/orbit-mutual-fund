import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/entities/transaction_details.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';

/// Domain repository contract for paginated transaction history and details.
abstract interface class TransactionsRepository {
  /// Fetches a paginated slice of transactions (`5.5`), newest first,
  /// optionally filtered by [typeFilter] and [statusFilter].
  Future<Result<PaginatedTransactions>> getTransactions({
    required int page,
    required int pageSize,
    String? typeFilter,
    String? statusFilter,
  });

  /// Fetches full transaction details (`5.6`) for [transactionId].
  Future<Result<TransactionDetails>> getTransactionDetails(String transactionId);
}

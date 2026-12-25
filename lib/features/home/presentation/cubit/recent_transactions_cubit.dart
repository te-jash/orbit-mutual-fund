import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/repositories/transactions_repository.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';

sealed class RecentTransactionsState extends Equatable {
  const RecentTransactionsState();

  @override
  List<Object?> get props => const <Object?>[];
}

final class RecentTransactionsInitial extends RecentTransactionsState {
  const RecentTransactionsInitial();
}

final class RecentTransactionsLoading extends RecentTransactionsState {
  const RecentTransactionsLoading();
}

final class RecentTransactionsLoaded extends RecentTransactionsState {
  const RecentTransactionsLoaded({
    required this.transactions,
    this.isFromCache = false,
  });

  final List<TransactionSummary> transactions;
  final bool isFromCache;

  @override
  List<Object?> get props => <Object?>[transactions, isFromCache];
}

final class RecentTransactionsEmpty extends RecentTransactionsState {
  const RecentTransactionsEmpty();
}

final class RecentTransactionsError extends RecentTransactionsState {
  const RecentTransactionsError(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

/// Loads the latest 5 transactions independently for Home Section E (`HOM-12`, `HOM-15`).
class RecentTransactionsCubit extends Cubit<RecentTransactionsState> {
  /// Creates a [RecentTransactionsCubit] backed by [_repository].
  RecentTransactionsCubit(this._repository)
      : super(const RecentTransactionsInitial());

  final TransactionsRepository _repository;
  bool _isFetching = false;

  /// Fetches page 1 limited to [AppConstants.recentTransactionsLimit] items.
  Future<void> load({bool forceRefresh = false}) async {
    if (_isFetching) {
      return;
    }
    if (!forceRefresh &&
        (state is RecentTransactionsLoaded ||
            state is RecentTransactionsEmpty)) {
      return;
    }

    _isFetching = true;
    emit(const RecentTransactionsLoading());

    final result = await _repository.getTransactions(
      page: 1,
      pageSize: AppConstants.recentTransactionsLimit,
    );
    _isFetching = false;

    if (isClosed) {
      return;
    }

    switch (result) {
      case Success<PaginatedTransactions>(:final data, :final isFromCache):
        if (data.items.isEmpty) {
          emit(const RecentTransactionsEmpty());
        } else {
          emit(
            RecentTransactionsLoaded(
              transactions: data.items,
              isFromCache: isFromCache,
            ),
          );
        }
      case Err<PaginatedTransactions>(:final failure):
        emit(RecentTransactionsError(failure.message));
    }
  }
}

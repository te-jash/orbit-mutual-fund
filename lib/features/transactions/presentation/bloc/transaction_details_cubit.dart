import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/entities/transaction_details.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/repositories/transactions_repository.dart';

sealed class TransactionDetailsState extends Equatable {
  const TransactionDetailsState();

  @override
  List<Object?> get props => const <Object?>[];
}

final class TransactionDetailsLoading extends TransactionDetailsState {
  const TransactionDetailsLoading();
}

final class TransactionDetailsLoaded extends TransactionDetailsState {
  const TransactionDetailsLoaded({
    required this.details,
    this.isFromCache = false,
  });

  final TransactionDetails details;
  final bool isFromCache;

  @override
  List<Object?> get props => <Object?>[details, isFromCache];
}

final class TransactionDetailsNotFound extends TransactionDetailsState {
  const TransactionDetailsNotFound(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

final class TransactionDetailsError extends TransactionDetailsState {
  const TransactionDetailsError(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

/// Fetches detailed transaction records (`5.6`) for `SCR-04`.
class TransactionDetailsCubit extends Cubit<TransactionDetailsState> {
  /// Creates a [TransactionDetailsCubit] backed by [_repository].
  TransactionDetailsCubit(this._repository)
      : super(const TransactionDetailsLoading());

  final TransactionsRepository _repository;

  /// Requests full details for [transactionId], mapping HTTP 404 to
  /// [TransactionDetailsNotFound] (`TXD-05`).
  Future<void> load(String transactionId) async {
    emit(const TransactionDetailsLoading());
    final result = await _repository.getTransactionDetails(transactionId);

    if (isClosed) {
      return;
    }

    switch (result) {
      case Success<TransactionDetails>(:final data, :final isFromCache):
        emit(
          TransactionDetailsLoaded(details: data, isFromCache: isFromCache),
        );
      case Err<TransactionDetails>(:final failure):
        if (failure is NotFoundFailure) {
          emit(TransactionDetailsNotFound(failure.message));
        } else {
          emit(TransactionDetailsError(failure.message));
        }
    }
  }
}

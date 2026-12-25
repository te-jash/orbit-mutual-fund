import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/repositories/transactions_repository.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------
sealed class TransactionHistoryEvent extends Equatable {
  const TransactionHistoryEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class TransactionHistoryRequested extends TransactionHistoryEvent {
  const TransactionHistoryRequested();
}

final class TransactionNextPageRequested extends TransactionHistoryEvent {
  const TransactionNextPageRequested();
}

final class TransactionHistoryRefreshed extends TransactionHistoryEvent {
  const TransactionHistoryRefreshed();
}

final class TransactionPaginationRetried extends TransactionHistoryEvent {
  const TransactionPaginationRetried();
}

final class TransactionFilterChanged extends TransactionHistoryEvent {
  const TransactionFilterChanged({
    this.typeFilter,
    this.statusFilter,
    this.updateType = false,
    this.updateStatus = false,
  });

  final String? typeFilter;
  final String? statusFilter;
  final bool updateType;
  final bool updateStatus;

  @override
  List<Object?> get props =>
      <Object?>[typeFilter, statusFilter, updateType, updateStatus];
}

// ---------------------------------------------------------------------------
// States
// ---------------------------------------------------------------------------
sealed class TransactionHistoryState extends Equatable {
  const TransactionHistoryState({
    this.typeFilter,
    this.statusFilter,
  });

  final String? typeFilter;
  final String? statusFilter;

  @override
  List<Object?> get props => <Object?>[typeFilter, statusFilter];
}

final class TransactionHistoryInitial extends TransactionHistoryState {
  const TransactionHistoryInitial();
}

final class TransactionHistoryLoading extends TransactionHistoryState {
  const TransactionHistoryLoading({super.typeFilter, super.statusFilter});
}

final class TransactionHistoryLoaded extends TransactionHistoryState {
  const TransactionHistoryLoaded({
    required this.items,
    required this.currentPage,
    required this.hasMore,
    this.isFromCache = false,
    super.typeFilter,
    super.statusFilter,
  });

  final List<TransactionSummary> items;
  final int currentPage;
  final bool hasMore;
  final bool isFromCache;

  @override
  List<Object?> get props => <Object?>[
        items,
        currentPage,
        hasMore,
        isFromCache,
        typeFilter,
        statusFilter,
      ];
}

final class TransactionHistoryLoadingMore extends TransactionHistoryState {
  const TransactionHistoryLoadingMore({
    required this.items,
    required this.currentPage,
    required this.hasMore,
    this.isFromCache = false,
    super.typeFilter,
    super.statusFilter,
  });

  final List<TransactionSummary> items;
  final int currentPage;
  final bool hasMore;
  final bool isFromCache;

  @override
  List<Object?> get props => <Object?>[
        items,
        currentPage,
        hasMore,
        isFromCache,
        typeFilter,
        statusFilter,
      ];
}

final class TransactionHistoryPaginationError extends TransactionHistoryState {
  const TransactionHistoryPaginationError({
    required this.items,
    required this.currentPage,
    required this.hasMore,
    required this.errorMessage,
    this.isFromCache = false,
    super.typeFilter,
    super.statusFilter,
  });

  final List<TransactionSummary> items;
  final int currentPage;
  final bool hasMore;
  final String errorMessage;
  final bool isFromCache;

  @override
  List<Object?> get props => <Object?>[
        items,
        currentPage,
        hasMore,
        errorMessage,
        isFromCache,
        typeFilter,
        statusFilter,
      ];
}

final class TransactionHistoryEmpty extends TransactionHistoryState {
  const TransactionHistoryEmpty({super.typeFilter, super.statusFilter});
}

final class TransactionHistoryError extends TransactionHistoryState {
  const TransactionHistoryError({
    required this.message,
    super.typeFilter,
    super.statusFilter,
  });

  final String message;

  @override
  List<Object?> get props => <Object?>[message, typeFilter, statusFilter];
}

// ---------------------------------------------------------------------------
// BLoC
// ---------------------------------------------------------------------------
/// Event-driven BLoC managing infinite-scroll transaction history (`SCR-03`).
///
/// Uses `droppable()` for next-page events to guarantee duplicate page requests
/// cannot overlap (`TXN-02`), and `restartable()` for refresh/filter events so
/// stale responses are discarded cleanly.
class TransactionHistoryBloc
    extends Bloc<TransactionHistoryEvent, TransactionHistoryState> {
  /// Creates a [TransactionHistoryBloc] backed by [_repository].
  TransactionHistoryBloc(this._repository)
      : super(const TransactionHistoryInitial()) {
    on<TransactionHistoryRequested>(
      _onRequested,
      transformer: restartable(),
    );
    on<TransactionHistoryRefreshed>(
      _onRefreshed,
      transformer: restartable(),
    );
    on<TransactionFilterChanged>(
      _onFilterChanged,
      transformer: restartable(),
    );
    // droppable() guarantees duplicate page requests are impossible (TXN-02).
    on<TransactionNextPageRequested>(
      _onNextPage,
      transformer: droppable(),
    );
    on<TransactionPaginationRetried>(
      _onNextPage,
      transformer: droppable(),
    );
  }

  final TransactionsRepository _repository;
  final Set<int> _inFlightPages = <int>{};

  Future<void> _onRequested(
    TransactionHistoryRequested event,
    Emitter<TransactionHistoryState> emit,
  ) async {
    await _loadFirstPage(
      emit,
      typeFilter: state.typeFilter,
      statusFilter: state.statusFilter,
    );
  }

  Future<void> _onRefreshed(
    TransactionHistoryRefreshed event,
    Emitter<TransactionHistoryState> emit,
  ) async {
    await _loadFirstPage(
      emit,
      typeFilter: state.typeFilter,
      statusFilter: state.statusFilter,
    );
  }

  Future<void> _onFilterChanged(
    TransactionFilterChanged event,
    Emitter<TransactionHistoryState> emit,
  ) async {
    final nextType = event.updateType ? event.typeFilter : state.typeFilter;
    final nextStatus =
        event.updateStatus ? event.statusFilter : state.statusFilter;
    await _loadFirstPage(
      emit,
      typeFilter: nextType,
      statusFilter: nextStatus,
    );
  }

  Future<void> _loadFirstPage(
    Emitter<TransactionHistoryState> emit, {
    String? typeFilter,
    String? statusFilter,
  }) async {
    _inFlightPages.clear();
    emit(
      TransactionHistoryLoading(
        typeFilter: typeFilter,
        statusFilter: statusFilter,
      ),
    );

    final result = await _repository.getTransactions(
      page: 1,
      pageSize: AppConstants.defaultPageSize,
      typeFilter: typeFilter,
      statusFilter: statusFilter,
    );

    switch (result) {
      case Success<PaginatedTransactions>(:final data, :final isFromCache):
        if (data.items.isEmpty) {
          emit(
            TransactionHistoryEmpty(
              typeFilter: typeFilter,
              statusFilter: statusFilter,
            ),
          );
        } else {
          emit(
            TransactionHistoryLoaded(
              items: data.items,
              currentPage: data.page,
              hasMore: data.hasMore,
              isFromCache: isFromCache,
              typeFilter: typeFilter,
              statusFilter: statusFilter,
            ),
          );
        }
      case Err<PaginatedTransactions>(:final failure):
        emit(
          TransactionHistoryError(
            message: failure.message,
            typeFilter: typeFilter,
            statusFilter: statusFilter,
          ),
        );
    }
  }

  Future<void> _onNextPage(
    TransactionHistoryEvent event,
    Emitter<TransactionHistoryState> emit,
  ) async {
    final current = state;
    final List<TransactionSummary> existing;
    final int currentPage;
    final bool hasMore;
    final bool isFromCache;

    if (current is TransactionHistoryLoaded) {
      existing = current.items;
      currentPage = current.currentPage;
      hasMore = current.hasMore;
      isFromCache = current.isFromCache;
    } else if (current is TransactionHistoryPaginationError) {
      existing = current.items;
      currentPage = current.currentPage;
      hasMore = current.hasMore;
      isFromCache = current.isFromCache;
    } else {
      return;
    }

    if (!hasMore) {
      return;
    }

    final nextPage = currentPage + 1;
    if (_inFlightPages.contains(nextPage)) {
      return;
    }
    _inFlightPages.add(nextPage);

    emit(
      TransactionHistoryLoadingMore(
        items: existing,
        currentPage: currentPage,
        hasMore: hasMore,
        isFromCache: isFromCache,
        typeFilter: current.typeFilter,
        statusFilter: current.statusFilter,
      ),
    );

    final result = await _repository.getTransactions(
      page: nextPage,
      pageSize: AppConstants.defaultPageSize,
      typeFilter: current.typeFilter,
      statusFilter: current.statusFilter,
    );
    _inFlightPages.remove(nextPage);

    switch (result) {
      case Success<PaginatedTransactions>(
          :final data,
          isFromCache: final nextCached,
        ):
        final merged = <TransactionSummary>[...existing, ...data.items];
        emit(
          TransactionHistoryLoaded(
            items: merged,
            currentPage: data.page,
            hasMore: data.hasMore,
            isFromCache: isFromCache || nextCached,
            typeFilter: current.typeFilter,
            statusFilter: current.statusFilter,
          ),
        );
      case Err<PaginatedTransactions>(:final failure):
        // TXN-03: Preserve already-loaded rows and emit inline retry error.
        emit(
          TransactionHistoryPaginationError(
            items: existing,
            currentPage: currentPage,
            hasMore: true,
            errorMessage: failure.message,
            isFromCache: isFromCache,
            typeFilter: current.typeFilter,
            statusFilter: current.statusFilter,
          ),
        );
    }
  }
}

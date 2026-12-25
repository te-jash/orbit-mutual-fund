import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/home/domain/entities/home_entities.dart';
import 'package:orbit_mutual_fund/features/home/domain/repositories/home_repository.dart';

sealed class PortfolioSummaryState extends Equatable {
  const PortfolioSummaryState();

  @override
  List<Object?> get props => const <Object?>[];
}

final class PortfolioSummaryInitial extends PortfolioSummaryState {
  const PortfolioSummaryInitial();
}

final class PortfolioSummaryLoading extends PortfolioSummaryState {
  const PortfolioSummaryLoading();
}

final class PortfolioSummaryLoaded extends PortfolioSummaryState {
  const PortfolioSummaryLoaded({
    required this.summary,
    this.isFromCache = false,
    this.cachedAt,
    this.isPrivacyMasked = false,
  });

  final DashboardSummary summary;
  final bool isFromCache;
  final DateTime? cachedAt;
  final bool isPrivacyMasked;

  PortfolioSummaryLoaded copyWith({bool? isPrivacyMasked}) {
    return PortfolioSummaryLoaded(
      summary: summary,
      isFromCache: isFromCache,
      cachedAt: cachedAt,
      isPrivacyMasked: isPrivacyMasked ?? this.isPrivacyMasked,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[summary, isFromCache, cachedAt, isPrivacyMasked];
}

final class PortfolioSummaryEmpty extends PortfolioSummaryState {
  const PortfolioSummaryEmpty({required this.investorName});

  final String investorName;

  @override
  List<Object?> get props => <Object?>[investorName];
}

final class PortfolioSummaryError extends PortfolioSummaryState {
  const PortfolioSummaryError(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

/// Loads and caches Home Dashboard Sections A and C independently (`HOM-15`).
class PortfolioSummaryCubit extends Cubit<PortfolioSummaryState> {
  /// Creates a [PortfolioSummaryCubit] backed by [_repository].
  PortfolioSummaryCubit(this._repository)
      : super(const PortfolioSummaryInitial());

  final HomeRepository _repository;
  bool _isFetching = false;

  /// Fetches portfolio summary data, skipping redundant calls unless
  /// [forceRefresh] is `true` (preserving tab-switch state per `NAV-03`).
  Future<void> load({bool forceRefresh = false}) async {
    if (_isFetching) {
      return;
    }
    if (!forceRefresh &&
        (state is PortfolioSummaryLoaded || state is PortfolioSummaryEmpty)) {
      return;
    }

    _isFetching = true;
    final previousMasked = state is PortfolioSummaryLoaded
        ? (state as PortfolioSummaryLoaded).isPrivacyMasked
        : false;
    emit(const PortfolioSummaryLoading());

    final result = await _repository.getDashboardSummary();
    _isFetching = false;

    if (isClosed) {
      return;
    }

    switch (result) {
      case Success<DashboardSummary>(:final data, :final isFromCache, :final cachedAt):
        if (data.isEmpty) {
          emit(PortfolioSummaryEmpty(investorName: data.investor.name));
        } else {
          emit(
            PortfolioSummaryLoaded(
              summary: data,
              isFromCache: isFromCache,
              cachedAt: cachedAt,
              isPrivacyMasked: previousMasked,
            ),
          );
        }
      case Err<DashboardSummary>(:final failure):
        emit(PortfolioSummaryError(failure.message));
    }
  }

  void togglePrivacyMask() {
    final current = state;
    if (current is PortfolioSummaryLoaded) {
      emit(current.copyWith(isPrivacyMasked: !current.isPrivacyMasked));
    }
  }
}

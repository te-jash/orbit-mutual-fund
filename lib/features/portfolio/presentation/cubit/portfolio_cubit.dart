import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/portfolio/domain/entities/portfolio_entities.dart';
import 'package:orbit_mutual_fund/features/portfolio/domain/repositories/portfolio_repository.dart';

enum PortfolioSortOption {
  currentValueDesc('Current Value'),
  returnsPercentDesc('Returns %'),
  schemeNameAsc('Scheme Name');

  const PortfolioSortOption(this.label);
  final String label;
}

sealed class PortfolioState extends Equatable {
  const PortfolioState();

  @override
  List<Object?> get props => const <Object?>[];
}

final class PortfolioInitial extends PortfolioState {
  const PortfolioInitial();
}

final class PortfolioLoading extends PortfolioState {
  const PortfolioLoading();
}

final class PortfolioEmpty extends PortfolioState {
  const PortfolioEmpty();
}

final class PortfolioError extends PortfolioState {
  const PortfolioError(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

final class PortfolioLoaded extends PortfolioState {
  const PortfolioLoaded({
    required this.portfolio,
    this.isFromCache = false,
    this.sortOption = PortfolioSortOption.currentValueDesc,
    this.categoryFilter = 'ALL',
  });

  final PortfolioResponse portfolio;
  final bool isFromCache;
  final PortfolioSortOption sortOption;
  final String categoryFilter;

  List<HoldingItem> get visibleHoldings {
    var list = List<HoldingItem>.from(portfolio.holdings);
    if (categoryFilter != 'ALL') {
      list = list
          .where((item) => item.category.toUpperCase() == categoryFilter)
          .toList();
    }
    switch (sortOption) {
      case PortfolioSortOption.currentValueDesc:
        list.sort((a, b) => b.currentValue.compareTo(a.currentValue));
      case PortfolioSortOption.returnsPercentDesc:
        list.sort(
          (a, b) => b.absoluteReturnPercent.compareTo(a.absoluteReturnPercent),
        );
      case PortfolioSortOption.schemeNameAsc:
        list.sort(
          (a, b) =>
              a.schemeName.toLowerCase().compareTo(b.schemeName.toLowerCase()),
        );
    }
    return list;
  }

  List<String> get availableCategories {
    final cats = portfolio.holdings
        .map((h) => h.category.toUpperCase())
        .toSet()
        .toList()
      ..sort();
    return <String>['ALL', ...cats];
  }

  PortfolioLoaded copyWith({
    PortfolioSortOption? sortOption,
    String? categoryFilter,
  }) {
    return PortfolioLoaded(
      portfolio: portfolio,
      isFromCache: isFromCache,
      sortOption: sortOption ?? this.sortOption,
      categoryFilter: categoryFilter ?? this.categoryFilter,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[portfolio, isFromCache, sortOption, categoryFilter];
}

/// Manages Portfolio tab state (`SCR-05`) and client-side sort/filter (`POR-05`).
class PortfolioCubit extends Cubit<PortfolioState> {
  /// Creates a [PortfolioCubit] backed by [_repository].
  PortfolioCubit(this._repository) : super(const PortfolioInitial());

  final PortfolioRepository _repository;
  bool _isFetching = false;

  /// Fetches portfolio holdings (`5.3`), skipping redundant calls on tab
  /// switches unless [forceRefresh] is `true`.
  Future<void> load({bool forceRefresh = false}) async {
    if (_isFetching) {
      return;
    }
    if (!forceRefresh &&
        (state is PortfolioLoaded || state is PortfolioEmpty)) {
      return;
    }

    _isFetching = true;
    emit(const PortfolioLoading());

    final result = await _repository.getPortfolioHoldings();
    _isFetching = false;

    if (isClosed) {
      return;
    }

    switch (result) {
      case Success<PortfolioResponse>(:final data, :final isFromCache):
        if (data.holdings.isEmpty) {
          emit(const PortfolioEmpty());
        } else {
          emit(PortfolioLoaded(portfolio: data, isFromCache: isFromCache));
        }
      case Err<PortfolioResponse>(:final failure):
        emit(PortfolioError(failure.message));
    }
  }

  void setSortOption(PortfolioSortOption option) {
    final current = state;
    if (current is PortfolioLoaded) {
      emit(current.copyWith(sortOption: option));
    }
  }

  void setCategoryFilter(String category) {
    final current = state;
    if (current is PortfolioLoaded) {
      emit(current.copyWith(categoryFilter: category));
    }
  }
}

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/home/domain/entities/home_entities.dart';
import 'package:orbit_mutual_fund/features/home/domain/repositories/home_repository.dart';

sealed class ActiveSipsState extends Equatable {
  const ActiveSipsState();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ActiveSipsInitial extends ActiveSipsState {
  const ActiveSipsInitial();
}

final class ActiveSipsLoading extends ActiveSipsState {
  const ActiveSipsLoading();
}

final class ActiveSipsLoaded extends ActiveSipsState {
  const ActiveSipsLoaded({
    required this.response,
    this.isFromCache = false,
  });

  final ActiveSipsResponse response;
  final bool isFromCache;

  @override
  List<Object?> get props => <Object?>[response, isFromCache];
}

final class ActiveSipsEmpty extends ActiveSipsState {
  const ActiveSipsEmpty();
}

final class ActiveSipsError extends ActiveSipsState {
  const ActiveSipsError(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

/// Loads Home Dashboard Section D (Active SIPs) independently (`HOM-09`, `HOM-15`).
class ActiveSipsCubit extends Cubit<ActiveSipsState> {
  /// Creates an [ActiveSipsCubit] backed by [_repository].
  ActiveSipsCubit(this._repository) : super(const ActiveSipsInitial());

  final HomeRepository _repository;
  bool _isFetching = false;

  /// Fetches active SIP mandates, preventing duplicate requests and skipping
  /// unnecessary refetches on tab switches unless [forceRefresh] is `true`.
  Future<void> load({bool forceRefresh = false}) async {
    if (_isFetching) {
      return;
    }
    if (!forceRefresh &&
        (state is ActiveSipsLoaded || state is ActiveSipsEmpty)) {
      return;
    }

    _isFetching = true;
    emit(const ActiveSipsLoading());

    final result = await _repository.getActiveSips();
    _isFetching = false;

    if (isClosed) {
      return;
    }

    switch (result) {
      case Success<ActiveSipsResponse>(:final data, :final isFromCache):
        if (data.sips.isEmpty) {
          emit(const ActiveSipsEmpty());
        } else {
          emit(ActiveSipsLoaded(response: data, isFromCache: isFromCache));
        }
      case Err<ActiveSipsResponse>(:final failure):
        emit(ActiveSipsError(failure.message));
    }
  }
}

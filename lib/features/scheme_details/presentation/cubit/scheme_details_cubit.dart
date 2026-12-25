import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/scheme_details/domain/entities/scheme_details.dart';
import 'package:orbit_mutual_fund/features/scheme_details/domain/repositories/scheme_details_repository.dart';

sealed class SchemeDetailsState extends Equatable {
  const SchemeDetailsState();

  @override
  List<Object?> get props => const <Object?>[];
}

final class SchemeDetailsLoading extends SchemeDetailsState {
  const SchemeDetailsLoading();
}

final class SchemeDetailsLoaded extends SchemeDetailsState {
  const SchemeDetailsLoaded({
    required this.details,
    this.isFromCache = false,
  });

  final SchemeDetails details;
  final bool isFromCache;

  @override
  List<Object?> get props => <Object?>[details, isFromCache];
}

final class SchemeDetailsNotFound extends SchemeDetailsState {
  const SchemeDetailsNotFound(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

final class SchemeDetailsError extends SchemeDetailsState {
  const SchemeDetailsError(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

/// Fetches scheme details (`5.4`) and handles missing holdings for `SCR-06`.
class SchemeDetailsCubit extends Cubit<SchemeDetailsState> {
  /// Creates a [SchemeDetailsCubit] backed by [_repository].
  SchemeDetailsCubit(this._repository) : super(const SchemeDetailsLoading());

  final SchemeDetailsRepository _repository;

  /// Requests details for [schemeCode] under [folioNumber], emitting
  /// [SchemeDetailsNotFound] on HTTP 404 (`SCH-04`).
  Future<void> load({
    required String schemeCode,
    required String folioNumber,
  }) async {
    emit(const SchemeDetailsLoading());
    final result = await _repository.getSchemeDetails(
      schemeCode: schemeCode,
      folioNumber: folioNumber,
    );

    if (isClosed) {
      return;
    }

    switch (result) {
      case Success<SchemeDetails>(:final data, :final isFromCache):
        emit(SchemeDetailsLoaded(details: data, isFromCache: isFromCache));
      case Err<SchemeDetails>(:final failure):
        if (failure is NotFoundFailure) {
          emit(SchemeDetailsNotFound(failure.message));
        } else {
          emit(SchemeDetailsError(failure.message));
        }
    }
  }
}

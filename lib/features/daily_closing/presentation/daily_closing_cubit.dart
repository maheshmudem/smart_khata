import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';

final class DailyClosingState extends Equatable {
  const DailyClosingState({
    this.overview = const Loading(),
    this.denominations = DenominationBreakdown.empty,
    this.note = '',
    this.saveStatus = SubmitStatus.idle,
    this.lastSaved,
    this.failure,
    this.seededFromLatest = false,
  });

  final LoadState<DailyClosingOverview> overview;
  final DenominationBreakdown denominations;
  final String note;
  final SubmitStatus saveStatus;
  final DailyClosingRecord? lastSaved;
  final Failure? failure;
  final bool seededFromLatest;

  Money get countedCash => denominations.total;

  Money get expectedCash => overview.valueOrNull?.expectedCash ?? Money.zero;

  /// `countedCash - expectedCash`: 0 = exact match, >0 = excess, <0 = short.
  Money get variance => countedCash - expectedCash;

  DailyClosingState copyWith({
    LoadState<DailyClosingOverview>? overview,
    DenominationBreakdown? denominations,
    String? note,
    SubmitStatus? saveStatus,
    DailyClosingRecord? lastSaved,
    Failure? failure,
    bool clearFailure = false,
    bool? seededFromLatest,
  }) => DailyClosingState(
    overview: overview ?? this.overview,
    denominations: denominations ?? this.denominations,
    note: note ?? this.note,
    saveStatus: saveStatus ?? this.saveStatus,
    lastSaved: lastSaved ?? this.lastSaved,
    failure: clearFailure ? null : (failure ?? this.failure),
    seededFromLatest: seededFromLatest ?? this.seededFromLatest,
  );

  @override
  List<Object?> get props => [
    overview,
    denominations,
    note,
    saveStatus,
    lastSaved,
    failure,
    seededFromLatest,
  ];
}

/// Manages the interactive Indian currency denomination counter and immutable
/// revision saves for Daily Cash Closing (SK-0701..0704).
class DailyClosingCubit extends Cubit<DailyClosingState> {
  DailyClosingCubit({
    required this._repository,
    required this._saveClosing,
  }) : super(const DailyClosingState()) {
    _subscribe();
  }

  final DailyClosingRepository _repository;
  final SaveDailyClosing _saveClosing;
  StreamSubscription<Result<DailyClosingOverview>>? _sub;

  void _subscribe() {
    unawaited(_sub?.cancel());
    _sub = _repository.watchOverview().listen((result) {
      final loaded = LoadState.from(result);
      final latest = loaded.valueOrNull?.latestToday;
      if (!state.seededFromLatest && latest != null) {
        emit(
          state.copyWith(
            overview: loaded,
            denominations: latest.denominations,
            note: latest.note ?? '',
            seededFromLatest: true,
          ),
        );
      } else {
        emit(state.copyWith(overview: loaded, seededFromLatest: true));
      }
    });
  }

  void retry() {
    emit(state.copyWith(overview: const Loading()));
    _subscribe();
  }

  void setCount(int rupee, int count) {
    emit(
      state.copyWith(
        denominations: state.denominations.withCount(rupee, count),
        saveStatus: SubmitStatus.idle,
        clearFailure: true,
      ),
    );
  }

  void increment(int rupee) =>
      setCount(rupee, state.denominations.countOf(rupee) + 1);

  void decrement(int rupee) =>
      setCount(rupee, state.denominations.countOf(rupee) - 1);

  /// Steps [rupee] by [delta] (e.g. `+5` / `-5` on long-press), clamped >= 0.
  void adjustBy(int rupee, int delta) =>
      setCount(rupee, state.denominations.countOf(rupee) + delta);

  /// Pre-fills the denomination counter with the minimal Indian note breakdown
  /// matching [DailyClosingState.expectedCash] (UI helper only; Invariant 12).
  void fillExpected() {
    if (!state.expectedCash.isPositive) return;
    emit(
      state.copyWith(
        denominations: DenominationBreakdown.forAmount(state.expectedCash),
        saveStatus: SubmitStatus.idle,
        clearFailure: true,
      ),
    );
  }

  void clearCounts() {
    emit(
      state.copyWith(
        denominations: DenominationBreakdown.empty,
        saveStatus: SubmitStatus.idle,
        clearFailure: true,
      ),
    );
  }

  void setNote(String note) {
    emit(
      state.copyWith(
        note: note,
        saveStatus: SubmitStatus.idle,
        clearFailure: true,
      ),
    );
  }

  Future<void> save() async {
    if (state.saveStatus == SubmitStatus.submitting) return;
    emit(
      state.copyWith(saveStatus: SubmitStatus.submitting, clearFailure: true),
    );
    final result = await _saveClosing(
      SaveDailyClosingCommand(
        denominations: state.denominations,
        note: state.note,
      ),
    );
    switch (result) {
      case Ok(value: final record):
        emit(
          state.copyWith(saveStatus: SubmitStatus.success, lastSaved: record),
        );
      case Err(:final failure):
        emit(
          state.copyWith(saveStatus: SubmitStatus.failure, failure: failure),
        );
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}

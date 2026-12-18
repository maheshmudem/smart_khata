import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';

final class CashBookState extends Equatable {
  const CashBookState({
    this.accountId,
    this.period = CashBookPeriod.last30Days,
    this.snapshot = const Loading(),
  });

  final String? accountId;
  final CashBookPeriod period;
  final LoadState<CashBookSnapshot> snapshot;

  CashBookState copyWith({
    String? accountId,
    CashBookPeriod? period,
    LoadState<CashBookSnapshot>? snapshot,
  }) => CashBookState(
    accountId: accountId ?? this.accountId,
    period: period ?? this.period,
    snapshot: snapshot ?? this.snapshot,
  );

  @override
  List<Object?> get props => [accountId, period, snapshot];
}

class CashBookCubit extends Cubit<CashBookState> {
  CashBookCubit(this._cashBook) : super(const CashBookState()) {
    _subscribe();
  }

  final CashBookRepository _cashBook;
  StreamSubscription<Result<CashBookSnapshot>>? _sub;

  void _subscribe() {
    unawaited(_sub?.cancel());
    _sub = _cashBook
        .watchCashBook(accountId: state.accountId, period: state.period)
        .listen(
          (result) => emit(state.copyWith(snapshot: LoadState.from(result))),
        );
  }

  void selectAccount(String accountId) {
    if (accountId == state.accountId) return;
    emit(state.copyWith(accountId: accountId));
    _subscribe();
  }

  void selectPeriod(CashBookPeriod period) {
    if (period == state.period) return;
    emit(state.copyWith(period: period));
    _subscribe();
  }

  void retry() {
    emit(state.copyWith(snapshot: const Loading()));
    _subscribe();
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}

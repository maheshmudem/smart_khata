import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/features/reports/domain/reports.dart';

enum ReportsTab { overview, outstanding, aging, expenses }

ReportsTab reportsTabFromCode(String? code) => switch (code) {
  'outstanding' => ReportsTab.outstanding,
  'aging' => ReportsTab.aging,
  'expenses' => ReportsTab.expenses,
  _ => ReportsTab.overview,
};

final class ReportsState extends Equatable {
  const ReportsState({
    this.tab = ReportsTab.overview,
    this.period = ReportPeriod.last30Days,
    this.role = PartyRole.customer,
    this.snapshot = const Loading(),
  });

  final ReportsTab tab;
  final ReportPeriod period;
  final PartyRole role;
  final LoadState<ReportsSnapshot> snapshot;

  ReportsState copyWith({
    ReportsTab? tab,
    ReportPeriod? period,
    PartyRole? role,
    LoadState<ReportsSnapshot>? snapshot,
  }) => ReportsState(
    tab: tab ?? this.tab,
    period: period ?? this.period,
    role: role ?? this.role,
    snapshot: snapshot ?? this.snapshot,
  );

  @override
  List<Object?> get props => [tab, period, role, snapshot];
}

class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit(
    this._reports, {
    ReportsTab initialTab = ReportsTab.overview,
  }) : super(ReportsState(tab: initialTab)) {
    _subscribe();
  }

  final ReportsRepository _reports;
  StreamSubscription<Result<ReportsSnapshot>>? _sub;

  void _subscribe() {
    unawaited(_sub?.cancel());
    _sub = _reports
        .watchReports(state.period)
        .listen(
          (result) => emit(state.copyWith(snapshot: LoadState.from(result))),
        );
  }

  void selectTab(ReportsTab tab) {
    if (tab == state.tab) return;
    emit(state.copyWith(tab: tab));
  }

  void selectPeriod(ReportPeriod period) {
    if (period == state.period) return;
    emit(state.copyWith(period: period));
    _subscribe();
  }

  void selectRole(PartyRole role) {
    if (role == state.role) return;
    emit(state.copyWith(role: role));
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

import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';

/// Standard Indian currency notes and coins (in rupees) for the denomination
/// counter (SK-0701).
const List<int> indianDenominationsRupees = [
  500,
  200,
  100,
  50,
  20,
  10,
  5,
  2,
  1,
];

/// Pure integer-paise denomination count table (no floating-point math).
final class DenominationBreakdown extends Equatable {
  const DenominationBreakdown(this.counts);

  factory DenominationBreakdown.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return empty;
    final map = <int, int>{};
    for (final entry in decoded.entries) {
      final rupee = int.tryParse(entry.key);
      final count = entry.value is int ? entry.value as int : null;
      if (rupee != null && count != null && count > 0) {
        map[rupee] = count;
      }
    }
    return DenominationBreakdown(Map.unmodifiable(map));
  }

  /// Breaks whole rupees of [amount] into minimal Indian notes and coins
  /// using pure integer division (UI pre-fill helper only; never alters
  /// `money_movements`).
  factory DenominationBreakdown.forAmount(Money amount) {
    var remaining = amount.paise ~/ Money.paisePerRupee;
    if (remaining <= 0) return empty;
    final map = <int, int>{};
    for (final d in indianDenominationsRupees) {
      if (remaining >= d) {
        final count = remaining ~/ d;
        map[d] = count;
        remaining -= count * d;
      }
    }
    return DenominationBreakdown(Map.unmodifiable(map));
  }

  static const DenominationBreakdown empty = DenominationBreakdown({});

  /// Map of denomination in rupees (`500`, `200`, ...) -> non-negative count.
  final Map<int, int> counts;

  int countOf(int rupee) => counts[rupee] ?? 0;

  Money lineTotal(int rupee) =>
      Money.fromPaise(rupee * Money.paisePerRupee * countOf(rupee));

  /// Sum of all counted notes and coins, in exact integer paise.
  Money get total {
    var paise = 0;
    for (final entry in counts.entries) {
      if (entry.value > 0 && entry.key > 0) {
        paise += entry.key * Money.paisePerRupee * entry.value;
      }
    }
    return Money.fromPaise(paise);
  }

  DenominationBreakdown withCount(int rupee, int count) {
    final safe = count < 0 ? 0 : count;
    final next = Map<int, int>.of(counts);
    if (safe == 0) {
      next.remove(rupee);
    } else {
      next[rupee] = safe;
    }
    return DenominationBreakdown(Map.unmodifiable(next));
  }

  String toJsonString() {
    final normalized = <String, int>{
      for (final d in indianDenominationsRupees)
        if (countOf(d) > 0) '$d': countOf(d),
    };
    return jsonEncode(normalized);
  }

  @override
  List<Object?> get props => [counts];
}

/// One saved immutable daily closing snapshot (Invariant 12: never changes
/// expected cash or writes to `money_movements`).
final class DailyClosingRecord extends Equatable {
  const DailyClosingRecord({
    required this.id,
    required this.moneyAccountId,
    required this.businessDate,
    required this.expectedCash,
    required this.countedCash,
    required this.variance,
    required this.denominations,
    required this.revisionNumber,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String moneyAccountId;
  final String businessDate;
  final Money expectedCash;
  final Money countedCash;

  /// `countedCash - expectedCash`: 0 = exact match, positive = excess,
  /// negative = short.
  final Money variance;
  final DenominationBreakdown denominations;
  final int revisionNumber;
  final DateTime createdAt;
  final String? note;

  @override
  List<Object?> get props => [
    id,
    moneyAccountId,
    businessDate,
    expectedCash,
    countedCash,
    variance,
    denominations,
    revisionNumber,
    createdAt,
    note,
  ];
}

/// Live data needed by the Daily Cash Closing screen.
final class DailyClosingOverview extends Equatable {
  const DailyClosingOverview({
    required this.cashAccountId,
    required this.cashAccountName,
    required this.today,
    required this.expectedCash,
    required this.history,
    this.latestToday,
  });

  final String cashAccountId;
  final String cashAccountName;
  final BusinessDate today;
  final Money expectedCash;
  final DailyClosingRecord? latestToday;
  final List<DailyClosingRecord> history;

  @override
  List<Object?> get props => [
    cashAccountId,
    cashAccountName,
    today,
    expectedCash,
    latestToday,
    history,
  ];
}

final class SaveDailyClosingCommand extends Equatable {
  const SaveDailyClosingCommand({
    required this.denominations,
    this.note = '',
  });

  final DenominationBreakdown denominations;
  final String note;

  @override
  List<Object?> get props => [denominations, note];
}

abstract interface class DailyClosingRepository {
  Stream<Result<DailyClosingOverview>> watchOverview();

  /// Saves an immutable closing snapshot (new revision if today was already
  /// closed). Never posts to `money_movements` (Invariant 12).
  Future<Result<DailyClosingRecord>> saveClosing(
    SaveDailyClosingCommand command,
  );
}

final class SaveDailyClosing {
  const SaveDailyClosing(this._repository);

  final DailyClosingRepository _repository;

  Future<Result<DailyClosingRecord>> call(SaveDailyClosingCommand command) =>
      _repository.saveClosing(command);
}

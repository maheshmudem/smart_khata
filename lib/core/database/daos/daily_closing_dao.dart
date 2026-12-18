import 'package:drift/drift.dart';
import 'package:smart_khata/core/database/app_database.dart';

part 'daily_closing_dao.g.dart';

/// Immutable daily cash closing snapshots (SK-0701..0704, ADR-014, ADR-020).
///
/// A closing never modifies `money_movements`. Re-closing a business day
/// inserts a new row with `revision_number + 1` and `supersedes_closing_id`.
@DriftAccessor(include: {'../schema/operations.drift'})
class DailyClosingDao extends DatabaseAccessor<AppDatabase>
    with _$DailyClosingDaoMixin {
  DailyClosingDao(super.attachedDatabase);

  Stream<void> changes() async* {
    yield null;
    yield* attachedDatabase
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            dailyClosings,
            moneyAccounts,
            moneyMovements,
          ]),
        )
        .map((_) {});
  }

  /// Latest closing snapshot for one cash account on [businessDate].
  Future<DailyClosing?> latestForDay(
    String moneyAccountId,
    String businessDate,
  ) =>
      (select(dailyClosings)
            ..where(
              (c) =>
                  c.moneyAccountId.equals(moneyAccountId) &
                  c.businessDate.equals(businessDate),
            )
            ..orderBy([(c) => OrderingTerm.desc(c.revisionNumber)])
            ..limit(1))
          .getSingleOrNull();

  /// Closing history for [shopId], newest business date and revision first.
  Future<List<DailyClosing>> history(String shopId, {int limit = 30}) =>
      (select(dailyClosings)
            ..where((c) => c.shopId.equals(shopId))
            ..orderBy([
              (c) => OrderingTerm.desc(c.businessDate),
              (c) => OrderingTerm.desc(c.revisionNumber),
            ])
            ..limit(limit))
          .get();

  Future<void> insertClosing(DailyClosingsCompanion row) =>
      into(dailyClosings).insert(row);
}

import 'package:drift/drift.dart' show Value;
import 'package:smart_khata/core/database/app_database.dart' as db;
import 'package:smart_khata/core/database/daos/cash_book_dao.dart';
import 'package:smart_khata/core/database/daos/daily_closing_dao.dart';
import 'package:smart_khata/core/database/daos/parties_dao.dart';
import 'package:smart_khata/core/database/daos/shop_dao.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/date_time/clock.dart';
import 'package:smart_khata/core/date_time/shop_time_zone.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/failure_mapper.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/ids/id_generator.dart';
import 'package:smart_khata/core/logging/app_logger.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';

/// [DailyClosingRepository] writing immutable snapshots to `daily_closings`.
///
/// Strictly enforces Invariant 12 (ADR-014): saving a count NEVER inserts a
/// `money_movements` row or alters expected cash.
final class DriftDailyClosingRepository implements DailyClosingRepository {
  const DriftDailyClosingRepository({
    required this._database,
    required this._closings,
    required this._cashBook,
    required this._parties,
    required this._shops,
    required this._clock,
    required this._ids,
    required this._logger,
  });

  final db.AppDatabase _database;
  final DailyClosingDao _closings;
  final CashBookDao _cashBook;
  final PartiesDao _parties;
  final ShopDao _shops;
  final Clock _clock;
  final IdGenerator _ids;
  final AppLogger _logger;

  Future<(db.Shop, MoneyAccountBalanceRow)> _cashAccount() async {
    final shop = await _shops.currentShop();
    if (shop == null) throw const FailureException(NotFoundFailure('shop'));
    final accounts = await _cashBook.accountsWithBalances(shop.id);
    for (final a in accounts) {
      if (a.accountType == MoneyAccountType.cash) return (shop, a);
    }
    throw const FailureException(NotFoundFailure('money_account'));
  }

  static DailyClosingRecord _toDomain(db.DailyClosing row) =>
      DailyClosingRecord(
        id: row.id,
        moneyAccountId: row.moneyAccountId,
        businessDate: row.businessDate,
        expectedCash: Money.fromPaise(row.expectedCashPaise),
        countedCash: Money.fromPaise(row.countedCashPaise),
        variance: Money.fromPaise(row.variancePaise),
        denominations: DenominationBreakdown.fromJsonString(
          row.denominationCountsJson,
        ),
        revisionNumber: row.revisionNumber,
        createdAt: row.createdAt,
        note: row.note,
      );

  @override
  Stream<Result<DailyClosingOverview>> watchOverview() => guardStream(
    _closings.changes().asyncMap((_) async {
      final (shop, cash) = await _cashAccount();
      final today = BusinessDate.fromInstant(
        _clock.nowUtc(),
        ShopTimeZone.resolve(shop.timeZone),
      );
      final latestRow = await _closings.latestForDay(cash.id, today.toIso());
      final historyRows = await _closings.history(shop.id);
      return DailyClosingOverview(
        cashAccountId: cash.id,
        cashAccountName: cash.name,
        today: today,
        expectedCash: Money.fromPaise(cash.balancePaise),
        latestToday: latestRow == null ? null : _toDomain(latestRow),
        history: [for (final r in historyRows) _toDomain(r)],
      );
    }),
    logger: _logger,
    operation: 'dailyClosing.watch',
  );

  @override
  Future<Result<DailyClosingRecord>> saveClosing(
    SaveDailyClosingCommand command,
  ) => guard(
    () => _database.transaction(() async {
      final (shop, cash) = await _cashAccount();
      final now = _clock.nowUtc();
      final today = BusinessDate.fromInstant(
        now,
        ShopTimeZone.resolve(shop.timeZone),
      );
      final todayIso = today.toIso();
      final previous = await _closings.latestForDay(cash.id, todayIso);
      final revision = (previous?.revisionNumber ?? 0) + 1;

      final expected = Money.fromPaise(cash.balancePaise);
      final counted = command.denominations.total;
      final variance = counted - expected;
      final note = ContactText.optional(command.note);
      final id = _ids.newId();

      await _closings.insertClosing(
        db.DailyClosingsCompanion.insert(
          id: id,
          shopId: shop.id,
          moneyAccountId: cash.id,
          businessDate: todayIso,
          expectedCashPaise: expected.paise,
          countedCashPaise: counted.paise,
          variancePaise: variance.paise,
          denominationCountsJson: command.denominations.toJsonString(),
          note: Value(note),
          revisionNumber: revision,
          supersedesClosingId: Value(previous?.id),
          createdAt: now,
        ),
      );

      await _parties.insertAudit(
        db.AuditLogsCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          entityType: 'daily_closing',
          entityId: id,
          action: revision == 1 ? 'closed' : 'reclosed',
          reason: Value(note),
          createdAt: now,
        ),
      );

      return DailyClosingRecord(
        id: id,
        moneyAccountId: cash.id,
        businessDate: todayIso,
        expectedCash: expected,
        countedCash: counted,
        variance: variance,
        denominations: command.denominations,
        revisionNumber: revision,
        createdAt: now,
        note: note,
      );
    }),
    logger: _logger,
    operation: 'dailyClosing.save',
  );
}

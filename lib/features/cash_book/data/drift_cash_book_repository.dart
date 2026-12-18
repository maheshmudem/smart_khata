import 'package:drift/drift.dart' show Value;
import 'package:smart_khata/core/database/app_database.dart' as db;
import 'package:smart_khata/core/database/daos/cash_book_dao.dart';
import 'package:smart_khata/core/database/daos/ledger_dao.dart';
import 'package:smart_khata/core/database/daos/parties_dao.dart';
import 'package:smart_khata/core/database/daos/shop_dao.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/date_time/clock.dart';
import 'package:smart_khata/core/date_time/shop_time_zone.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/failure_mapper.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/ids/id_generator.dart';
import 'package:smart_khata/core/logging/app_logger.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';

/// [CashBookRepository] backed by `money_accounts` and `money_movements`
/// (SK-0604..0605).
final class DriftCashBookRepository implements CashBookRepository {
  const DriftCashBookRepository({
    required this._database,
    required this._cashBook,
    required this._ledger,
    required this._parties,
    required this._shops,
    required this._clock,
    required this._ids,
    required this._logger,
  });

  final db.AppDatabase _database;
  final CashBookDao _cashBook;
  final LedgerDao _ledger;
  final PartiesDao _parties;
  final ShopDao _shops;
  final Clock _clock;
  final IdGenerator _ids;
  final AppLogger _logger;

  @override
  Stream<Result<CashBookSnapshot>> watchCashBook({
    String? accountId,
    CashBookPeriod period = CashBookPeriod.last30Days,
    int limit = 50,
  }) => guardStream(
    _cashBook.changes().asyncMap((_) async {
      final shop = await _shops.currentShop();
      if (shop == null) throw const FailureException(NotFoundFailure('shop'));

      final today = BusinessDate.fromInstant(
        _clock.nowUtc(),
        ShopTimeZone.resolve(shop.timeZone),
      );
      final accountRows = await _cashBook.accountsWithBalances(shop.id);
      final accounts = [
        for (final row in accountRows)
          MoneyAccountSummary(
            id: row.id,
            name: row.name,
            accountType: row.accountType,
            openingBalance: Money.fromPaise(row.openingPaise),
            totalInflows: Money.fromPaise(row.inflowsPaise),
            totalOutflows: Money.fromPaise(row.outflowsPaise),
            balance: Money.fromPaise(row.balancePaise),
          ),
      ];

      MoneyAccountSummary? selected;
      if (accounts.isNotEmpty) {
        selected = accounts.first;
        if (accountId != null) {
          for (final a in accounts) {
            if (a.id == accountId) {
              selected = a;
              break;
            }
          }
        }
      }

      if (selected == null) {
        return CashBookSnapshot(
          today: today,
          accounts: const [],
          selectedAccount: null,
          periodInflows: Money.zero,
          periodOutflows: Money.zero,
          movements: const [],
        );
      }

      final (fromDate, toDate) = switch (period) {
        CashBookPeriod.today => (today.toIso(), today.toIso()),
        CashBookPeriod.last7Days => (today.addDays(-6).toIso(), today.toIso()),
        CashBookPeriod.last30Days => (
          today.addDays(-29).toIso(),
          today.toIso(),
        ),
        CashBookPeriod.all => ('', ''),
      };

      final totals = await _cashBook.periodTotals(
        moneyAccountId: selected.id,
        fromDate: fromDate,
        toDate: toDate,
      );
      final rows = await _cashBook.movements(
        moneyAccountId: selected.id,
        fromDate: fromDate,
        toDate: toDate,
        limit: limit,
      );

      return CashBookSnapshot(
        today: today,
        accounts: accounts,
        selectedAccount: selected,
        periodInflows: Money.fromPaise(totals.inflowsPaise),
        periodOutflows: Money.fromPaise(totals.outflowsPaise),
        movements: [
          for (final row in rows)
            CashBookMovement(
              movementId: row.movementId,
              transactionId: row.transactionId,
              type: row.type,
              direction: row.direction,
              method: row.method,
              amount: Money.fromPaise(row.amountPaise),
              effectiveAt: row.effectiveAt,
              businessDate: row.businessDate,
              isReversed: row.isReversed,
              partyName: row.partyName,
              expenseCategory: row.expenseCategory,
              description: row.description,
            ),
        ],
      );
    }),
    logger: _logger,
    operation: 'cashBook.watch',
  );

  @override
  Future<Result<String>> postAdjustment({
    required String moneyAccountId,
    required MovementDirection direction,
    required Money amount,
    required String reason,
    required String operationId,
  }) => guard(
    () => _database.transaction(() async {
      if (await _parties.operationExists(operationId)) {
        throw const FailureException(DuplicateOperationFailure());
      }
      final shop = await _shops.currentShop();
      if (shop == null) throw const FailureException(NotFoundFailure('shop'));

      final accounts = await _cashBook.accountsWithBalances(shop.id);
      MoneyAccountBalanceRow? target;
      for (final a in accounts) {
        if (a.id == moneyAccountId) {
          target = a;
          break;
        }
      }
      if (target == null) {
        throw const FailureException(NotFoundFailure('money_account'));
      }

      final now = _clock.nowUtc();
      final businessDate = BusinessDate.fromInstant(
        now,
        ShopTimeZone.resolve(shop.timeZone),
      );
      final isCash = target.accountType == MoneyAccountType.cash;
      final txType = isCash
          ? TransactionType.cashAdjustment
          : TransactionType.bankAdjustment;
      final method = isCash ? PaymentMethod.cash : PaymentMethod.bankTransfer;
      final transactionId = _ids.newId();

      await _parties.insertTransaction(
        db.FinancialTransactionsCompanion.insert(
          id: transactionId,
          shopId: shop.id,
          transactionType: txType,
          amountPaise: amount.paise,
          effectiveAt: now,
          recordedAt: now,
          businessDate: businessDate.toIso(),
          description: Value(reason),
          operationId: operationId,
          createdAt: now,
        ),
      );

      await _ledger.insertMovement(
        db.MoneyMovementsCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          transactionId: transactionId,
          moneyAccountId: target.id,
          paymentMethod: method,
          direction: direction,
          amountPaise: amount.paise,
          createdAt: now,
        ),
      );

      await _parties.insertAudit(
        db.AuditLogsCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          entityType: 'financial_transaction',
          entityId: transactionId,
          action: '${txType.code}_posted',
          reason: Value(reason),
          createdAt: now,
        ),
      );
      return transactionId;
    }),
    logger: _logger,
    operation: 'cashBook.adjustment',
  );
}

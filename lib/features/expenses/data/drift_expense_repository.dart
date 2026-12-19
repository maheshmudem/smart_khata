import 'package:drift/drift.dart' show Value;
import 'package:smart_khata/core/database/app_database.dart' as db;
import 'package:smart_khata/core/database/daos/expenses_dao.dart';
import 'package:smart_khata/core/database/daos/ledger_dao.dart';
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
import 'package:smart_khata/features/expenses/domain/expense.dart';
import 'package:smart_khata/features/ledger/data/drift_ledger_repository.dart';

/// [ExpenseRepository] backed by Drift/SQLite (SK-0601..0603, Invariant 9).
final class DriftExpenseRepository implements ExpenseRepository {
  const DriftExpenseRepository({
    required this._database,
    required this._expenses,
    required this._ledger,
    required this._parties,
    required this._shops,
    required this._clock,
    required this._ids,
    required this._logger,
  });

  final db.AppDatabase _database;
  final ExpensesDao _expenses;
  final LedgerDao _ledger;
  final PartiesDao _parties;
  final ShopDao _shops;
  final Clock _clock;
  final IdGenerator _ids;
  final AppLogger _logger;

  Future<db.Shop> _shop() async {
    final shop = await _shops.currentShop();
    if (shop == null) throw const FailureException(NotFoundFailure('shop'));
    return shop;
  }

  /// Ensures default Kirana categories exist for [shopId] once.
  Future<void> _ensureSeeded(String shopId) async {
    if (await _expenses.countCategories(shopId) > 0) return;
    final now = _clock.nowUtc();
    await _database.transaction(() async {
      if (await _expenses.countCategories(shopId) > 0) return;
      for (final name in defaultExpenseCategories) {
        await _expenses.insertCategory(
          db.ExpenseCategoriesCompanion.insert(
            id: _ids.newId(),
            shopId: shopId,
            name: name,
            normalizedName: ContactText.searchKey(name),
            isDefault: const Value(true),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
  }

  @override
  Stream<Result<List<ExpenseCategoryItem>>> watchCategories() => guardStream(
    _expenses.changes().asyncMap((_) async {
      final shop = await _shop();
      await _ensureSeeded(shop.id);
      final rows = await _expenses.activeCategories(shop.id);
      return [
        for (final row in rows)
          ExpenseCategoryItem(
            id: row.id,
            name: row.name,
            isDefault: row.isDefault,
          ),
      ];
    }),
    logger: _logger,
    operation: 'expenses.watchCategories',
  );

  @override
  Stream<Result<List<ExpenseRecord>>> watchExpenses({int limit = 30}) =>
      guardStream(
        _expenses.changes().asyncMap((_) async {
          final shop = await _shop();
          final rows = await _expenses.listExpenses(shop.id, limit);
          return [
            for (final row in rows)
              ExpenseRecord(
                expenseId: row.expenseId,
                transactionId: row.transactionId,
                categoryName: row.categoryName,
                amount: Money.fromPaise(row.amountPaise),
                effectiveAt: row.effectiveAt,
                isReversed: row.isReversed,
                payee: row.payee,
                note: row.note,
                method: row.method,
              ),
          ];
        }),
        logger: _logger,
        operation: 'expenses.watchList',
      );

  @override
  Future<Result<String>> createCategory(String name) => guard(
    () => _database.transaction(() async {
      final shop = await _shop();
      final now = _clock.nowUtc();
      final id = _ids.newId();
      await _expenses.insertCategory(
        db.ExpenseCategoriesCompanion.insert(
          id: id,
          shopId: shop.id,
          name: name,
          normalizedName: ContactText.searchKey(name),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await _parties.insertAudit(
        db.AuditLogsCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          entityType: 'expense_category',
          entityId: id,
          action: 'created',
          createdAt: now,
        ),
      );
      return id;
    }),
    logger: _logger,
    operation: 'expenses.createCategory',
  );

  @override
  Future<Result<void>> archiveCategory(String categoryId) => guard(
    () => _database.transaction(() async {
      final shop = await _shop();
      final now = _clock.nowUtc();
      final updated = await _expenses.setCategoryActive(
        categoryId,
        shop.id,
        isActive: false,
        now: now,
      );
      if (updated == 0) {
        throw const FailureException(NotFoundFailure('expense_category'));
      }
      await _parties.insertAudit(
        db.AuditLogsCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          entityType: 'expense_category',
          entityId: categoryId,
          action: 'archived',
          createdAt: now,
        ),
      );
    }),
    logger: _logger,
    operation: 'expenses.archiveCategory',
  );

  @override
  Future<Result<String>> record(ExpensePosting posting) => guard(
    () => _database.transaction(() async {
      if (await _parties.operationExists(posting.operationId)) {
        throw const FailureException(DuplicateOperationFailure());
      }
      final shop = await _shop();
      final category = await _expenses.categoryById(
        posting.categoryId,
        shop.id,
      );
      if (category == null) {
        throw const FailureException(NotFoundFailure('expense_category'));
      }

      final now = _clock.nowUtc();
      final effectiveAt = posting.effectiveAt ?? now;
      final businessDate = BusinessDate.fromInstant(
        effectiveAt,
        ShopTimeZone.resolve(shop.timeZone),
      );
      final transactionId = _ids.newId();

      await _parties.insertTransaction(
        db.FinancialTransactionsCompanion.insert(
          id: transactionId,
          shopId: shop.id,
          transactionType: TransactionType.expense,
          amountPaise: posting.amount.paise,
          effectiveAt: effectiveAt,
          recordedAt: now,
          businessDate: businessDate.toIso(),
          description: Value(posting.note),
          referenceNumber: Value(posting.referenceNumber),
          operationId: posting.operationId,
          createdAt: now,
        ),
      );

      await _expenses.insertExpense(
        db.ExpensesCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          transactionId: transactionId,
          categoryId: Value(category.id),
          categoryNameSnapshot: category.name,
          payee: Value(posting.payee),
          note: Value(posting.note),
          createdAt: now,
        ),
      );

      final moneyAccountId = await _moneyAccountFor(
        shop.id,
        posting.method,
        now,
      );
      await _ledger.insertMovement(
        db.MoneyMovementsCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          transactionId: transactionId,
          moneyAccountId: moneyAccountId,
          paymentMethod: posting.method,
          direction: MovementDirection.outflow,
          amountPaise: posting.amount.paise,
          referenceNumber: Value(posting.referenceNumber),
          createdAt: now,
        ),
      );

      await _parties.insertAudit(
        db.AuditLogsCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          entityType: 'financial_transaction',
          entityId: transactionId,
          action: 'expense_posted',
          createdAt: now,
        ),
      );
      return transactionId;
    }),
    logger: _logger,
    operation: 'expenses.record',
  );

  Future<String> _moneyAccountFor(
    String shopId,
    PaymentMethod method,
    DateTime now,
  ) async {
    final isCash = method == PaymentMethod.cash;
    final existing = await _ledger.moneyAccountOf(
      shopId,
      isCash
          ? const [MoneyAccountType.cash]
          : const [MoneyAccountType.bank, MoneyAccountType.upiSettlement],
    );
    if (existing != null) return existing;

    final id = _ids.newId();
    await _ledger.insertMoneyAccount(
      db.MoneyAccountsCompanion.insert(
        id: id,
        shopId: shopId,
        name: isCash ? 'Cash' : DriftLedgerRepository.bankAccountName,
        accountType: isCash ? MoneyAccountType.cash : MoneyAccountType.bank,
        openingEffectiveAt: now,
        createdAt: now,
      ),
    );
    await _parties.insertAudit(
      db.AuditLogsCompanion.insert(
        id: _ids.newId(),
        shopId: shopId,
        entityType: 'money_account',
        entityId: id,
        action: 'created',
        createdAt: now,
      ),
    );
    return id;
  }
}

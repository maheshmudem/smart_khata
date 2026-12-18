import 'package:drift/drift.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/database/converters.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';

part 'expenses_dao.g.dart';

/// One posted expense row joined with its financial transaction and payment
/// method.
class ExpenseListRow {
  const ExpenseListRow({
    required this.expenseId,
    required this.transactionId,
    required this.categoryName,
    required this.amountPaise,
    required this.effectiveAt,
    required this.isReversed,
    this.payee,
    this.note,
    this.method,
  });

  final String expenseId;
  final String transactionId;
  final String categoryName;
  final int amountPaise;
  final DateTime effectiveAt;
  final bool isReversed;
  final String? payee;
  final String? note;
  final PaymentMethod? method;
}

/// Expense categories and shop expense queries (SK-0601..0603).
@DriftAccessor(include: {'../schema/operations.drift'})
class ExpensesDao extends DatabaseAccessor<AppDatabase>
    with _$ExpensesDaoMixin {
  ExpensesDao(super.attachedDatabase);

  static const _methods = CodedEnumConverter<PaymentMethod>(
    PaymentMethod.values,
  );
  static const _instant = EpochMsConverter();

  Stream<void> changes() async* {
    yield null;
    yield* attachedDatabase
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            expenseCategories,
            expenses,
            financialTransactions,
            moneyMovements,
          ]),
        )
        .map((_) {});
  }

  Future<List<ExpenseCategory>> activeCategories(String shopId) =>
      (select(expenseCategories)
            ..where((c) => c.shopId.equals(shopId) & c.isActive.equals(true))
            ..orderBy([
              (c) => OrderingTerm.desc(c.isDefault),
              (c) => OrderingTerm.asc(c.normalizedName),
            ]))
          .get();

  Future<int> countCategories(String shopId) async {
    final row = await customSelect(
      'SELECT COUNT(*) AS n FROM expense_categories WHERE shop_id = ?1',
      variables: [Variable.withString(shopId)],
      readsFrom: {expenseCategories},
    ).getSingle();
    return row.read<int>('n');
  }

  Future<ExpenseCategory?> categoryById(String id, String shopId) => (select(
    expenseCategories,
  )..where((c) => c.id.equals(id) & c.shopId.equals(shopId))).getSingleOrNull();

  Future<void> insertCategory(ExpenseCategoriesCompanion row) =>
      into(expenseCategories).insert(row);

  Future<int> setCategoryActive(
    String id,
    String shopId, {
    required bool isActive,
    required DateTime now,
  }) =>
      (update(
        expenseCategories,
      )..where((c) => c.id.equals(id) & c.shopId.equals(shopId))).write(
        ExpenseCategoriesCompanion(
          isActive: Value(isActive),
          updatedAt: Value(now),
        ),
      );

  Future<void> insertExpense(ExpensesCompanion row) =>
      into(expenses).insert(row);

  Future<List<ExpenseListRow>> listExpenses(String shopId, int limit) async {
    final rows = await customSelect(
      '''
SELECT ex.id AS expense_id, ex.transaction_id AS txn_id,
       ex.category_name_snapshot AS category_name,
       ex.payee AS payee, ex.note AS note,
       t.amount_paise AS amount, t.effective_at AS effective_at,
       EXISTS(
         SELECT 1 FROM financial_transactions r
         WHERE r.reversal_of_transaction_id = t.id
       ) AS is_reversed,
       (SELECT m.payment_method FROM money_movements m
        WHERE m.transaction_id = t.id ORDER BY m.id LIMIT 1) AS method
FROM expenses ex
JOIN financial_transactions t ON t.id = ex.transaction_id
WHERE ex.shop_id = ?1
ORDER BY t.effective_at DESC, t.recorded_at DESC, ex.id DESC
LIMIT ?2
''',
      variables: [Variable.withString(shopId), Variable.withInt(limit)],
      readsFrom: {expenses, financialTransactions, moneyMovements},
    ).get();
    return [
      for (final row in rows)
        ExpenseListRow(
          expenseId: row.read<String>('expense_id'),
          transactionId: row.read<String>('txn_id'),
          categoryName: row.read<String>('category_name'),
          amountPaise: row.read<int>('amount'),
          effectiveAt: _instant.fromSql(row.read<int>('effective_at')),
          isReversed: row.read<int>('is_reversed') != 0,
          payee: row.readNullable<String>('payee'),
          note: row.readNullable<String>('note'),
          method: switch (row.readNullable<String>('method')) {
            final code? => _methods.fromSql(code),
            null => null,
          },
        ),
    ];
  }
}

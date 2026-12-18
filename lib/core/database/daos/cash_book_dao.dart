import 'package:drift/drift.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/database/converters.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';

part 'cash_book_dao.g.dart';

/// One money account with its derived balance (opening + inflows - outflows).
class MoneyAccountBalanceRow {
  const MoneyAccountBalanceRow({
    required this.id,
    required this.name,
    required this.accountType,
    required this.openingPaise,
    required this.inflowsPaise,
    required this.outflowsPaise,
  });

  final String id;
  final String name;
  final MoneyAccountType accountType;
  final int openingPaise;
  final int inflowsPaise;
  final int outflowsPaise;

  int get balancePaise => openingPaise + inflowsPaise - outflowsPaise;
}

/// One cash-book movement row enriched with its linked party or expense label.
class CashBookMovementRow {
  const CashBookMovementRow({
    required this.movementId,
    required this.transactionId,
    required this.type,
    required this.direction,
    required this.method,
    required this.amountPaise,
    required this.effectiveAt,
    required this.businessDate,
    required this.isReversed,
    this.partyName,
    this.expenseCategory,
    this.description,
  });

  final String movementId;
  final String transactionId;
  final TransactionType type;
  final MovementDirection direction;
  final PaymentMethod method;
  final int amountPaise;
  final DateTime effectiveAt;
  final String businessDate;
  final bool isReversed;
  final String? partyName;
  final String? expenseCategory;
  final String? description;
}

/// Derived money-account balances and movement history for the Cash Book
/// (SK-0604..0605).
@DriftAccessor(include: {'../schema/operations.drift'})
class CashBookDao extends DatabaseAccessor<AppDatabase>
    with _$CashBookDaoMixin {
  CashBookDao(super.attachedDatabase);

  static const _accountTypes = CodedEnumConverter<MoneyAccountType>(
    MoneyAccountType.values,
  );
  static const _txTypes = CodedEnumConverter<TransactionType>(
    TransactionType.values,
  );
  static const _directions = CodedEnumConverter<MovementDirection>(
    MovementDirection.values,
  );
  static const _methods = CodedEnumConverter<PaymentMethod>(
    PaymentMethod.values,
  );
  static const _instant = EpochMsConverter();

  Stream<void> changes() async* {
    yield null;
    yield* attachedDatabase
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            moneyAccounts,
            moneyMovements,
            financialTransactions,
            expenses,
            parties,
            partyAccounts,
          ]),
        )
        .map((_) {});
  }

  /// Every active money account in [shopId] with derived balance.
  Future<List<MoneyAccountBalanceRow>> accountsWithBalances(
    String shopId,
  ) async {
    final rows = await customSelect(
      '''
SELECT ma.id AS id, ma.name AS name, ma.account_type AS type,
       ma.opening_balance_paise AS opening,
       COALESCE((
         SELECT SUM(mm.amount_paise) FROM money_movements mm
         WHERE mm.money_account_id = ma.id AND mm.direction = 'inflow'
       ), 0) AS inflows,
       COALESCE((
         SELECT SUM(mm.amount_paise) FROM money_movements mm
         WHERE mm.money_account_id = ma.id AND mm.direction = 'outflow'
       ), 0) AS outflows
FROM money_accounts ma
WHERE ma.shop_id = ?1 AND ma.is_active = 1
ORDER BY CASE WHEN ma.account_type = 'cash' THEN 0 ELSE 1 END, ma.created_at ASC
''',
      variables: [Variable.withString(shopId)],
      readsFrom: {moneyAccounts, moneyMovements},
    ).get();
    return [
      for (final row in rows)
        MoneyAccountBalanceRow(
          id: row.read<String>('id'),
          name: row.read<String>('name'),
          accountType: _accountTypes.fromSql(row.read<String>('type')),
          openingPaise: row.read<int>('opening'),
          inflowsPaise: row.read<int>('inflows'),
          outflowsPaise: row.read<int>('outflows'),
        ),
    ];
  }

  /// Period inflows and outflows for one money account. Empty date strings mean
  /// no lower/upper date bound.
  Future<({int inflowsPaise, int outflowsPaise})> periodTotals({
    required String moneyAccountId,
    required String fromDate,
    required String toDate,
  }) async {
    final row = await customSelect(
      '''
SELECT COALESCE(SUM(CASE WHEN mm.direction = 'inflow' THEN mm.amount_paise ELSE 0 END), 0) AS inflows,
       COALESCE(SUM(CASE WHEN mm.direction = 'outflow' THEN mm.amount_paise ELSE 0 END), 0) AS outflows
FROM money_movements mm
JOIN financial_transactions t ON t.id = mm.transaction_id
WHERE mm.money_account_id = ?1
  AND (?2 = '' OR t.business_date >= ?2)
  AND (?3 = '' OR t.business_date <= ?3)
''',
      variables: [
        Variable.withString(moneyAccountId),
        Variable.withString(fromDate),
        Variable.withString(toDate),
      ],
      readsFrom: {moneyMovements, financialTransactions},
    ).getSingle();
    return (
      inflowsPaise: row.read<int>('inflows'),
      outflowsPaise: row.read<int>('outflows'),
    );
  }

  /// Movements on [moneyAccountId], newest first.
  Future<List<CashBookMovementRow>> movements({
    required String moneyAccountId,
    required String fromDate,
    required String toDate,
    required int limit,
  }) async {
    final rows = await customSelect(
      '''
SELECT mm.id AS movement_id, mm.transaction_id AS txn_id,
       t.transaction_type AS type, mm.direction AS direction,
       mm.payment_method AS method, mm.amount_paise AS amount,
       t.effective_at AS effective_at, t.business_date AS business_date,
       t.description AS description,
       p.display_name AS party_name,
       ex.category_name_snapshot AS expense_category,
       EXISTS(
         SELECT 1 FROM financial_transactions r
         WHERE r.reversal_of_transaction_id = t.id
       ) AS is_reversed
FROM money_movements mm
JOIN financial_transactions t ON t.id = mm.transaction_id
LEFT JOIN party_accounts pa ON pa.id = t.party_account_id
LEFT JOIN parties p ON p.id = pa.party_id
LEFT JOIN expenses ex ON ex.transaction_id = t.id
WHERE mm.money_account_id = ?1
  AND (?2 = '' OR t.business_date >= ?2)
  AND (?3 = '' OR t.business_date <= ?3)
ORDER BY t.effective_at DESC, t.recorded_at DESC, mm.id DESC
LIMIT ?4
''',
      variables: [
        Variable.withString(moneyAccountId),
        Variable.withString(fromDate),
        Variable.withString(toDate),
        Variable.withInt(limit),
      ],
      readsFrom: {
        moneyMovements,
        financialTransactions,
        partyAccounts,
        parties,
        expenses,
      },
    ).get();
    return [
      for (final row in rows)
        CashBookMovementRow(
          movementId: row.read<String>('movement_id'),
          transactionId: row.read<String>('txn_id'),
          type: _txTypes.fromSql(row.read<String>('type')),
          direction: _directions.fromSql(row.read<String>('direction')),
          method: _methods.fromSql(row.read<String>('method')),
          amountPaise: row.read<int>('amount'),
          effectiveAt: _instant.fromSql(row.read<int>('effective_at')),
          businessDate: row.read<String>('business_date'),
          isReversed: row.read<int>('is_reversed') != 0,
          partyName: row.readNullable<String>('party_name'),
          expenseCategory: row.readNullable<String>('expense_category'),
          description: row.readNullable<String>('description'),
        ),
    ];
  }
}

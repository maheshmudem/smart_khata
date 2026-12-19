import 'package:drift/drift.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/database/converters.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';

part 'reports_dao.g.dart';

/// One party account with a non-zero derived balance for Outstanding reports.
class OutstandingAccountRow {
  const OutstandingAccountRow({
    required this.partyId,
    required this.accountId,
    required this.partyName,
    required this.role,
    required this.balancePaise,
    this.phone,
  });

  final String partyId;
  final String accountId;
  final String partyName;
  final PartyRole role;
  final int balancePaise;
  final String? phone;
}

/// One positive charge with an unpaid remainder for charge-level aging
/// (schema §5.4).
class AgingChargeRow {
  const AgingChargeRow({
    required this.entryId,
    required this.partyId,
    required this.partyName,
    required this.openPaise,
    required this.effectiveAt,
    this.dueAt,
  });

  final String entryId;
  final String partyId;
  final String partyName;
  final int openPaise;
  final DateTime effectiveAt;
  final DateTime? dueAt;
}

/// Aggregated expenses by category snapshot name.
class ExpenseCategoryTotalRow {
  const ExpenseCategoryTotalRow({
    required this.categoryName,
    required this.totalPaise,
    required this.entryCount,
  });

  final String categoryName;
  final int totalPaise;
  final int entryCount;
}

class PaymentChannelTotalRow {
  const PaymentChannelTotalRow({
    required this.direction,
    required this.method,
    required this.totalPaise,
  });

  final MovementDirection direction;
  final PaymentMethod method;
  final int totalPaise;
}

/// Read-only analytical queries for Reports & Aging (SK-0803..0806).
@DriftAccessor(include: {'../schema/operations.drift'})
class ReportsDao extends DatabaseAccessor<AppDatabase> with _$ReportsDaoMixin {
  ReportsDao(super.attachedDatabase);

  static const _roles = CodedEnumConverter<PartyRole>(PartyRole.values);
  static const _types = CodedEnumConverter<TransactionType>(
    TransactionType.values,
  );
  static const _methods = CodedEnumConverter<PaymentMethod>(
    PaymentMethod.values,
  );
  static const _directions = CodedEnumConverter<MovementDirection>(
    MovementDirection.values,
  );
  static const _instant = EpochMsConverter();

  Stream<void> changes() async* {
    yield null;
    yield* attachedDatabase
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            parties,
            partyAccounts,
            partyLedgerEntries,
            financialTransactions,
            ledgerAllocationEvents,
            moneyAccounts,
            moneyMovements,
            expenses,
          ]),
        )
        .map((_) {});
  }

  /// Totals per transaction type within `[fromDate, toDate]` (inclusive,
  /// shop business date ISO `YYYY-MM-DD`). Empty bounds mean all time.
  /// Excludes reversed transactions and reversal rows.
  Future<Map<TransactionType, int>> periodTotals({
    required String shopId,
    required String fromDate,
    required String toDate,
  }) async {
    final rows = await customSelect(
      '''
SELECT t.transaction_type AS type, SUM(t.amount_paise) AS total
FROM financial_transactions t
WHERE t.shop_id = ?1
  AND (?2 = '' OR t.business_date >= ?2)
  AND (?3 = '' OR t.business_date <= ?3)
  AND t.transaction_type <> 'transaction_reversal'
  AND NOT EXISTS (
    SELECT 1 FROM financial_transactions r
    WHERE r.reversal_of_transaction_id = t.id
  )
GROUP BY t.transaction_type
''',
      variables: [
        Variable.withString(shopId),
        Variable.withString(fromDate),
        Variable.withString(toDate),
      ],
      readsFrom: {financialTransactions},
    ).get();
    return {
      for (final row in rows)
        _types.fromSql(row.read<String>('type')): row.read<int>('total'),
    };
  }

  /// Money movement totals grouped by direction (`inflow`/`outflow`) and
  /// payment method (`cash`/`upi`/`bank_transfer`) within `[fromDate, toDate]`,
  /// excluding reversals and reversed headers.
  Future<List<PaymentChannelTotalRow>> paymentChannelTotals({
    required String shopId,
    required String fromDate,
    required String toDate,
  }) async {
    final rows = await customSelect(
      '''
SELECT mm.direction AS direction,
       mm.payment_method AS method,
       SUM(mm.amount_paise) AS total
FROM money_movements mm
JOIN financial_transactions t ON t.id = mm.transaction_id
WHERE mm.shop_id = ?1
  AND (?2 = '' OR t.business_date >= ?2)
  AND (?3 = '' OR t.business_date <= ?3)
  AND t.transaction_type <> 'transaction_reversal'
  AND NOT EXISTS (
    SELECT 1 FROM financial_transactions r
    WHERE r.reversal_of_transaction_id = t.id
  )
GROUP BY mm.direction, mm.payment_method
''',
      variables: [
        Variable.withString(shopId),
        Variable.withString(fromDate),
        Variable.withString(toDate),
      ],
      readsFrom: {moneyMovements, financialTransactions},
    ).get();
    return [
      for (final row in rows)
        PaymentChannelTotalRow(
          direction: _directions.fromSql(row.read<String>('direction')),
          method: _methods.fromSql(row.read<String>('method')),
          totalPaise: row.read<int>('total'),
        ),
    ];
  }

  /// All party accounts with a non-zero derived balance. Customer and
  /// supplier accounts are kept strictly separate.
  Future<List<OutstandingAccountRow>> outstandingAccounts(String shopId) async {
    final rows = await customSelect(
      '''
SELECT * FROM (
  SELECT p.id AS party_id, pa.id AS account_id, p.display_name AS name,
         p.primary_phone AS phone, pa.role AS role,
         COALESCE(SUM(e.amount_paise), 0) AS balance
  FROM party_accounts pa
  JOIN parties p ON p.id = pa.party_id
  LEFT JOIN party_ledger_entries e ON e.party_account_id = pa.id
  WHERE pa.shop_id = ?1
  GROUP BY pa.id, p.id, p.display_name, p.primary_phone, pa.role
)
WHERE balance <> 0
ORDER BY ABS(balance) DESC, name ASC
''',
      variables: [Variable.withString(shopId)],
      readsFrom: {parties, partyAccounts, partyLedgerEntries},
    ).get();
    return [
      for (final row in rows)
        OutstandingAccountRow(
          partyId: row.read<String>('party_id'),
          accountId: row.read<String>('account_id'),
          partyName: row.read<String>('name'),
          phone: row.readNullable<String>('phone'),
          role: _roles.fromSql(row.read<String>('role')),
          balancePaise: row.read<int>('balance'),
        ),
    ];
  }

  /// Open positive charges for [role] after net active allocations (schema §5.4).
  Future<List<AgingChargeRow>> openChargesForAging(
    String shopId,
    PartyRole role,
  ) async {
    final rows = await customSelect(
      '''
SELECT * FROM (
  SELECT e.id AS entry_id, p.id AS party_id, p.display_name AS party_name,
         t.effective_at AS effective_at, e.due_at AS due_at,
         e.amount_paise - COALESCE((
           SELECT SUM(CASE WHEN a.event_type = 'allocate'
                           THEN a.amount_paise ELSE -a.amount_paise END)
           FROM ledger_allocation_events a WHERE a.target_entry_id = e.id
         ), 0) AS open
  FROM party_ledger_entries e
  JOIN financial_transactions t ON t.id = e.transaction_id
  JOIN party_accounts pa ON pa.id = e.party_account_id
  JOIN parties p ON p.id = pa.party_id
  WHERE e.shop_id = ?1
    AND pa.role = ?2
    AND e.amount_paise > 0
    AND e.entry_kind <> 'reversal'
    AND NOT EXISTS (
      SELECT 1 FROM financial_transactions r
      WHERE r.reversal_of_transaction_id = e.transaction_id
    )
)
WHERE open > 0
ORDER BY COALESCE(due_at, effective_at) ASC, entry_id ASC
''',
      variables: [Variable.withString(shopId), Variable.withString(role.code)],
      readsFrom: {
        partyLedgerEntries,
        financialTransactions,
        ledgerAllocationEvents,
        partyAccounts,
        parties,
      },
    ).get();
    return [
      for (final row in rows)
        AgingChargeRow(
          entryId: row.read<String>('entry_id'),
          partyId: row.read<String>('party_id'),
          partyName: row.read<String>('party_name'),
          openPaise: row.read<int>('open'),
          effectiveAt: _instant.fromSql(row.read<int>('effective_at')),
          dueAt: switch (row.readNullable<int>('due_at')) {
            final ms? => _instant.fromSql(ms),
            null => null,
          },
        ),
    ];
  }

  /// Non-reversed expenses grouped by `category_name_snapshot` in `[fromDate, toDate]`.
  Future<List<ExpenseCategoryTotalRow>> expenseBreakdown({
    required String shopId,
    required String fromDate,
    required String toDate,
  }) async {
    final rows = await customSelect(
      '''
SELECT ex.category_name_snapshot AS category_name,
       SUM(t.amount_paise) AS total,
       COUNT(*) AS cnt
FROM expenses ex
JOIN financial_transactions t ON t.id = ex.transaction_id
WHERE ex.shop_id = ?1
  AND (?2 = '' OR t.business_date >= ?2)
  AND (?3 = '' OR t.business_date <= ?3)
  AND NOT EXISTS (
    SELECT 1 FROM financial_transactions r
    WHERE r.reversal_of_transaction_id = t.id
  )
GROUP BY ex.category_name_snapshot
ORDER BY total DESC, category_name ASC
''',
      variables: [
        Variable.withString(shopId),
        Variable.withString(fromDate),
        Variable.withString(toDate),
      ],
      readsFrom: {expenses, financialTransactions},
    ).get();
    return [
      for (final row in rows)
        ExpenseCategoryTotalRow(
          categoryName: row.read<String>('category_name'),
          totalPaise: row.read<int>('total'),
          entryCount: row.read<int>('cnt'),
        ),
    ];
  }
}

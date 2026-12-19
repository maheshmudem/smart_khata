import 'package:drift/drift.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/database/converters.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';

part 'dashboard_dao.g.dart';

/// Owed and advance totals for one role, in paise.
class RoleTotalsRow {
  const RoleTotalsRow({
    required this.role,
    required this.owedPaise,
    required this.advancePaise,
    required this.accountsWithDues,
    required this.accounts,
  });

  final PartyRole role;
  final int owedPaise;
  final int advancePaise;
  final int accountsWithDues;
  final int accounts;
}

/// One recent ledger or expense line.
class ActivityRow {
  const ActivityRow({
    required this.partyId,
    required this.partyName,
    required this.role,
    required this.type,
    required this.signedPaise,
    required this.effectiveAt,
    this.transactionId = '',
    this.description,
    this.paymentMethod,
    this.isExpense = false,
  });

  final String partyId;
  final String partyName;
  final PartyRole role;
  final TransactionType type;
  final int signedPaise;
  final DateTime effectiveAt;
  final String transactionId;
  final String? description;
  final PaymentMethod? paymentMethod;
  final bool isExpense;
}

/// Aggregated overdue/due-soon bill alert for one active party role.
class OverduePartyAlertRow {
  const OverduePartyAlertRow({
    required this.partyId,
    required this.partyName,
    required this.role,
    required this.openPaise,
    required this.earliestDueAt,
    required this.billCount,
    this.phone,
  });

  final String partyId;
  final String partyName;
  final PartyRole role;
  final int openPaise;
  final DateTime earliestDueAt;
  final int billCount;
  final String? phone;
}

/// Active customer at or above 80% of their credit limit.
class NearCreditLimitRow {
  const NearCreditLimitRow({
    required this.partyId,
    required this.partyName,
    required this.balancePaise,
    required this.limitPaise,
    this.phone,
  });

  final String partyId;
  final String partyName;
  final int balancePaise;
  final int limitPaise;
  final String? phone;
}

/// One business-date aggregate for the 7-day pulse chart.
class DailyTotalsRow {
  const DailyTotalsRow({
    required this.businessDate,
    required this.type,
    required this.totalPaise,
  });

  final String businessDate;
  final TransactionType type;
  final int totalPaise;
}

/// Latest daily cash closing snapshot for one business date.
class TodayClosingRow {
  const TodayClosingRow({
    required this.countedPaise,
    required this.variancePaise,
    required this.revisionNumber,
  });

  final int countedPaise;
  final int variancePaise;
  final int revisionNumber;
}

/// Read-only aggregates for the Home dashboard (FR-REP-001, PRD 9.5).
@DriftAccessor(include: {'../schema/operations.drift'})
class DashboardDao extends DatabaseAccessor<AppDatabase>
    with _$DashboardDaoMixin {
  DashboardDao(super.attachedDatabase);

  static const _roles = CodedEnumConverter<PartyRole>(PartyRole.values);
  static const _types = CodedEnumConverter<TransactionType>(
    TransactionType.values,
  );
  static const _accountTypes = CodedEnumConverter<MoneyAccountType>(
    MoneyAccountType.values,
  );
  static const _methods = CodedEnumConverter<PaymentMethod>(
    PaymentMethod.values,
  );
  static const _instant = EpochMsConverter();

  /// Emits once now and again after any change the dashboard shows.
  Stream<void> changes() async* {
    yield null;
    yield* attachedDatabase
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            shops,
            parties,
            partyAccounts,
            partyLedgerEntries,
            ledgerAllocationEvents,
            financialTransactions,
            moneyAccounts,
            moneyMovements,
            expenses,
            dailyClosings,
          ]),
        )
        .map((_) {});
  }

  /// Totals per role. Each account's balance is summed first, then positive
  /// balances count as owed and negative ones as advance; they are never
  /// netted against each other (PRD 9.5).
  Future<List<RoleTotalsRow>> roleTotals(String shopId) async {
    final rows = await customSelect(
      '''
SELECT role,
       SUM(CASE WHEN balance > 0 THEN balance ELSE 0 END) AS owed,
       SUM(CASE WHEN balance < 0 THEN -balance ELSE 0 END) AS advance,
       SUM(CASE WHEN balance > 0 THEN 1 ELSE 0 END) AS with_dues,
       COUNT(*) AS accounts
FROM (
  SELECT pa.role AS role, COALESCE(SUM(e.amount_paise), 0) AS balance
  FROM party_accounts pa
  LEFT JOIN party_ledger_entries e ON e.party_account_id = pa.id
  WHERE pa.shop_id = ?1
  GROUP BY pa.id, pa.role
)
GROUP BY role
''',
      variables: [Variable.withString(shopId)],
      readsFrom: {partyAccounts, partyLedgerEntries},
    ).get();
    return [
      for (final row in rows)
        RoleTotalsRow(
          role: _roles.fromSql(row.read<String>('role')),
          owedPaise: row.read<int>('owed'),
          advancePaise: row.read<int>('advance'),
          accountsWithDues: row.read<int>('with_dues'),
          accounts: row.read<int>('accounts'),
        ),
    ];
  }

  /// Header totals per transaction type for one business date, excluding
  /// transactions that were reversed and reversal rows themselves.
  Future<Map<TransactionType, int>> dayTotals(
    String shopId,
    String businessDate,
  ) async {
    final rows = await customSelect(
      '''
SELECT t.transaction_type AS type, SUM(t.amount_paise) AS total
FROM financial_transactions t
WHERE t.shop_id = ?1 AND t.business_date = ?2
  AND t.transaction_type <> 'transaction_reversal'
  AND NOT EXISTS (
    SELECT 1 FROM financial_transactions r
    WHERE r.reversal_of_transaction_id = t.id
  )
GROUP BY t.transaction_type
''',
      variables: [
        Variable.withString(shopId),
        Variable.withString(businessDate),
      ],
      readsFrom: {financialTransactions},
    ).get();
    return {
      for (final row in rows)
        _types.fromSql(row.read<String>('type')): row.read<int>('total'),
    };
  }

  /// Header totals per business date and transaction type across an inclusive
  /// ISO date window, excluding reversals and reversed headers.
  Future<List<DailyTotalsRow>> dailyTotalsRange(
    String shopId,
    String fromBusinessDate,
    String toBusinessDate,
  ) async {
    final rows = await customSelect(
      '''
SELECT t.business_date AS bdate,
       t.transaction_type AS type,
       SUM(t.amount_paise) AS total
FROM financial_transactions t
WHERE t.shop_id = ?1
  AND t.business_date >= ?2
  AND t.business_date <= ?3
  AND t.transaction_type <> 'transaction_reversal'
  AND NOT EXISTS (
    SELECT 1 FROM financial_transactions r
    WHERE r.reversal_of_transaction_id = t.id
  )
GROUP BY t.business_date, t.transaction_type
ORDER BY t.business_date ASC
''',
      variables: [
        Variable.withString(shopId),
        Variable.withString(fromBusinessDate),
        Variable.withString(toBusinessDate),
      ],
      readsFrom: {financialTransactions},
    ).get();
    return [
      for (final row in rows)
        DailyTotalsRow(
          businessDate: row.read<String>('bdate'),
          type: _types.fromSql(row.read<String>('type')),
          totalPaise: row.read<int>('total'),
        ),
    ];
  }

  /// The latest party ledger lines and non-reversed shop expenses, newest first.
  Future<List<ActivityRow>> recentActivity(String shopId, int limit) async {
    final rows = await customSelect(
      '''
SELECT * FROM (
  SELECT t.id AS transaction_id,
         p.id AS party_id,
         p.display_name AS name,
         pa.role AS role,
         t.transaction_type AS type,
         e.amount_paise AS amount,
         t.effective_at AS effective_at,
         t.recorded_at AS recorded_at,
         e.id AS sort_id,
         NULLIF(trim(COALESCE(t.description, '')), '') AS description,
         (SELECT mm.payment_method FROM money_movements mm
          WHERE mm.transaction_id = t.id LIMIT 1) AS payment_method,
         0 AS is_expense
  FROM party_ledger_entries e
  JOIN financial_transactions t ON t.id = e.transaction_id
  JOIN party_accounts pa ON pa.id = e.party_account_id
  JOIN parties p ON p.id = pa.party_id
  WHERE e.shop_id = ?1

  UNION ALL

  SELECT t.id AS transaction_id,
         '' AS party_id,
         ex.category_name_snapshot AS name,
         'supplier' AS role,
         t.transaction_type AS type,
         -t.amount_paise AS amount,
         t.effective_at AS effective_at,
         t.recorded_at AS recorded_at,
         ex.id AS sort_id,
         COALESCE(
           NULLIF(trim(COALESCE(ex.note, '')), ''),
           NULLIF(trim(COALESCE(ex.payee, '')), ''),
           NULLIF(trim(COALESCE(t.description, '')), '')
         ) AS description,
         (SELECT mm.payment_method FROM money_movements mm
          WHERE mm.transaction_id = t.id LIMIT 1) AS payment_method,
         1 AS is_expense
  FROM expenses ex
  JOIN financial_transactions t ON t.id = ex.transaction_id
  WHERE ex.shop_id = ?1
    AND NOT EXISTS (
      SELECT 1 FROM financial_transactions r
      WHERE r.reversal_of_transaction_id = t.id
    )
)
ORDER BY effective_at DESC, recorded_at DESC, sort_id DESC
LIMIT ?2
''',
      variables: [Variable.withString(shopId), Variable.withInt(limit)],
      readsFrom: {
        partyLedgerEntries,
        financialTransactions,
        partyAccounts,
        parties,
        expenses,
        moneyMovements,
      },
    ).get();
    return [
      for (final row in rows)
        ActivityRow(
          transactionId: row.read<String>('transaction_id'),
          partyId: row.read<String>('party_id'),
          partyName: row.read<String>('name'),
          role: _roles.fromSql(row.read<String>('role')),
          type: _types.fromSql(row.read<String>('type')),
          signedPaise: row.read<int>('amount'),
          effectiveAt: _instant.fromSql(row.read<int>('effective_at')),
          description: row.readNullable<String>('description'),
          paymentMethod: row.readNullable<String>('payment_method') == null
              ? null
              : _methods.fromSql(row.read<String>('payment_method')),
          isExpense: row.read<int>('is_expense') == 1,
        ),
    ];
  }

  /// Derived balances per [MoneyAccountType]: opening + inflows - outflows.
  Future<Map<MoneyAccountType, int>> moneyAccountBalances(String shopId) async {
    final rows = await customSelect(
      '''
SELECT ma.account_type AS type,
       SUM(ma.opening_balance_paise + COALESCE((
         SELECT SUM(CASE WHEN mm.direction = 'inflow'
                         THEN mm.amount_paise ELSE -mm.amount_paise END)
         FROM money_movements mm
         WHERE mm.money_account_id = ma.id
       ), 0)) AS balance
FROM money_accounts ma
WHERE ma.shop_id = ?1 AND ma.is_active = 1
GROUP BY ma.account_type
''',
      variables: [Variable.withString(shopId)],
      readsFrom: {moneyAccounts, moneyMovements},
    ).get();
    return {
      for (final row in rows)
        _accountTypes.fromSql(row.read<String>('type')): row.read<int>(
          'balance',
        ),
    };
  }

  /// Open customer charges whose `due_at` is strictly before [todayStartUtcMs],
  /// accounting for FIFO allocations and excluding reversed entries.
  Future<({int count, int totalPaise})> overdueCustomerCharges(
    String shopId,
    int todayStartUtcMs,
  ) => _overdueRoleCharges(shopId, todayStartUtcMs, PartyRole.customer);

  /// Open supplier purchase charges whose `due_at` is strictly before
  /// [todayStartUtcMs], strictly separated from customer accounts.
  Future<({int count, int totalPaise})> overdueSupplierCharges(
    String shopId,
    int todayStartUtcMs,
  ) => _overdueRoleCharges(shopId, todayStartUtcMs, PartyRole.supplier);

  Future<({int count, int totalPaise})> _overdueRoleCharges(
    String shopId,
    int todayStartUtcMs,
    PartyRole role,
  ) async {
    final row = await customSelect(
      '''
SELECT COUNT(*) AS cnt, COALESCE(SUM(open_paise), 0) AS total
FROM (
  SELECT e.amount_paise - COALESCE((
    SELECT SUM(CASE WHEN a.event_type = 'allocate'
                    THEN a.amount_paise ELSE -a.amount_paise END)
    FROM ledger_allocation_events a
    WHERE a.target_entry_id = e.id
  ), 0) AS open_paise
  FROM party_ledger_entries e
  JOIN party_accounts pa ON pa.id = e.party_account_id
  WHERE e.shop_id = ?1
    AND pa.role = ?2
    AND e.amount_paise > 0
    AND e.entry_kind <> 'reversal'
    AND e.due_at IS NOT NULL
    AND e.due_at < ?3
    AND NOT EXISTS (
      SELECT 1 FROM financial_transactions r
      WHERE r.reversal_of_transaction_id = e.transaction_id
    )
)
WHERE open_paise > 0
''',
      variables: [
        Variable.withString(shopId),
        Variable.withString(_roles.toSql(role)),
        Variable.withInt(todayStartUtcMs),
      ],
      readsFrom: {
        partyLedgerEntries,
        partyAccounts,
        ledgerAllocationEvents,
        financialTransactions,
      },
    ).getSingle();
    return (count: row.read<int>('cnt'), totalPaise: row.read<int>('total'));
  }

  /// Active parties with open charges due before [cutoffUtcMs], grouped per
  /// account and sorted by largest unpaid amount first.
  Future<List<OverduePartyAlertRow>> duePartyAlerts(
    String shopId, {
    required PartyRole role,
    required int cutoffUtcMs,
    int limit = 4,
  }) async {
    final rows = await customSelect(
      '''
SELECT party_id, name, phone,
       SUM(open_paise) AS total_open,
       MIN(due_at) AS earliest_due,
       COUNT(*) AS bill_count
FROM (
  SELECT p.id AS party_id,
         p.display_name AS name,
         p.primary_phone AS phone,
         e.due_at AS due_at,
         e.amount_paise - COALESCE((
           SELECT SUM(CASE WHEN a.event_type = 'allocate'
                           THEN a.amount_paise ELSE -a.amount_paise END)
           FROM ledger_allocation_events a
           WHERE a.target_entry_id = e.id
         ), 0) AS open_paise
  FROM party_ledger_entries e
  JOIN party_accounts pa ON pa.id = e.party_account_id
  JOIN parties p ON p.id = pa.party_id
  WHERE e.shop_id = ?1
    AND pa.role = ?2
    AND p.status = 'active'
    AND e.amount_paise > 0
    AND e.entry_kind <> 'reversal'
    AND e.due_at IS NOT NULL
    AND e.due_at < ?3
    AND NOT EXISTS (
      SELECT 1 FROM financial_transactions r
      WHERE r.reversal_of_transaction_id = e.transaction_id
    )
)
WHERE open_paise > 0
GROUP BY party_id, name, phone
ORDER BY total_open DESC, earliest_due ASC
LIMIT ?4
''',
      variables: [
        Variable.withString(shopId),
        Variable.withString(_roles.toSql(role)),
        Variable.withInt(cutoffUtcMs),
        Variable.withInt(limit),
      ],
      readsFrom: {
        partyLedgerEntries,
        partyAccounts,
        parties,
        ledgerAllocationEvents,
        financialTransactions,
      },
    ).get();
    return [
      for (final row in rows)
        OverduePartyAlertRow(
          partyId: row.read<String>('party_id'),
          partyName: row.read<String>('name'),
          role: role,
          openPaise: row.read<int>('total_open'),
          earliestDueAt: _instant.fromSql(row.read<int>('earliest_due')),
          billCount: row.read<int>('bill_count'),
          phone: row.readNullable<String>('phone'),
        ),
    ];
  }

  /// Active customers whose derived balance is >= 80% of their credit limit.
  /// Uses pure integer arithmetic in SQLite.
  Future<List<NearCreditLimitRow>> nearCreditLimitCustomers(
    String shopId, {
    int limit = 3,
  }) async {
    final rows = await customSelect(
      '''
SELECT p.id AS party_id,
       p.display_name AS name,
       p.primary_phone AS phone,
       p.customer_credit_limit_paise AS limit_paise,
       COALESCE(SUM(e.amount_paise), 0) AS balance_paise
FROM party_accounts pa
JOIN parties p ON p.id = pa.party_id
LEFT JOIN party_ledger_entries e ON e.party_account_id = pa.id
WHERE pa.shop_id = ?1
  AND pa.role = 'customer'
  AND p.status = 'active'
  AND p.customer_credit_limit_paise IS NOT NULL
  AND p.customer_credit_limit_paise > 0
GROUP BY pa.id, p.id, p.display_name, p.primary_phone, p.customer_credit_limit_paise
HAVING balance_paise > 0
   AND balance_paise * 100 >= limit_paise * 80
ORDER BY (balance_paise * 100 / limit_paise) DESC, balance_paise DESC
LIMIT ?2
''',
      variables: [Variable.withString(shopId), Variable.withInt(limit)],
      readsFrom: {partyAccounts, parties, partyLedgerEntries},
    ).get();
    return [
      for (final row in rows)
        NearCreditLimitRow(
          partyId: row.read<String>('party_id'),
          partyName: row.read<String>('name'),
          balancePaise: row.read<int>('balance_paise'),
          limitPaise: row.read<int>('limit_paise'),
          phone: row.readNullable<String>('phone'),
        ),
    ];
  }

  /// Latest daily cash closing snapshot for [businessDate], or `null` if not
  /// closed yet today. Read-only (Invariant 7 / 12).
  Future<TodayClosingRow?> todayLatestClosing(
    String shopId,
    String businessDate,
  ) async {
    final row = await customSelect(
      '''
SELECT dc.counted_cash_paise AS counted_paise,
       dc.variance_paise AS variance_paise,
       dc.revision_number AS revision_number
FROM daily_closings dc
JOIN money_accounts ma ON ma.id = dc.money_account_id
WHERE dc.shop_id = ?1
  AND dc.business_date = ?2
  AND ma.account_type = 'cash'
ORDER BY dc.revision_number DESC
LIMIT 1
''',
      variables: [
        Variable.withString(shopId),
        Variable.withString(businessDate),
      ],
      readsFrom: {dailyClosings, moneyAccounts},
    ).getSingleOrNull();
    if (row == null) return null;
    return TodayClosingRow(
      countedPaise: row.read<int>('counted_paise'),
      variancePaise: row.read<int>('variance_paise'),
      revisionNumber: row.read<int>('revision_number'),
    );
  }
}

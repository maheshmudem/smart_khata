import 'package:drift/drift.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/database/converters.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';

part 'ledger_dao.g.dart';

/// A ledger entry with an open (unpaid or unapplied) remainder, in paise.
class OpenEntryRow {
  const OpenEntryRow({
    required this.entryId,
    required this.openPaise,
    required this.effectiveAt,
    this.dueAt,
  });

  final String entryId;
  final int openPaise;
  final DateTime effectiveAt;
  final DateTime? dueAt;
}

/// One ledger line with the running balance after it, in paise.
class LedgerLineRow {
  const LedgerLineRow({
    required this.entryId,
    required this.transactionId,
    required this.type,
    required this.amountPaise,
    required this.runningPaise,
    required this.effectiveAt,
    required this.isReversed,
    this.description,
    this.dueAt,
    this.method,
  });

  final String entryId;
  final String transactionId;
  final TransactionType type;
  final int amountPaise;
  final int runningPaise;
  final DateTime effectiveAt;
  final bool isReversed;
  final String? description;
  final DateTime? dueAt;
  final PaymentMethod? method;
}

/// An active allocation event that still has an unreleased remainder.
class ActiveAllocationRow {
  const ActiveAllocationRow({
    required this.eventId,
    required this.partyAccountId,
    required this.sourceEntryId,
    required this.targetEntryId,
    required this.remainingPaise,
  });

  final String eventId;
  final String partyAccountId;
  final String sourceEntryId;
  final String targetEntryId;
  final int remainingPaise;
}

/// One money movement joined with its money account's display name.
class MovementDetailRow {
  const MovementDetailRow({
    required this.moneyAccountId,
    required this.accountName,
    required this.method,
    required this.direction,
    required this.amountPaise,
  });

  final String moneyAccountId;
  final String accountName;
  final PaymentMethod method;
  final MovementDirection direction;
  final int amountPaise;
}

/// Party display identity for a party account.
class PartyAccountPartyRow {
  const PartyAccountPartyRow({
    required this.partyName,
    required this.role,
    this.phone,
  });

  final String partyName;
  final PartyRole role;
  final String? phone;
}

class ExpenseDetailSnapshotRow {
  const ExpenseDetailSnapshotRow({
    required this.categoryName,
    this.payee,
    this.note,
  });

  final String categoryName;
  final String? payee;
  final String? note;
}

/// Ledger postings: allocations, money movements, detail lookup, and reversals.
///
/// Every balance here is derived from `party_ledger_entries` and every open
/// amount from `ledger_allocation_events`; nothing is stored as a total
/// (rule 3).
@DriftAccessor(include: {'../schema/operations.drift'})
class LedgerDao extends DatabaseAccessor<AppDatabase> with _$LedgerDaoMixin {
  LedgerDao(super.attachedDatabase);

  static const _types = CodedEnumConverter<TransactionType>(
    TransactionType.values,
  );
  static const _methods = CodedEnumConverter<PaymentMethod>(
    PaymentMethod.values,
  );
  static const _directions = CodedEnumConverter<MovementDirection>(
    MovementDirection.values,
  );
  static const _roles = CodedEnumConverter<PartyRole>(PartyRole.values);
  static const _instant = EpochMsConverter();

  /// Emits once now and again after any ledger change.
  Stream<void> changes() async* {
    yield null;
    yield* attachedDatabase
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            partyLedgerEntries,
            financialTransactions,
            ledgerAllocationEvents,
            moneyMovements,
          ]),
        )
        .map((_) {});
  }

  /// Charges (positive entries) on [accountId] that are not fully paid and
  /// have not been reversed.
  Future<List<OpenEntryRow>> openCharges(String accountId) => _open(
    accountId,
    sign: '>',
    amount: 'e.amount_paise',
    link: 'target_entry_id',
  );

  /// Settlements (negative entries) on [accountId] with an unapplied part
  /// that have not been reversed: the account's advances.
  Future<List<OpenEntryRow>> openSettlements(String accountId) => _open(
    accountId,
    sign: '<',
    amount: '-e.amount_paise',
    link: 'source_entry_id',
  );

  Future<List<OpenEntryRow>> _open(
    String accountId, {
    required String sign,
    required String amount,
    required String link,
  }) async {
    final rows = await customSelect(
      '''
SELECT * FROM (
  SELECT e.id AS entry_id, e.due_at AS due_at, t.effective_at AS effective_at,
         $amount - COALESCE((
           SELECT SUM(CASE WHEN a.event_type = 'allocate'
                           THEN a.amount_paise ELSE -a.amount_paise END)
           FROM ledger_allocation_events a WHERE a.$link = e.id), 0) AS open
  FROM party_ledger_entries e
  JOIN financial_transactions t ON t.id = e.transaction_id
  WHERE e.party_account_id = ?1
    AND e.amount_paise $sign 0
    AND e.entry_kind <> 'reversal'
    AND NOT EXISTS (
      SELECT 1 FROM financial_transactions r
      WHERE r.reversal_of_transaction_id = e.transaction_id
    )
)
WHERE open > 0
''',
      variables: [Variable.withString(accountId)],
      readsFrom: {
        partyLedgerEntries,
        financialTransactions,
        ledgerAllocationEvents,
      },
    ).get();
    return [
      for (final row in rows)
        OpenEntryRow(
          entryId: row.read<String>('entry_id'),
          openPaise: row.read<int>('open'),
          effectiveAt: _instant.fromSql(row.read<int>('effective_at')),
          dueAt: switch (row.readNullable<int>('due_at')) {
            final ms? => _instant.fromSql(ms),
            null => null,
          },
        ),
    ];
  }

  /// The account's balance: the sum of its signed entries.
  Future<int> balanceOf(String accountId) async {
    final row = await customSelect(
      'SELECT COALESCE(SUM(amount_paise), 0) AS balance '
      'FROM party_ledger_entries WHERE party_account_id = ?1',
      variables: [Variable.withString(accountId)],
      readsFrom: {partyLedgerEntries},
    ).getSingle();
    return row.read<int>('balance');
  }

  /// The newest [limit] lines, newest first, each with the running balance
  /// computed over the whole account in ledger order (schema 5.5).
  Future<List<LedgerLineRow>> ledgerLines(String accountId, int limit) async {
    final rows = await customSelect(
      '''
SELECT * FROM (
  SELECT e.id AS entry_id, e.transaction_id AS txn_id,
         t.transaction_type AS type,
         e.amount_paise AS amount, t.effective_at AS effective_at,
         t.recorded_at AS recorded_at, t.description AS description,
         e.due_at AS due_at,
         EXISTS(
           SELECT 1 FROM financial_transactions r
           WHERE r.reversal_of_transaction_id = t.id
         ) AS is_reversed,
         (SELECT m.payment_method FROM money_movements m
          WHERE m.transaction_id = t.id ORDER BY m.id LIMIT 1) AS method,
         SUM(e.amount_paise) OVER (
           ORDER BY t.effective_at, t.recorded_at, e.id
           ROWS UNBOUNDED PRECEDING) AS running
  FROM party_ledger_entries e
  JOIN financial_transactions t ON t.id = e.transaction_id
  WHERE e.party_account_id = ?1
)
ORDER BY effective_at DESC, recorded_at DESC, entry_id DESC
LIMIT ?2
''',
      variables: [Variable.withString(accountId), Variable.withInt(limit)],
      readsFrom: {partyLedgerEntries, financialTransactions, moneyMovements},
    ).get();
    return [
      for (final row in rows)
        LedgerLineRow(
          entryId: row.read<String>('entry_id'),
          transactionId: row.read<String>('txn_id'),
          type: _types.fromSql(row.read<String>('type')),
          amountPaise: row.read<int>('amount'),
          runningPaise: row.read<int>('running'),
          effectiveAt: _instant.fromSql(row.read<int>('effective_at')),
          isReversed: row.read<int>('is_reversed') != 0,
          description: row.readNullable<String>('description'),
          dueAt: switch (row.readNullable<int>('due_at')) {
            final ms? => _instant.fromSql(ms),
            null => null,
          },
          method: switch (row.readNullable<String>('method')) {
            final code? => _methods.fromSql(code),
            null => null,
          },
        ),
    ];
  }

  /// Looks up a single financial transaction header inside [shopId].
  Future<FinancialTransaction?> transactionById(
    String transactionId,
    String shopId,
  ) =>
      (select(financialTransactions)..where(
            (t) => t.id.equals(transactionId) & t.shopId.equals(shopId),
          ))
          .getSingleOrNull();

  /// Returns the reversal transaction ID for [sourceTransactionId], if any.
  Future<String?> reversalIdFor(String sourceTransactionId) async {
    final row =
        await (select(financialTransactions)..where(
              (t) => t.reversalOfTransactionId.equals(sourceTransactionId),
            ))
            .getSingleOrNull();
    return row?.id;
  }

  /// Ledger entries belonging to [transactionId].
  Future<List<PartyLedgerEntry>> ledgerEntriesFor(String transactionId) =>
      (select(
        partyLedgerEntries,
      )..where((e) => e.transactionId.equals(transactionId))).get();

  /// Money movements for [transactionId] joined with their money account names.
  Future<List<MovementDetailRow>> movementsFor(String transactionId) async {
    final rows = await customSelect(
      '''
SELECT m.money_account_id AS account_id, ma.name AS account_name,
       m.payment_method AS method, m.direction AS direction,
       m.amount_paise AS amount
FROM money_movements m
JOIN money_accounts ma ON ma.id = m.money_account_id
WHERE m.transaction_id = ?1
ORDER BY m.id ASC
''',
      variables: [Variable.withString(transactionId)],
      readsFrom: {moneyMovements, moneyAccounts},
    ).get();
    return [
      for (final row in rows)
        MovementDetailRow(
          moneyAccountId: row.read<String>('account_id'),
          accountName: row.read<String>('account_name'),
          method: _methods.fromSql(row.read<String>('method')),
          direction: _directions.fromSql(row.read<String>('direction')),
          amountPaise: row.read<int>('amount'),
        ),
    ];
  }

  /// All active `allocate` events referencing [entryId] (as source OR target)
  /// that still have an unreleased remainder > 0 (schema §9 Reversal).
  Future<List<ActiveAllocationRow>> activeAllocationsForEntry(
    String entryId,
  ) async {
    final rows = await customSelect(
      '''
SELECT * FROM (
  SELECT a.id AS event_id, a.party_account_id AS account_id,
         a.source_entry_id AS source_id, a.target_entry_id AS target_id,
         a.amount_paise - COALESCE((
           SELECT SUM(r.amount_paise)
           FROM ledger_allocation_events r
           WHERE r.event_type = 'release' AND r.reverses_event_id = a.id
         ), 0) AS remaining
  FROM ledger_allocation_events a
  WHERE a.event_type = 'allocate'
    AND (a.source_entry_id = ?1 OR a.target_entry_id = ?1)
)
WHERE remaining > 0
ORDER BY event_id ASC
''',
      variables: [Variable.withString(entryId)],
      readsFrom: {ledgerAllocationEvents},
    ).get();
    return [
      for (final row in rows)
        ActiveAllocationRow(
          eventId: row.read<String>('event_id'),
          partyAccountId: row.read<String>('account_id'),
          sourceEntryId: row.read<String>('source_id'),
          targetEntryId: row.read<String>('target_id'),
          remainingPaise: row.read<int>('remaining'),
        ),
    ];
  }

  /// Resolves the party's display name, phone, and role for [partyAccountId].
  Future<PartyAccountPartyRow?> partyForAccount(String partyAccountId) async {
    final row = await customSelect(
      '''
SELECT p.display_name AS name, p.primary_phone AS phone, pa.role AS role
FROM party_accounts pa
JOIN parties p ON p.id = pa.party_id
WHERE pa.id = ?1
''',
      variables: [Variable.withString(partyAccountId)],
      readsFrom: {partyAccounts, parties},
    ).getSingleOrNull();
    if (row == null) return null;
    return PartyAccountPartyRow(
      partyName: row.read<String>('name'),
      role: _roles.fromSql(row.read<String>('role')),
      phone: row.readNullable<String>('phone'),
    );
  }

  /// Exact derived running balance of [accountId] up to and including [entryId]
  /// in canonical ledger order (`effective_at, recorded_at, entry.id`).
  Future<int> balanceUpToEntry(
    String accountId, {
    required DateTime effectiveAt,
    required DateTime recordedAt,
    required String entryId,
  }) async {
    final effMs = _instant.toSql(effectiveAt);
    final recMs = _instant.toSql(recordedAt);
    final row = await customSelect(
      '''
SELECT COALESCE(SUM(e.amount_paise), 0) AS balance
FROM party_ledger_entries e
JOIN financial_transactions t ON t.id = e.transaction_id
WHERE e.party_account_id = ?1
  AND (
    t.effective_at < ?2
    OR (t.effective_at = ?2 AND t.recorded_at < ?3)
    OR (t.effective_at = ?2 AND t.recorded_at = ?3 AND e.id <= ?4)
  )
''',
      variables: [
        Variable.withString(accountId),
        Variable.withInt(effMs),
        Variable.withInt(recMs),
        Variable.withString(entryId),
      ],
      readsFrom: {partyLedgerEntries, financialTransactions},
    ).getSingle();
    return row.read<int>('balance');
  }

  /// Expense category, payee, and note attached to [transactionId], if any.
  Future<ExpenseDetailSnapshotRow?> expenseForTransaction(
    String transactionId,
  ) async {
    final row = await customSelect(
      '''
SELECT category_name_snapshot AS category_name, payee, note
FROM expenses
WHERE transaction_id = ?1
LIMIT 1
''',
      variables: [Variable.withString(transactionId)],
      readsFrom: {expenses},
    ).getSingleOrNull();
    if (row == null) return null;
    return ExpenseDetailSnapshotRow(
      categoryName: row.read<String>('category_name'),
      payee: row.readNullable<String>('payee'),
      note: row.readNullable<String>('note'),
    );
  }

  /// The first active money account of one of [types] in [shopId].
  Future<String?> moneyAccountOf(
    String shopId,
    List<MoneyAccountType> types,
  ) async {
    final row =
        await (select(moneyAccounts)
              ..where(
                (t) =>
                    t.shopId.equals(shopId) &
                    t.isActive.equals(true) &
                    t.accountType.isIn([for (final type in types) type.code]),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
              ..limit(1))
            .getSingleOrNull();
    return row?.id;
  }

  Future<void> insertMoneyAccount(MoneyAccountsCompanion row) =>
      into(moneyAccounts).insert(row);

  Future<void> insertAllocation(LedgerAllocationEventsCompanion row) =>
      into(ledgerAllocationEvents).insert(row);

  Future<void> insertMovement(MoneyMovementsCompanion row) =>
      into(moneyMovements).insert(row);
}

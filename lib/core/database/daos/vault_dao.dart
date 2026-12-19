import 'package:drift/drift.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/database/converters.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';

part 'vault_dao.g.dart';

/// Database operations for Backup Vault (`backup_history`), Audit Trail
/// (`audit_logs`), CA CSV Export, and Universal Counter Transaction Search.
@DriftAccessor(
  include: {
    '../schema/parties.drift',
    '../schema/ledger.drift',
    '../schema/money.drift',
    '../schema/operations.drift',
  },
)
class VaultDao extends DatabaseAccessor<AppDatabase> with _$VaultDaoMixin {
  VaultDao(super.attachedDatabase);

  static const _instant = EpochMsConverter();
  static const _txTypes = CodedEnumConverter<TransactionType>(
    TransactionType.values,
  );
  static const _roles = CodedEnumConverter<PartyRole>(PartyRole.values);
  static const _methods = CodedEnumConverter<PaymentMethod>(
    PaymentMethod.values,
  );
  static const _directions = CodedEnumConverter<MovementDirection>(
    MovementDirection.values,
  );

  /// Inserts an immutable backup metadata record into `backup_history`.
  Future<void> insertBackupHistory(BackupHistoryCompanion row) =>
      into(backupHistory).insert(row);

  /// Watches backup history newest-first for [shopId].
  Stream<List<BackupHistoryData>> watchBackupHistory(String shopId) =>
      (select(backupHistory)
            ..where((t) => t.shopId.equals(shopId))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  /// Watches current live record counts across parties, transactions,
  /// expenses, and daily closings for [shopId].
  Stream<ShopRecordCountRow> watchCounts(String shopId) {
    return customSelect(
      '''
SELECT
  (SELECT COUNT(*) FROM parties WHERE shop_id = ?1 AND status = 'active') AS parties,
  (SELECT COUNT(*) FROM financial_transactions WHERE shop_id = ?1) AS transactions,
  (SELECT COUNT(*) FROM expenses WHERE shop_id = ?1) AS expenses,
  (SELECT COUNT(*) FROM daily_closings WHERE shop_id = ?1) AS closings
''',
      variables: [Variable.withString(shopId)],
      readsFrom: {parties, financialTransactions, expenses, dailyClosings},
    ).watchSingle().map(
      (row) => ShopRecordCountRow(
        parties: row.read<int>('parties'),
        transactions: row.read<int>('transactions'),
        expenses: row.read<int>('expenses'),
        dailyClosings: row.read<int>('closings'),
      ),
    );
  }

  /// One-shot live record counts for [shopId].
  Future<ShopRecordCountRow> readCounts(String shopId) async {
    final row = await customSelect(
      '''
SELECT
  (SELECT COUNT(*) FROM parties WHERE shop_id = ?1 AND status = 'active') AS parties,
  (SELECT COUNT(*) FROM financial_transactions WHERE shop_id = ?1) AS transactions,
  (SELECT COUNT(*) FROM expenses WHERE shop_id = ?1) AS expenses,
  (SELECT COUNT(*) FROM daily_closings WHERE shop_id = ?1) AS closings
''',
      variables: [Variable.withString(shopId)],
      readsFrom: {parties, financialTransactions, expenses, dailyClosings},
    ).getSingle();
    return ShopRecordCountRow(
      parties: row.read<int>('parties'),
      transactions: row.read<int>('transactions'),
      expenses: row.read<int>('expenses'),
      dailyClosings: row.read<int>('closings'),
    );
  }

  /// Exports a consistent, WAL-safe SQLite snapshot file at [destinationPath].
  Future<void> vacuumInto(String destinationPath) => customStatement(
    'VACUUM INTO ?',
    [destinationPath],
  );

  /// Watches immutable `audit_logs` rows newest-first for [shopId].
  Stream<List<AuditLog>> watchAuditLogs(String shopId, {int limit = 150}) =>
      (select(auditLogs)
            ..where((t) => t.shopId.equals(shopId))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
            ..limit(limit))
          .watch();

  /// Chronological rows for CA / Accountant CSV export (optionally date-ranged).
  Future<List<CsvLedgerRow>> readCsvRows(
    String shopId, {
    DateTime? fromInclusive,
    DateTime? toExclusive,
  }) async {
    final whereExtra = StringBuffer();
    final vars = <Variable<Object>>[Variable.withString(shopId)];
    if (fromInclusive != null) {
      vars.add(Variable.withInt(_instant.toSql(fromInclusive)));
      whereExtra.write(' AND t.effective_at >= ?${vars.length}');
    }
    if (toExclusive != null) {
      vars.add(Variable.withInt(_instant.toSql(toExclusive)));
      whereExtra.write(' AND t.effective_at < ?${vars.length}');
    }
    final rows = await customSelect(
      '''
SELECT
  t.id AS id,
  t.business_date AS business_date,
  t.effective_at AS effective_at,
  t.transaction_type AS tx_type,
  t.amount_paise AS amount,
  t.reference_number AS ref_no,
  t.description AS description,
  EXISTS(
    SELECT 1 FROM financial_transactions r
    WHERE r.reversal_of_transaction_id = t.id
  ) AS is_reversed,
  p.display_name AS party_name,
  pa.role AS party_role,
  e.category_name_snapshot AS expense_cat,
  (
    SELECT m.payment_method FROM money_movements m
    WHERE m.transaction_id = t.id
    ORDER BY m.id ASC LIMIT 1
  ) AS method,
  (
    SELECT m.direction FROM money_movements m
    WHERE m.transaction_id = t.id
    ORDER BY m.id ASC LIMIT 1
  ) AS direction
FROM financial_transactions t
LEFT JOIN party_accounts pa ON pa.id = t.party_account_id
LEFT JOIN parties p ON p.id = pa.party_id
LEFT JOIN expenses e ON e.transaction_id = t.id
WHERE t.shop_id = ?1$whereExtra
ORDER BY t.effective_at DESC, t.recorded_at DESC, t.id DESC
''',
      variables: vars,
      readsFrom: {
        financialTransactions,
        partyAccounts,
        parties,
        expenses,
        moneyMovements,
      },
    ).get();

    return [
      for (final row in rows)
        CsvLedgerRow(
          transactionId: row.read<String>('id'),
          businessDate: row.read<String>('business_date'),
          effectiveAt: _instant.fromSql(row.read<int>('effective_at')),
          type: _txTypes.fromSql(row.read<String>('tx_type')),
          amountPaise: row.read<int>('amount'),
          isReversed: row.read<int>('is_reversed') != 0,
          partyName: row.readNullable<String>('party_name'),
          partyRole: switch (row.readNullable<String>('party_role')) {
            final r? => _roles.fromSql(r),
            null => null,
          },
          expenseCategory: row.readNullable<String>('expense_cat'),
          paymentMethod: switch (row.readNullable<String>('method')) {
            final m? => _methods.fromSql(m),
            null => null,
          },
          direction: switch (row.readNullable<String>('direction')) {
            final d? => _directions.fromSql(d),
            null => null,
          },
          referenceNumber: row.readNullable<String>('ref_no'),
          description: row.readNullable<String>('description'),
        ),
    ];
  }

  /// Searches posted transactions by UTR/Ref No., voucher code suffix,
  /// description, party/category name, or exact rupee amount.
  Future<List<TransactionSearchRow>> searchTransactions(
    String shopId, {
    required String query,
    int? exactPaise,
    int limit = 25,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final like = '%${trimmed.toLowerCase()}%';
    // Support searching full voucher codes like `SK-261218-D3F7` by matching
    // either the raw query or the last hyphen-segment against transaction id.
    final lastSegment = trimmed.contains('-')
        ? trimmed.split('-').last.trim().toLowerCase()
        : trimmed.toLowerCase();
    final idLike = '%$lastSegment%';

    final vars = <Variable<Object>>[
      Variable.withString(shopId),
      Variable.withString(like),
      Variable.withString(idLike),
      Variable.withInt(limit),
    ];
    final amountClause = exactPaise != null ? ' OR t.amount_paise = ?5' : '';
    if (exactPaise != null) {
      vars.add(Variable.withInt(exactPaise));
    }

    final rows = await customSelect(
      '''
SELECT
  t.id AS id,
  t.business_date AS business_date,
  t.effective_at AS effective_at,
  t.transaction_type AS tx_type,
  t.amount_paise AS amount,
  t.reference_number AS ref_no,
  t.description AS description,
  EXISTS(
    SELECT 1 FROM financial_transactions r
    WHERE r.reversal_of_transaction_id = t.id
  ) AS is_reversed,
  p.display_name AS party_name,
  pa.role AS party_role,
  e.category_name_snapshot AS expense_cat,
  (
    SELECT m.payment_method FROM money_movements m
    WHERE m.transaction_id = t.id
    ORDER BY m.id ASC LIMIT 1
  ) AS method
FROM financial_transactions t
LEFT JOIN party_accounts pa ON pa.id = t.party_account_id
LEFT JOIN parties p ON p.id = pa.party_id
LEFT JOIN expenses e ON e.transaction_id = t.id
WHERE t.shop_id = ?1
  AND (
    LOWER(COALESCE(t.reference_number, '')) LIKE ?2
    OR LOWER(COALESCE(t.description, '')) LIKE ?2
    OR LOWER(COALESCE(p.display_name, '')) LIKE ?2
    OR LOWER(COALESCE(e.category_name_snapshot, '')) LIKE ?2
    OR LOWER(t.id) LIKE ?3
    OR LOWER(t.business_date) LIKE ?2$amountClause
  )
ORDER BY t.effective_at DESC, t.recorded_at DESC
LIMIT ?4
''',
      variables: vars,
      readsFrom: {
        financialTransactions,
        partyAccounts,
        parties,
        expenses,
        moneyMovements,
      },
    ).get();

    return [
      for (final row in rows)
        TransactionSearchRow(
          transactionId: row.read<String>('id'),
          businessDate: row.read<String>('business_date'),
          effectiveAt: _instant.fromSql(row.read<int>('effective_at')),
          type: _txTypes.fromSql(row.read<String>('tx_type')),
          amountPaise: row.read<int>('amount'),
          isReversed: row.read<int>('is_reversed') != 0,
          partyName: row.readNullable<String>('party_name'),
          partyRole: switch (row.readNullable<String>('party_role')) {
            final r? => _roles.fromSql(r),
            null => null,
          },
          expenseCategory: row.readNullable<String>('expense_cat'),
          paymentMethod: switch (row.readNullable<String>('method')) {
            final m? => _methods.fromSql(m),
            null => null,
          },
          referenceNumber: row.readNullable<String>('ref_no'),
          description: row.readNullable<String>('description'),
        ),
    ];
  }
}

final class ShopRecordCountRow {
  const ShopRecordCountRow({
    required this.parties,
    required this.transactions,
    required this.expenses,
    required this.dailyClosings,
  });

  final int parties;
  final int transactions;
  final int expenses;
  final int dailyClosings;
}

final class CsvLedgerRow {
  const CsvLedgerRow({
    required this.transactionId,
    required this.businessDate,
    required this.effectiveAt,
    required this.type,
    required this.amountPaise,
    required this.isReversed,
    this.partyName,
    this.partyRole,
    this.expenseCategory,
    this.paymentMethod,
    this.direction,
    this.referenceNumber,
    this.description,
  });

  final String transactionId;
  final String businessDate;
  final DateTime effectiveAt;
  final TransactionType type;
  final int amountPaise;
  final bool isReversed;
  final String? partyName;
  final PartyRole? partyRole;
  final String? expenseCategory;
  final PaymentMethod? paymentMethod;
  final MovementDirection? direction;
  final String? referenceNumber;
  final String? description;
}

final class TransactionSearchRow {
  const TransactionSearchRow({
    required this.transactionId,
    required this.businessDate,
    required this.effectiveAt,
    required this.type,
    required this.amountPaise,
    required this.isReversed,
    this.partyName,
    this.partyRole,
    this.expenseCategory,
    this.paymentMethod,
    this.referenceNumber,
    this.description,
  });

  final String transactionId;
  final String businessDate;
  final DateTime effectiveAt;
  final TransactionType type;
  final int amountPaise;
  final bool isReversed;
  final String? partyName;
  final PartyRole? partyRole;
  final String? expenseCategory;
  final PaymentMethod? paymentMethod;
  final String? referenceNumber;
  final String? description;
}

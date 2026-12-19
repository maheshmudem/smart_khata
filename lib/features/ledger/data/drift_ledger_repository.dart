import 'package:drift/drift.dart' show Value;
import 'package:smart_khata/core/database/app_database.dart' as db;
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
import 'package:smart_khata/features/ledger/domain/allocation.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';

/// [LedgerRepository] that posts credit, purchases and payments following
/// the atomic write contracts of schema 9.
final class DriftLedgerRepository implements LedgerRepository {
  const DriftLedgerRepository({
    required this._database,
    required this._ledger,
    required this._parties,
    required this._shops,
    required this._clock,
    required this._ids,
    required this._logger,
  });

  /// Stored name of the account UPI and bank transfers land in (ADR-023).
  static const String bankAccountName = 'Bank & UPI';

  final db.AppDatabase _database;
  final LedgerDao _ledger;
  final PartiesDao _parties;
  final ShopDao _shops;
  final Clock _clock;
  final IdGenerator _ids;
  final AppLogger _logger;

  @override
  Stream<Result<List<LedgerLine>>> watchLedger(String accountId, int limit) =>
      guardStream(
        _ledger.changes().asyncMap((_) async {
          final rows = await _ledger.ledgerLines(accountId, limit);
          return [
            for (final row in rows)
              LedgerLine(
                entryId: row.entryId,
                transactionId: row.transactionId,
                type: row.type,
                signedAmount: Money.fromPaise(row.amountPaise),
                runningBalance: Money.fromPaise(row.runningPaise),
                effectiveAt: row.effectiveAt,
                isReversed: row.isReversed,
                description: row.description,
                dueAt: row.dueAt,
                method: row.method,
              ),
          ];
        }),
        logger: _logger,
        operation: 'ledger.watch',
      );

  @override
  Future<Result<PostedEntry>> post(EntryPosting posting) => guard(
    () => _database.transaction(() async {
      // 1. Idempotency: a retry or double tap posts once (FR-PAY-006).
      if (await _parties.operationExists(posting.operationId)) {
        throw const FailureException(DuplicateOperationFailure());
      }

      // 2. The account must be in this shop, have the entry's role and
      //    belong to an active party.
      final shop = await _shops.currentShop();
      if (shop == null) throw const FailureException(NotFoundFailure('shop'));
      final context = await _parties.accountContext(
        posting.accountId,
        shop.id,
      );
      if (context == null || context.role != posting.type.role) {
        throw const FailureException(NotFoundFailure('party_account'));
      }
      if (context.partyStatus == PartyStatus.archived) {
        throw const FailureException(
          BusinessRuleFailure(BusinessRule.partyArchived),
        );
      }

      final now = _clock.nowUtc();
      final effectiveAt = posting.effectiveAt ?? now;
      final businessDate = BusinessDate.fromInstant(
        effectiveAt,
        ShopTimeZone.resolve(shop.timeZone),
      );

      // 3. Header: the amount is always positive; direction is carried by
      //    the signed entry and the movement.
      final transactionId = _ids.newId();
      await _parties.insertTransaction(
        db.FinancialTransactionsCompanion.insert(
          id: transactionId,
          shopId: shop.id,
          partyAccountId: Value(posting.accountId),
          transactionType: posting.type.transactionType,
          amountPaise: posting.amount.paise,
          effectiveAt: effectiveAt,
          recordedAt: now,
          businessDate: businessDate.toIso(),
          description: Value(posting.description),
          referenceNumber: Value(posting.referenceNumber),
          operationId: posting.operationId,
          createdAt: now,
        ),
      );

      // 4. The signed ledger entry.
      final entryId = _ids.newId();
      await _parties.insertLedgerEntry(
        db.PartyLedgerEntriesCompanion.insert(
          id: entryId,
          shopId: shop.id,
          partyAccountId: posting.accountId,
          transactionId: transactionId,
          entryKind: posting.type.entryKind,
          amountPaise: posting.signedAmount.paise,
          dueAt: Value(posting.dueAt),
          createdAt: now,
        ),
      );

      // 5. Allocations, oldest first. A payment settles open charges; a
      //    new charge uses up any advance the account holds. Whatever is
      //    left over stays on the ledger as an advance or a due.
      await _allocate(shop.id, posting, entryId, now);

      // 6. Money moves only for a payment (schema 4).
      final direction = posting.type.movement;
      final method = posting.method;
      if (direction != null && method != null) {
        await _ledger.insertMovement(
          db.MoneyMovementsCompanion.insert(
            id: _ids.newId(),
            shopId: shop.id,
            transactionId: transactionId,
            moneyAccountId: await _moneyAccountFor(shop.id, method, now),
            paymentMethod: method,
            direction: direction,
            amountPaise: posting.amount.paise,
            referenceNumber: Value(posting.referenceNumber),
            createdAt: now,
          ),
        );
      }

      // 7. Audit, then commit.
      await _parties.insertAudit(
        db.AuditLogsCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          entityType: 'financial_transaction',
          entityId: transactionId,
          action: '${posting.type.transactionType.code}_posted',
          createdAt: now,
        ),
      );
      return PostedEntry(
        transactionId: transactionId,
        balanceAfter: Money.fromPaise(
          await _ledger.balanceOf(posting.accountId),
        ),
      );
    }),
    logger: _logger,
    operation: 'ledger.post',
  );

  Future<void> _allocate(
    String shopId,
    EntryPosting posting,
    String entryId,
    DateTime now,
  ) async {
    final isCharge = posting.type.isCharge;
    final openRows = isCharge
        ? await _ledger.openSettlements(posting.accountId)
        : await _ledger.openCharges(posting.accountId);
    final shares = allocateOldestFirst(posting.amount, [
      for (final row in openRows)
        if (row.entryId != entryId)
          OpenItem(
            entryId: row.entryId,
            open: Money.fromPaise(row.openPaise),
            effectiveAt: row.effectiveAt,
            dueAt: row.dueAt,
          ),
    ]);
    for (final share in shares) {
      // Source is always the settlement (negative), target the charge
      // (positive); the allocation trigger checks both and the caps.
      await _ledger.insertAllocation(
        db.LedgerAllocationEventsCompanion.insert(
          id: _ids.newId(),
          shopId: shopId,
          partyAccountId: posting.accountId,
          sourceEntryId: isCharge ? share.entryId : entryId,
          targetEntryId: isCharge ? entryId : share.entryId,
          eventType: AllocationEventType.allocate,
          amountPaise: share.amount.paise,
          createdAt: now,
        ),
      );
    }
  }

  /// Cash goes to the Cash account; UPI and bank transfers to the bank
  /// account, created on first use (ADR-023).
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
        name: isCash ? 'Cash' : bankAccountName,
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

  @override
  Future<Result<TransactionDetail?>> getTransactionDetail(
    String transactionId,
  ) => guard(
    () async {
      final shop = await _shops.currentShop();
      if (shop == null) return null;
      final tx = await _ledger.transactionById(transactionId, shop.id);
      if (tx == null) return null;

      final reversedById = await _ledger.reversalIdFor(tx.id);
      final entries = await _ledger.ledgerEntriesFor(tx.id);
      final entry = entries.firstOrNull;
      final movements = await _ledger.movementsFor(tx.id);

      String? partyName;
      PartyRole? partyRole;
      String? partyPhone;
      Money? balanceBefore;
      Money? balanceAfter;
      if (tx.partyAccountId case final accountId?) {
        final party = await _ledger.partyForAccount(accountId);
        partyName = party?.partyName;
        partyRole = party?.role;
        partyPhone = party?.phone;
        if (entry != null) {
          final afterPaise = await _ledger.balanceUpToEntry(
            accountId,
            effectiveAt: tx.effectiveAt,
            recordedAt: tx.recordedAt,
            entryId: entry.id,
          );
          balanceAfter = Money.fromPaise(afterPaise);
          balanceBefore = Money.fromPaise(afterPaise - entry.amountPaise);
        }
      }

      final expenseInfo = tx.transactionType == TransactionType.expense
          ? await _ledger.expenseForTransaction(tx.id)
          : null;

      var allocations = TransactionAllocationSummary.empty;
      if (entry != null) {
        final active = await _ledger.activeAllocationsForEntry(entry.id);
        final sumPaise = active.fold<int>(0, (s, r) => s + r.remainingPaise);
        allocations = TransactionAllocationSummary(
          activeCount: active.length,
          activeAllocated: Money.fromPaise(sumPaise),
        );
      }

      return TransactionDetail(
        transactionId: tx.id,
        type: tx.transactionType,
        amount: Money.fromPaise(tx.amountPaise),
        effectiveAt: tx.effectiveAt,
        recordedAt: tx.recordedAt,
        businessDate: tx.businessDate,
        isReversed: reversedById != null,
        reversedByTransactionId: reversedById,
        reversalOfTransactionId: tx.reversalOfTransactionId,
        partyName: partyName,
        partyRole: partyRole,
        partyPhone: partyPhone,
        signedLedgerAmount: entry == null
            ? null
            : Money.fromPaise(entry.amountPaise),
        balanceBefore: balanceBefore,
        balanceAfter: balanceAfter,
        dueAt: entry?.dueAt,
        description: tx.description ?? expenseInfo?.note,
        referenceNumber: tx.referenceNumber,
        expenseCategoryName: expenseInfo?.categoryName,
        expensePayee: expenseInfo?.payee,
        shopName: shop.name,
        shopOwner: shop.ownerName,
        shopPhone: shop.phone,
        shopLocality: shop.locality ?? shop.address,
        allocations: allocations,
        movements: [
          for (final m in movements)
            TransactionMovementInfo(
              accountName: m.accountName,
              method: m.method,
              direction: m.direction,
              amount: Money.fromPaise(m.amountPaise),
            ),
        ],
      );
    },
    logger: _logger,
    operation: 'ledger.detail',
  );

  @override
  Future<Result<String>> reverse(ReverseTransactionCommand command) => guard(
    () => _database.transaction(() async {
      // 1. Idempotency check.
      if (await _parties.operationExists(command.operationId)) {
        throw const FailureException(DuplicateOperationFailure());
      }

      // 2. Verify source transaction exists and can be reversed once.
      final shop = await _shops.currentShop();
      if (shop == null) throw const FailureException(NotFoundFailure('shop'));
      final source = await _ledger.transactionById(
        command.transactionId,
        shop.id,
      );
      if (source == null) {
        throw const FailureException(NotFoundFailure('financial_transaction'));
      }
      if (source.transactionType == TransactionType.transactionReversal ||
          source.reversalOfTransactionId != null) {
        throw const FailureException(
          BusinessRuleFailure(BusinessRule.cannotReverseReversal),
        );
      }
      if (await _ledger.reversalIdFor(source.id) != null) {
        throw const FailureException(
          BusinessRuleFailure(BusinessRule.alreadyReversed),
        );
      }

      final reason = command.reason.trim();
      if (reason.isEmpty) {
        throw const FailureException(
          BusinessRuleFailure(BusinessRule.reasonRequired),
        );
      }

      final now = _clock.nowUtc();
      final businessDate = BusinessDate.fromInstant(
        now,
        ShopTimeZone.resolve(shop.timeZone),
      );

      // 3. Release every active allocation linked to source ledger entry(ies).
      final entries = await _ledger.ledgerEntriesFor(source.id);
      for (final entry in entries) {
        final active = await _ledger.activeAllocationsForEntry(entry.id);
        for (final alloc in active) {
          await _ledger.insertAllocation(
            db.LedgerAllocationEventsCompanion.insert(
              id: _ids.newId(),
              shopId: shop.id,
              partyAccountId: alloc.partyAccountId,
              sourceEntryId: alloc.sourceEntryId,
              targetEntryId: alloc.targetEntryId,
              eventType: AllocationEventType.release,
              amountPaise: alloc.remainingPaise,
              reversesEventId: Value(alloc.eventId),
              createdAt: now,
            ),
          );
        }
      }

      // 4. Insert reversal transaction header referencing source.
      final reversalId = _ids.newId();
      await _parties.insertTransaction(
        db.FinancialTransactionsCompanion.insert(
          id: reversalId,
          shopId: shop.id,
          partyAccountId: Value(source.partyAccountId),
          transactionType: TransactionType.transactionReversal,
          amountPaise: source.amountPaise,
          effectiveAt: now,
          recordedAt: now,
          businessDate: businessDate.toIso(),
          description: Value(reason),
          operationId: command.operationId,
          reversalOfTransactionId: Value(source.id),
          createdAt: now,
        ),
      );

      // 5. Insert exact opposite party ledger entry (if source affected one).
      for (final entry in entries) {
        await _parties.insertLedgerEntry(
          db.PartyLedgerEntriesCompanion.insert(
            id: _ids.newId(),
            shopId: shop.id,
            partyAccountId: entry.partyAccountId,
            transactionId: reversalId,
            entryKind: LedgerEntryKind.reversal,
            amountPaise: -entry.amountPaise,
            createdAt: now,
          ),
        );
      }

      // 6. Insert exact opposite money movements (if source moved money).
      final movements = await _ledger.movementsFor(source.id);
      for (final m in movements) {
        await _ledger.insertMovement(
          db.MoneyMovementsCompanion.insert(
            id: _ids.newId(),
            shopId: shop.id,
            transactionId: reversalId,
            moneyAccountId: m.moneyAccountId,
            paymentMethod: m.method,
            direction: m.direction == MovementDirection.inflow
                ? MovementDirection.outflow
                : MovementDirection.inflow,
            amountPaise: m.amountPaise,
            createdAt: now,
          ),
        );
      }

      // 7. Audit log with required reason.
      await _parties.insertAudit(
        db.AuditLogsCompanion.insert(
          id: _ids.newId(),
          shopId: shop.id,
          entityType: 'financial_transaction',
          entityId: reversalId,
          action: 'transaction_reversed',
          reason: Value(reason),
          createdAt: now,
        ),
      );
      return reversalId;
    }),
    logger: _logger,
    operation: 'ledger.reverse',
  );
}

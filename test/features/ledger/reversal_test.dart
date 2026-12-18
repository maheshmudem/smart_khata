import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/ledger/data/drift_ledger_repository.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/parties/data/drift_party_repository.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/shop/data/drift_shop_repository.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late SequenceIdGenerator ids;
  late DriftLedgerRepository ledger;
  late ReverseTransaction reverse;
  late String customerAccountId;
  late String supplierAccountId;

  setUp(() async {
    db = createTestDatabase();
    clock = FakeClock();
    ids = SequenceIdGenerator();
    final logger = RecordingLogger();

    final shops = DriftShopRepository(
      database: db,
      dao: db.shopDao,
      clock: clock,
      ids: ids,
      logger: logger,
    );
    await shops.createShop(
      profile: const ShopProfile(name: 'Sri Lakshmi Kirana'),
      localeCode: 'en',
      openingCash: Money.fromPaise(100000), // ₹1,000 opening cash
    );

    final parties = DriftPartyRepository(
      database: db,
      parties: db.partiesDao,
      shops: db.shopDao,
      clock: clock,
      ids: ids,
      logger: logger,
    );
    final partyId = (await parties.create(
      const PartyDraft(
        name: 'Ravi Kumar',
        roles: {PartyRole.customer, PartyRole.supplier},
      ),
    )).valueOrNull!;
    final details = (await parties.watchDetails(partyId).first).valueOrNull!;
    customerAccountId = details.account(PartyRole.customer)!.accountId;
    supplierAccountId = details.account(PartyRole.supplier)!.accountId;

    ledger = DriftLedgerRepository(
      database: db,
      ledger: db.ledgerDao,
      parties: db.partiesDao,
      shops: db.shopDao,
      clock: clock,
      ids: ids,
      logger: logger,
    );
    reverse = ReverseTransaction(ledger);
  });

  tearDown(() => db.close());

  test(
    'reversing a customer credit nets balance to zero and leaves history',
    () async {
      await ledger.post(
        EntryPosting(
          accountId: customerAccountId,
          type: EntryType.customerCredit,
          amount: Money.fromPaise(150000),
          operationId: 'op-credit-1',
          description: 'Rice bags',
        ),
      );
      final linesBefore =
          (await ledger.watchLedger(customerAccountId, 10).first).valueOrNull!;
      final creditTxnId = linesBefore.first.transactionId;
      expect(await db.ledgerDao.balanceOf(customerAccountId), 150000);

      final result = await reverse(
        ReverseTransactionCommand(
          transactionId: creditTxnId,
          reason: 'Wrong amount entered',
          operationId: 'op-rev-1',
        ),
      );
      expect(result, isA<Ok<String>>());

      // Invariant 10: original + reversal net to 0; both stay in append-only table.
      expect(await db.ledgerDao.balanceOf(customerAccountId), 0);
      expect(await db.ledgerDao.openCharges(customerAccountId), isEmpty);

      final linesAfter =
          (await ledger.watchLedger(customerAccountId, 10).first).valueOrNull!;
      expect(linesAfter, hasLength(2));
      expect(linesAfter.first.type, TransactionType.transactionReversal);
      expect(linesAfter.last.isReversed, isTrue);

      final detail = (await ledger.getTransactionDetail(
        creditTxnId,
      )).valueOrNull;
      expect(detail, isNotNull);
      expect(detail!.isReversed, isTrue);
      expect(detail.canReverse, isFalse);

      // Day totals exclude reversed credit.
      final shop = (await db.shopDao.currentShop())!;
      final day = await db.dashboardDao.dayTotals(shop.id, '2026-11-15');
      expect(day[TransactionType.customerCredit], isNull);
    },
  );

  test(
    'reversing a payment releases allocations, restores open charge, and offsets cash',
    () async {
      await ledger.post(
        EntryPosting(
          accountId: customerAccountId,
          type: EntryType.customerCredit,
          amount: Money.fromPaise(100000),
          operationId: 'op-c1',
        ),
      );
      clock.now = clock.now.add(const Duration(minutes: 5));
      await ledger.post(
        EntryPosting(
          accountId: customerAccountId,
          type: EntryType.customerPayment,
          amount: Money.fromPaise(60000),
          method: PaymentMethod.cash,
          operationId: 'op-p1',
        ),
      );

      // Before reversal: customer owes ₹400, open charge is ₹400, Cash is ₹1,600.
      expect(await db.ledgerDao.balanceOf(customerAccountId), 40000);
      expect(
        (await db.ledgerDao.openCharges(customerAccountId)).single.openPaise,
        40000,
      );
      final shop = (await db.shopDao.currentShop())!;
      expect(
        (await db.dashboardDao.moneyAccountBalances(
          shop.id,
        ))[MoneyAccountType.cash],
        160000,
      );

      final paymentTxnId =
          (await ledger.watchLedger(customerAccountId, 10).first)
              .valueOrNull!
              .first
              .transactionId;
      final detailBefore = (await ledger.getTransactionDetail(
        paymentTxnId,
      )).valueOrNull!;
      expect(detailBefore.allocations.activeCount, 1);
      expect(detailBefore.allocations.activeAllocated, Money.fromPaise(60000));

      clock.now = clock.now.add(const Duration(minutes: 5));
      final revResult = await reverse(
        ReverseTransactionCommand(
          transactionId: paymentTxnId,
          reason: 'Cash not handed over',
          operationId: 'op-rev-p1',
        ),
      );
      expect(revResult, isA<Ok<String>>());

      // After reversal: balance back to ₹1,000, charge fully open ₹1,000, Cash back to ₹1,000!
      expect(await db.ledgerDao.balanceOf(customerAccountId), 100000);
      expect(
        (await db.ledgerDao.openCharges(customerAccountId)).single.openPaise,
        100000,
      );
      expect(
        (await db.dashboardDao.moneyAccountBalances(
          shop.id,
        ))[MoneyAccountType.cash],
        100000,
      );
      expect(
        await db.scalar(
          "SELECT COUNT(*) FROM ledger_allocation_events WHERE event_type = 'release'",
        ),
        1,
      );
    },
  );

  test(
    'rejects empty reason, duplicate operation, double reversal, and reversing a reversal',
    () async {
      await ledger.post(
        EntryPosting(
          accountId: supplierAccountId,
          type: EntryType.supplierPurchase,
          amount: Money.fromPaise(80000),
          operationId: 'op-s1',
        ),
      );
      final txnId = (await ledger.watchLedger(supplierAccountId, 10).first)
          .valueOrNull!
          .first
          .transactionId;

      // Empty reason rejected in domain use case.
      final blank = await reverse(
        ReverseTransactionCommand(
          transactionId: txnId,
          reason: '   ',
          operationId: 'op-rev-blank',
        ),
      );
      expect(blank, isA<Err<String>>());
      expect(blank.failureOrNull, isA<ValidationFailure>());

      // First reversal succeeds.
      final first = await reverse(
        ReverseTransactionCommand(
          transactionId: txnId,
          reason: 'Wrong supplier',
          operationId: 'op-rev-s1',
        ),
      );
      expect(first, isA<Ok<String>>());
      final reversalId = first.valueOrNull!;

      // Same operationId is idempotent duplicate.
      final dup = await reverse(
        ReverseTransactionCommand(
          transactionId: txnId,
          reason: 'Wrong supplier',
          operationId: 'op-rev-s1',
        ),
      );
      expect(dup.failureOrNull, isA<DuplicateOperationFailure>());

      // Second reversal with new operationId blocked by alreadyReversed rule.
      final second = await reverse(
        ReverseTransactionCommand(
          transactionId: txnId,
          reason: 'Try again',
          operationId: 'op-rev-s2',
        ),
      );
      expect(
        second.failureOrNull,
        const BusinessRuleFailure(BusinessRule.alreadyReversed),
      );

      // Reversing the reversal itself is blocked.
      final revOfRev = await reverse(
        ReverseTransactionCommand(
          transactionId: reversalId,
          reason: 'Undo reversal',
          operationId: 'op-rev-of-rev',
        ),
      );
      expect(
        revOfRev.failureOrNull,
        const BusinessRuleFailure(BusinessRule.cannotReverseReversal),
      );
    },
  );
}

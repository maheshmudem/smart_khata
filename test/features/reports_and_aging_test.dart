import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/expenses/data/drift_expense_repository.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';
import 'package:smart_khata/features/ledger/data/drift_ledger_repository.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/parties/data/drift_party_repository.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/reports/data/drift_reports_repository.dart';
import 'package:smart_khata/features/reports/domain/reports.dart';
import 'package:smart_khata/features/shop/data/drift_shop_repository.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  group('computeAgingBuckets boundary precision (SK-0804)', () {
    final today = BusinessDate(2026, 11, 15);

    OpenChargeForAging charge(String id, int daysOld, int rupees) {
      final dt = DateTime.utc(2026, 11, 15).subtract(Duration(days: daysOld));
      return OpenChargeForAging(
        entryId: id,
        partyId: 'p-$id',
        partyName: 'Party $id',
        openAmount: Money.fromPaise(rupees * 100),
        referenceDate: BusinessDate(dt.year, dt.month, dt.day),
      );
    }

    test('places every boundary day into the exact expected bucket', () {
      final buckets = computeAgingBuckets(
        today: today,
        charges: [
          charge('future', -4, 100), // not yet due -> 0-7
          charge('d0', 0, 100), // 0d -> 0-7
          charge('d7', 7, 100), // 7d -> 0-7
          charge('d8', 8, 200), // 8d -> 8-15
          charge('d15', 15, 200), // 15d -> 8-15
          charge('d16', 16, 300), // 16d -> 16-30
          charge('d30', 30, 300), // 30d -> 16-30
          charge('d31', 31, 500), // 31d -> 30+
          charge('zero', 40, 0), // non-positive ignored
        ],
      );

      expect(buckets.length, 4);
      expect(buckets[0].kind, AgingBucketKind.current0To7);
      expect(buckets[0].chargeCount, 3);
      expect(buckets[0].total, Money.fromPaise(30000));

      expect(buckets[1].kind, AgingBucketKind.days8To15);
      expect(buckets[1].chargeCount, 2);
      expect(buckets[1].total, Money.fromPaise(40000));

      expect(buckets[2].kind, AgingBucketKind.days16To30);
      expect(buckets[2].chargeCount, 2);
      expect(buckets[2].total, Money.fromPaise(60000));

      expect(buckets[3].kind, AgingBucketKind.over30Days);
      expect(buckets[3].chargeCount, 1);
      expect(buckets[3].total, Money.fromPaise(50000));
    });
  });

  group('DriftReportsRepository (SK-0803..0806)', () {
    late AppDatabase db;
    late FakeClock clock;
    late SequenceIdGenerator ids;
    late DriftLedgerRepository ledger;
    late ReverseTransaction reverse;
    late DriftExpenseRepository expenses;
    late RecordExpense recordExpense;
    late DriftReportsRepository reports;
    late String customerA;
    late String customerB;
    late String supplierA;

    setUp(() async {
      db = createTestDatabase();
      clock = FakeClock(DateTime.utc(2026, 11, 15, 6, 30)); // 12:00 IST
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
        openingCash: Money.fromPaise(500000),
      );

      final parties = DriftPartyRepository(
        database: db,
        parties: db.partiesDao,
        shops: db.shopDao,
        clock: clock,
        ids: ids,
        logger: logger,
      );

      Future<String> addParty(String name, PartyRole role) async {
        final id = (await parties.create(
          PartyDraft(name: name, roles: {role}),
        )).valueOrNull!;
        final details = (await parties.watchDetails(id).first).valueOrNull!;
        return details.account(role)!.accountId;
      }

      customerA = await addParty('Ramesh', PartyRole.customer);
      customerB = await addParty('Anita', PartyRole.customer);
      supplierA = await addParty('Metro Wholesale', PartyRole.supplier);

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

      expenses = DriftExpenseRepository(
        database: db,
        expenses: db.expensesDao,
        ledger: db.ledgerDao,
        parties: db.partiesDao,
        shops: db.shopDao,
        clock: clock,
        ids: ids,
        logger: logger,
      );
      recordExpense = RecordExpense(expenses);

      reports = DriftReportsRepository(
        reports: db.reportsDao,
        shops: db.shopDao,
        clock: clock,
        logger: logger,
      );
    });

    tearDown(() => db.close());

    test(
      'computes flow totals, separated dues vs advances, charge-level aging after partial allocation & reversal, and expense categories',
      () async {
        final baseNow = clock.now;

        // 35 days ago: Customer A takes ₹1,000 credit.
        clock.now = baseNow.subtract(const Duration(days: 35));
        await ledger.post(
          EntryPosting(
            type: EntryType.customerCredit,
            accountId: customerA,
            amount: Money.fromPaise(100000),
            operationId: 'op-c1',
          ),
        );

        // 12 days ago: Customer A takes ₹600 credit, AND a ₹400 credit that gets reversed.
        clock.now = baseNow.subtract(const Duration(days: 12));
        await ledger.post(
          EntryPosting(
            type: EntryType.customerCredit,
            accountId: customerA,
            amount: Money.fromPaise(60000),
            operationId: 'op-c2',
          ),
        );
        await ledger.post(
          EntryPosting(
            type: EntryType.customerCredit,
            accountId: customerA,
            amount: Money.fromPaise(40000),
            operationId: 'op-c-rev',
          ),
        );
        final lines =
            (await ledger.watchLedger(customerA, 10).first).valueOrNull!;
        final toReverseTxnId = lines.first.transactionId;
        await reverse(
          ReverseTransactionCommand(
            transactionId: toReverseTxnId,
            reason: 'Wrong customer',
            operationId: 'op-rev-exec',
          ),
        );

        // Today: Customer A pays ₹700 (FIFO reduces 35d charge from ₹1,000 -> ₹300!).
        clock.now = baseNow;
        await ledger.post(
          EntryPosting(
            type: EntryType.customerPayment,
            accountId: customerA,
            amount: Money.fromPaise(70000),
            method: PaymentMethod.cash,
            operationId: 'op-cp1',
          ),
        );

        // Today: Customer B pays ₹250 advance (negative customer balance -> advance).
        await ledger.post(
          EntryPosting(
            type: EntryType.customerPayment,
            accountId: customerB,
            amount: Money.fromPaise(25000),
            method: PaymentMethod.upi,
            operationId: 'op-cb-adv',
          ),
        );

        // 20 days ago: Supplier A purchase ₹2,000; today paid ₹500 (open ₹1,500 in 16-30d).
        clock.now = baseNow.subtract(const Duration(days: 20));
        await ledger.post(
          EntryPosting(
            type: EntryType.supplierPurchase,
            accountId: supplierA,
            amount: Money.fromPaise(200000),
            operationId: 'op-sp1',
          ),
        );
        clock.now = baseNow;
        await ledger.post(
          EntryPosting(
            type: EntryType.supplierPayment,
            accountId: supplierA,
            amount: Money.fromPaise(50000),
            method: PaymentMethod.bankTransfer,
            operationId: 'op-spay1',
          ),
        );

        // Today: Two shop expenses across Rent (₹1,200) and Electricity (₹400).
        final cats = (await expenses.watchCategories().first).valueOrNull!;
        final rentId = cats.firstWhere((c) => c.name == 'Rent').id;
        final elecId = cats.firstWhere((c) => c.name == 'Electricity').id;
        await recordExpense(
          RecordExpenseCommand(
            categoryId: rentId,
            amount: Money.fromPaise(120000),
            method: PaymentMethod.cash,
            operationId: 'op-exp-rent',
          ),
        );
        await recordExpense(
          RecordExpenseCommand(
            categoryId: elecId,
            amount: Money.fromPaise(40000),
            method: PaymentMethod.upi,
            operationId: 'op-exp-elec',
          ),
        );

        // Inspect All-Time report snapshot.
        final all =
            (await reports.watchReports(ReportPeriod.all).first).valueOrNull!;
        // Reversed ₹400 credit excluded -> total credit given = ₹1,000 + ₹600 = ₹1,600.
        expect(all.creditGiven, Money.fromPaise(160000));
        // Customer collections = ₹700 + ₹250 = ₹950.
        expect(all.customerCollections, Money.fromPaise(95000));
        expect(all.supplierPurchases, Money.fromPaise(200000));
        expect(all.supplierPayments, Money.fromPaise(50000));
        expect(all.totalExpenses, Money.fromPaise(160000));

        // Outstanding: Customer A due ₹900 (1600-700), Customer B advance ₹250 (NOT netted!).
        expect(all.customerDues.length, 1);
        expect(all.totalCustomerDue, Money.fromPaise(90000));
        expect(all.customerAdvances.length, 1);
        expect(all.totalCustomerAdvance, Money.fromPaise(25000));
        expect(all.supplierDues.length, 1);
        expect(all.totalSupplierDue, Money.fromPaise(150000));
        expect(all.totalSupplierAdvance, Money.zero);

        // Charge-level Customer Aging:
        // - 35d charge had ₹1,000 - ₹700 FIFO = ₹300 in over30Days!
        // - 12d charge has ₹600 in days8To15!
        // - Reversed ₹400 charge is completely excluded!
        expect(all.customerAging[1].kind, AgingBucketKind.days8To15);
        expect(all.customerAging[1].total, Money.fromPaise(60000));
        expect(all.customerAging[3].kind, AgingBucketKind.over30Days);
        expect(all.customerAging[3].total, Money.fromPaise(30000));

        // Supplier Aging: ₹1,500 open in 16-30d bucket.
        expect(all.supplierAging[2].kind, AgingBucketKind.days16To30);
        expect(all.supplierAging[2].total, Money.fromPaise(150000));

        // Expenses sorted highest spend first: Rent ₹1,200 then Electricity ₹400.
        expect(all.expenseCategories.length, 2);
        expect(all.expenseCategories[0].categoryName, 'Rent');
        expect(all.expenseCategories[0].total, Money.fromPaise(120000));
        expect(all.expenseCategories[1].categoryName, 'Electricity');
        expect(all.expenseCategories[1].total, Money.fromPaise(40000));

        // Period filter: Today only includes today's collections (₹950) & payments (₹500) & expenses (₹1,600), 0 credit given.
        final todaySnap =
            (await reports.watchReports(ReportPeriod.today).first).valueOrNull!;
        expect(todaySnap.creditGiven, Money.zero);
        expect(todaySnap.customerCollections, Money.fromPaise(95000));
        expect(todaySnap.totalExpenses, Money.fromPaise(160000));

        // Period filter: last7Days and thisMonth run cleanly.
        final weekSnap =
            (await reports.watchReports(ReportPeriod.last7Days).first)
                .valueOrNull!;
        expect(weekSnap.creditGiven, Money.zero);
        final monthSnap =
            (await reports.watchReports(ReportPeriod.thisMonth).first)
                .valueOrNull!;
        expect(
          monthSnap.creditGiven,
          Money.fromPaise(60000),
        ); // 12 days ago = Nov 3

        // Equatable props coverage.
        expect(all.props.length, 15);
        expect(all.paymentChannels.props.length, 6);
        expect(all.paymentChannels.hasActivity, isTrue);
        expect(all.customerDues.single.props.length, 6);
        expect(all.customerAging[1].props.length, 4);
        expect(all.customerAging[1].charges.single.props.length, 5);
        expect(all.expenseCategories.first.props.length, 3);
      },
    );
  });
}

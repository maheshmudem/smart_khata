import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/core/database/app_database.dart' as db;
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/dashboard/data/drift_dashboard_repository.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_database.dart';

void main() {
  late db.AppDatabase database;

  setUp(() => database = createTestDatabase());
  tearDown(() => database.close());

  // 15 Nov 2026, 12:00 IST.
  final nowUtc = DateTime.utc(2026, 11, 15, 6, 30);

  DriftDashboardRepository repo() => DriftDashboardRepository(
    dashboard: database.dashboardDao,
    shops: database.shopDao,
    clock: FakeClock(nowUtc),
    logger: RecordingLogger(),
  );

  Future<DashboardSummary> summary() async =>
      (await repo().watchSummary().first).valueOrNull!;

  test('before setup there is no shop to summarise', () async {
    final result = await repo().watchSummary().first;
    expect(result.failureOrNull, const NotFoundFailure('shop'));
  });

  test('a new shop has an empty dashboard with 7 zero pulse days', () async {
    await database.seedShop();
    final s = await summary();
    expect(s.shopName, 'Test Kirana');
    expect(s.today.toIso(), '2026-11-15');
    expect(s.hasNoParties, isTrue);
    expect(s.customers, RoleTotals.empty);
    expect(s.recent, isEmpty);
    expect(s.weeklyPulse, hasLength(7));
    expect(s.weeklyPulse.first.date.toIso(), '2026-11-09');
    expect(s.weeklyPulse.last.date.toIso(), '2026-11-15');
    expect(s.todayClosing, TodayClosingStatus.notClosed);
    expect(s.alerts, isEmpty);
  });

  test('owed and advances are separate; roles are never netted', () async {
    await database.seedShop();
    await database.seedParty(id: 'p1');
    await database.seedParty(id: 'p2', name: 'Suresh');
    await database.seedAccount(id: 'c1', partyId: 'p1');
    await database.seedAccount(id: 's1', partyId: 'p1', role: 'supplier');
    await database.seedAccount(id: 'c2', partyId: 'p2');
    // Test plan §5.3: ₹300 + ₹1,500 + ₹500 − ₹1,000 = ₹1,300.
    await database.seedPosting(id: 'e1', accountId: 'c1', signedPaise: 30000);
    await database.seedPosting(id: 'e2', accountId: 'c1', signedPaise: 150000);
    await database.seedPosting(id: 'e3', accountId: 'c1', signedPaise: 50000);
    await database.seedPosting(
      id: 'e4',
      accountId: 'c1',
      signedPaise: -100000,
      type: 'customer_payment',
      kind: 'payment',
    );
    // A ₹200 customer advance.
    await database.seedPosting(
      id: 'e5',
      accountId: 'c2',
      signedPaise: -20000,
      type: 'customer_payment',
      kind: 'payment',
    );
    // The same party owes as a supplier: ₹400.
    await database.seedPosting(
      id: 'e6',
      accountId: 's1',
      signedPaise: 40000,
      type: 'supplier_purchase',
    );

    final s = await summary();
    expect(s.customers.owed, Money.fromPaise(130000));
    expect(s.customers.advance, Money.fromPaise(20000));
    expect(s.customers.accountsWithDues, 1);
    expect(s.customers.accounts, 2);
    expect(s.suppliers.owed, Money.fromPaise(40000));
    // Seeded rows are dated 2026-11-15, today in the shop zone.
    expect(s.todayCredit, Money.fromPaise(230000));
    expect(s.todayCollections, Money.fromPaise(120000));
    expect(s.recent, hasLength(6));
    expect(s.weeklyPulse.last.credit, Money.fromPaise(230000));
    expect(s.weeklyPulse.last.collected, Money.fromPaise(120000));
    expect(s.weeklyPulse.last.purchases, Money.fromPaise(40000));
  });

  test(
    'surfaces overdue customer, overdue supplier, near-limit, expenses, and closing status',
    () async {
      await database.seedShop();
      await database.seedMoneyAccount();
      await database.seedParty(id: 'p-cust', name: 'Lakshmi');
      await database.seedParty(id: 'p-supp', name: 'Balaji');
      await database.exec(
        'UPDATE parties SET customer_credit_limit_paise = 200000 '
        "WHERE id = 'p-cust'",
      );
      await database.seedAccount(id: 'a-cust', partyId: 'p-cust');
      await database.seedAccount(
        id: 'a-supp',
        partyId: 'p-supp',
        role: 'supplier',
      );

      final fiveDaysAgoMs = nowUtc
          .subtract(const Duration(days: 5))
          .millisecondsSinceEpoch;
      final twoDaysAgoMs = nowUtc
          .subtract(const Duration(days: 2))
          .millisecondsSinceEpoch;

      // Overdue customer bill (₹1,800 -> 90% of ₹2,000 limit AND 5d overdue).
      await database.exec('''
INSERT INTO financial_transactions(
  id, shop_id, party_account_id, transaction_type, amount_paise,
  effective_at, recorded_at, business_date, description, operation_id, created_at
) VALUES (
  'tx-c1', 'shop-1', 'a-cust', 'customer_credit', 180000,
  $fiveDaysAgoMs, $fiveDaysAgoMs, '2026-11-10', 'Monthly rice', 'op-c1', $fiveDaysAgoMs
)
''');
      await database.exec('''
INSERT INTO party_ledger_entries(
  id, shop_id, party_account_id, transaction_id, entry_kind,
  amount_paise, due_at, created_at
) VALUES (
  'le-c1', 'shop-1', 'a-cust', 'tx-c1', 'charge',
  180000, $fiveDaysAgoMs, $fiveDaysAgoMs
)
''');

      // Overdue supplier bill (₹1,500, 2d overdue).
      await database.exec('''
INSERT INTO financial_transactions(
  id, shop_id, party_account_id, transaction_type, amount_paise,
  effective_at, recorded_at, business_date, description, operation_id, created_at
) VALUES (
  'tx-s1', 'shop-1', 'a-supp', 'supplier_purchase', 150000,
  $twoDaysAgoMs, $twoDaysAgoMs, '2026-11-13', 'Wholesale tea', 'op-s1', $twoDaysAgoMs
)
''');
      await database.exec('''
INSERT INTO party_ledger_entries(
  id, shop_id, party_account_id, transaction_id, entry_kind,
  amount_paise, due_at, created_at
) VALUES (
  'le-s1', 'shop-1', 'a-supp', 'tx-s1', 'charge',
  150000, $twoDaysAgoMs, $twoDaysAgoMs
)
''');

      // Shop expense today with cash movement.
      final nowMs = nowUtc.millisecondsSinceEpoch;
      await database.exec('''
INSERT INTO financial_transactions(
  id, shop_id, party_account_id, transaction_type, amount_paise,
  effective_at, recorded_at, business_date, description, operation_id, created_at
) VALUES (
  'tx-ex1', 'shop-1', NULL, 'expense', 25000,
  $nowMs, $nowMs, '2026-11-15', 'Tea & snacks', 'op-ex1', $nowMs
)
''');
      await database.exec('''
INSERT INTO expenses(
  id, shop_id, transaction_id, category_id, category_name_snapshot,
  payee, note, created_at
) VALUES (
  'ex-1', 'shop-1', 'tx-ex1', NULL, 'Tea & snacks',
  'Counter', 'Staff tea', $nowMs
)
''');
      await database.exec('''
INSERT INTO money_movements(
  id, shop_id, transaction_id, money_account_id, payment_method,
  direction, amount_paise, created_at
) VALUES (
  'mm-1', 'shop-1', 'tx-ex1', 'cash-1', 'cash', 'outflow', 25000, $nowMs
)
''');

      // Daily closing revisions (Rev 1 short -> Rev 2 tallied wins).
      await database.exec('''
INSERT INTO daily_closings(
  id, shop_id, money_account_id, business_date, expected_cash_paise,
  counted_cash_paise, variance_paise, denomination_counts_json,
  revision_number, created_at
) VALUES (
  'dc-1', 'shop-1', 'cash-1', '2026-11-15', 50000, 48000, -2000, '{}', 1, $nowMs
), (
  'dc-2', 'shop-1', 'cash-1', '2026-11-15', 50000, 50000, 0, '{}', 2, $nowMs
)
''');

      final s = await summary();
      expect(s.overdueCount, 1);
      expect(s.overdueTotal, Money.fromPaise(180000));
      expect(s.supplierOverdueCount, 1);
      expect(s.supplierOverdueTotal, Money.fromPaise(150000));

      final kinds = s.alerts.map((a) => a.kind).toList();
      expect(
        kinds,
        containsAll([
          ActionableAlertKind.overdueCustomer,
          ActionableAlertKind.overdueSupplier,
          ActionableAlertKind.nearCreditLimit,
        ]),
      );
      final limitAlert = s.alerts.firstWhere(
        (a) => a.kind == ActionableAlertKind.nearCreditLimit,
      );
      expect(limitAlert.utilizationPercent, 90);

      // Expense appears in recent stream with description and payment method.
      final expItem = s.recent.firstWhere((r) => r.isExpense);
      expect(expItem.partyName, 'Tea & snacks');
      expect(expItem.description, 'Staff tea');
      expect(expItem.paymentMethod, PaymentMethod.cash);
      expect(expItem.signedAmount, Money.fromPaise(-25000));

      // Weekly pulse reflects Nov 10 credit and Nov 15 expense.
      expect(s.weeklyPulse[1].date.toIso(), '2026-11-10');
      expect(s.weeklyPulse[1].credit, Money.fromPaise(180000));
      expect(s.weeklyPulse.last.expenses, Money.fromPaise(25000));

      // Latest closing revision (Rev 2) wins and is tallied.
      expect(s.todayClosing.state, TodayClosingState.tallied);
      expect(s.todayClosing.revisionNumber, 2);
      expect(s.todayClosing.variance, Money.zero);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/widgets/bill_calculator_sheet.dart';
import 'package:smart_khata/core/widgets/khata_book_card.dart';
import 'package:smart_khata/core/widgets/receipt_paper.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';
import 'package:smart_khata/features/dashboard/data/drift_dashboard_repository.dart';
import 'package:smart_khata/features/ledger/data/drift_ledger_repository.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/parties/data/drift_party_repository.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/shop/data/drift_shop_repository.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_database.dart';

void main() {
  group('BillCalculatorEngine (integer paise)', () {
    test(
      'evaluates addition, subtraction, and multiplication with precedence',
      () {
        expect(BillCalculatorEngine.evaluate(''), Money.zero);
        expect(
          BillCalculatorEngine.evaluate('120 + 85'),
          Money.fromPaise(20500),
        );
        // 45 * 2 = 90; 120 + 90 = 210
        expect(
          BillCalculatorEngine.evaluate('120 + 45 × 2'),
          Money.fromPaise(21000),
        );
        // Decimal paise exact math: 12.50 * 2 + 5.25 = 30.25
        expect(
          BillCalculatorEngine.evaluate('12.50 × 2 + 5.25'),
          Money.fromPaise(3025),
        );
        expect(
          BillCalculatorEngine.evaluate('500 − 125.50'),
          Money.fromPaise(37450),
        );
        // Trailing or repeated operator safely ignored/replaced.
        expect(BillCalculatorEngine.evaluate('100 + '), Money.fromPaise(10000));
        expect(
          BillCalculatorEngine.evaluate('100 + - 40'),
          Money.fromPaise(6000),
        );
      },
    );
  });

  group('Receipt & Khata domain widgets', () {
    testWidgets(
      'ReceiptPaperCard, ReceiptStamp, KhataBookCard, and TactileScale render cleanly',
      (
        tester,
      ) async {
        await tester.pumpApp(
          const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  KhataBookCard(child: Text('Bahi-Khata Cover')),
                  SizedBox(height: 12),
                  ReceiptPrinterReveal(
                    child: ReceiptPaperCard(
                      topAccentColor: Colors.red,
                      child: Column(
                        children: [
                          ReceiptStamp(label: 'PAID', color: Colors.green),
                          ReceiptDashedDivider(showNotches: true),
                          TactileScale(child: Text('₹500')),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Bahi-Khata Cover'), findsOneWidget);
        expect(find.text('PAID'), findsOneWidget);
        expect(find.text('₹500'), findsOneWidget);
      },
    );

    testWidgets(
      'BillCalculatorSheet totals an itemized bill and returns breakdown',
      (
        tester,
      ) async {
        BillCalculatorResult? result;
        await tester.pumpApp(
          Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () async {
                  result = await showBillCalculatorSheet(context);
                },
                child: const Text('Open Calc'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Calc'));
        await tester.pumpAndSettle();

        // Enter 120 + 80 = ₹200
        for (final key in ['1', '2', '0', '+', '8', '0']) {
          await tester.tap(find.text(key).first);
          await tester.pump();
        }
        expect(find.text('Use ₹200'), findsOneWidget);
        await tester.tap(find.text('Use ₹200'));
        await tester.pumpAndSettle();

        expect(result, isNotNull);
        expect(result!.amount, Money.fromPaise(20000));
        expect(result!.breakdown, '120 + 80');
      },
    );
  });

  group('Dashboard overdue bills calculation', () {
    late AppDatabase db;
    late FakeClock clock;
    late SequenceIdGenerator ids;
    late DriftLedgerRepository ledger;
    late DriftDashboardRepository dashboard;
    late String customerAccountId;

    setUp(() async {
      db = createTestDatabase();
      clock = FakeClock(DateTime.utc(2026, 11, 15, 6, 30));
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
        openingCash: Money.zero,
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
        const PartyDraft(name: 'Suresh', roles: {PartyRole.customer}),
      )).valueOrNull!;
      customerAccountId = (await parties.watchDetails(partyId).first)
          .valueOrNull!
          .account(PartyRole.customer)!
          .accountId;

      ledger = DriftLedgerRepository(
        database: db,
        ledger: db.ledgerDao,
        parties: db.partiesDao,
        shops: db.shopDao,
        clock: clock,
        ids: ids,
        logger: logger,
      );
      dashboard = DriftDashboardRepository(
        dashboard: db.dashboardDao,
        shops: db.shopDao,
        clock: clock,
        logger: logger,
      );
    });

    tearDown(() => db.close());

    test(
      'tracks overdue bills accurately and updates after partial payment',
      () async {
        // Bill due 5 days ago for ₹1,000.
        await ledger.post(
          EntryPosting(
            type: EntryType.customerCredit,
            accountId: customerAccountId,
            amount: Money.fromPaise(100000),
            dueAt: clock.now.subtract(const Duration(days: 5)),
            operationId: 'op-overdue-1',
          ),
        );
        // Bill due tomorrow (not overdue) for ₹500.
        await ledger.post(
          EntryPosting(
            type: EntryType.customerCredit,
            accountId: customerAccountId,
            amount: Money.fromPaise(50000),
            dueAt: clock.now.add(const Duration(days: 2)),
            operationId: 'op-future-1',
          ),
        );

        var summary = (await dashboard.watchSummary().first).valueOrNull!;
        expect(summary.overdueCount, 1);
        expect(summary.overdueTotal, Money.fromPaise(100000));

        // Customer pays ₹400 -> FIFO reduces overdue bill to ₹600.
        await ledger.post(
          EntryPosting(
            type: EntryType.customerPayment,
            accountId: customerAccountId,
            amount: Money.fromPaise(40000),
            method: PaymentMethod.cash,
            operationId: 'op-pay-part',
          ),
        );
        summary = (await dashboard.watchSummary().first).valueOrNull!;
        expect(summary.overdueCount, 1);
        expect(summary.overdueTotal, Money.fromPaise(60000));

        // Customer pays remaining ₹600 -> 0 overdue bills!
        await ledger.post(
          EntryPosting(
            type: EntryType.customerPayment,
            accountId: customerAccountId,
            amount: Money.fromPaise(60000),
            method: PaymentMethod.upi,
            operationId: 'op-pay-rest',
          ),
        );
        summary = (await dashboard.watchSummary().first).valueOrNull!;
        expect(summary.overdueCount, 0);
        expect(summary.overdueTotal, Money.zero);
      },
    );
  });
}

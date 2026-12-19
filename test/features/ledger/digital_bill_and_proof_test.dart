import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_khata/app/theme/bill_style_cubit.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/platform/share_service.dart';
import 'package:smart_khata/core/theme/app_bill_template.dart';
import 'package:smart_khata/features/expenses/data/drift_expense_repository.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';
import 'package:smart_khata/features/ledger/data/drift_ledger_repository.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/widgets/bill_share_sheet.dart';
import 'package:smart_khata/features/ledger/presentation/widgets/digital_bill_card.dart';
import 'package:smart_khata/features/parties/data/drift_party_repository.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/reports/data/drift_reports_repository.dart';
import 'package:smart_khata/features/reports/domain/reports.dart';
import 'package:smart_khata/features/settings/data/drift_settings_repository.dart';
import 'package:smart_khata/features/shop/data/drift_shop_repository.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';
import 'package:smart_khata/l10n/generated/app_localizations_en.dart';
import 'package:smart_khata/l10n/generated/app_localizations_te.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_database.dart';

void main() {
  final en = AppLocalizationsEn();
  final te = AppLocalizationsTe();

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('te');
  });

  group('Digital Bill detail parser & formatter', () {
    test('parses multi-item calculator and comma expressions cleanly', () {
      expect(parseBillDetailLines('120 + 45 × 2 + 80'), [
        '120',
        '45 × 2',
        '80',
      ]);
      expect(parseBillDetailLines('Rice, Dal, Oil'), ['Rice', 'Dal', 'Oil']);
      expect(parseBillDetailLines('Single note'), ['Single note']);
      expect(parseBillDetailLines('   '), isEmpty);
    });

    test('builds bilingual caption with proof & zero forbidden V1 terms', () {
      final detail = TransactionDetail(
        transactionId: 'tx-9988ab',
        type: TransactionType.customerPayment,
        amount: Money.fromPaise(250000),
        effectiveAt: DateTime.utc(2026, 12, 19, 9, 15),
        recordedAt: DateTime.utc(2026, 12, 19, 9, 15),
        businessDate: '2026-12-19',
        isReversed: false,
        partyName: 'Anil Traders',
        partyRole: PartyRole.customer,
        partyPhone: '9000000007',
        signedLedgerAmount: Money.fromPaise(-250000),
        balanceBefore: Money.fromPaise(473050),
        balanceAfter: Money.fromPaise(223050),
        description: 'PhonePe transfer',
        referenceNumber: '435219881240',
        shopName: 'Sri Lakshmi Kirana',
        shopOwner: 'Ramesh Rao',
        shopPhone: '9876543210',
        shopLocality: 'Hyderabad',
        allocations: TransactionAllocationSummary(
          activeCount: 2,
          activeAllocated: Money.fromPaise(250000),
        ),
        movements: [
          TransactionMovementInfo(
            accountName: 'Bank & UPI',
            method: PaymentMethod.upi,
            direction: MovementDirection.inflow,
            amount: Money.fromPaise(250000),
          ),
        ],
      );

      expect(detail.voucherCode, 'SK-261219-88AB');
      final captionEn = BillTextFormatter.buildCaption(
        l10n: en,
        detail: detail,
        localeTag: 'en',
      );
      final captionTe = BillTextFormatter.buildCaption(
        l10n: te,
        detail: detail,
        localeTag: 'te',
      );
      expect(captionEn, contains('Sri Lakshmi Kirana'));
      expect(captionEn, contains('SK-261219-88AB'));
      expect(captionEn, contains('435219881240'));
      expect(captionEn, contains('₹2,500'));
      expect(captionEn, contains('₹4,730.50'));
      expect(captionEn, contains('₹2,230.50'));
      expect(captionTe, contains('Sri Lakshmi Kirana'));

      for (final forbidden in [
        'profit',
        'net worth',
        'gst',
        'delivered',
        'synced',
        'cloud backup',
      ]) {
        expect(captionEn.toLowerCase(), isNot(contains(forbidden)));
      }
    });
  });

  group(
    'SQL persistence: UTR reference, balanceBefore/After & Cash vs Online',
    () {
      late AppDatabase db;
      late FakeClock clock;
      late SequenceIdGenerator ids;
      late RecordingLogger logger;
      late DriftLedgerRepository ledger;
      late DriftExpenseRepository expenses;
      late DriftReportsRepository reports;
      late String custAccId;

      setUp(() async {
        db = createTestDatabase();
        clock = FakeClock(DateTime.utc(2026, 12, 19, 8));
        ids = SequenceIdGenerator();
        logger = RecordingLogger();

        final shops = DriftShopRepository(
          database: db,
          dao: db.shopDao,
          clock: clock,
          ids: ids,
          logger: logger,
        );
        await shops.createShop(
          profile: const ShopProfile(
            name: 'Sri Lakshmi Kirana',
            ownerName: 'Ramesh Rao',
            phone: '9876543210',
            locality: 'Hyderabad',
          ),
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
        final partyId = (await parties.create(
          const PartyDraft(
            name: 'Ravi Kumar',
            phone: '9876543211',
            roles: {PartyRole.customer},
          ),
        )).valueOrNull!;
        custAccId = (await parties.watchDetails(partyId).first).valueOrNull!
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
        reports = DriftReportsRepository(
          reports: db.reportsDao,
          shops: db.shopDao,
          clock: clock,
          logger: logger,
        );
      });

      tearDown(() => db.close());

      test(
        'returns transactionId, referenceNumber, exact balanceBefore/After, and Cash vs Online split',
        () async {
          // 1. Credit ₹1,000 with Bill No.
          final creditRes = await ledger.post(
            EntryPosting(
              accountId: custAccId,
              type: EntryType.customerCredit,
              amount: Money.fromPaise(100000),
              operationId: 'op-c1',
              description: 'Rice + Oil',
              referenceNumber: 'BILL-77',
            ),
          );
          final creditPosted = creditRes.valueOrNull!;
          expect(creditPosted.transactionId, isNotEmpty);

          // 2. UPI payment ₹600 with UTR.
          clock.now = clock.now.add(const Duration(minutes: 5));
          final payRes = await ledger.post(
            EntryPosting(
              accountId: custAccId,
              type: EntryType.customerPayment,
              amount: Money.fromPaise(60000),
              method: PaymentMethod.upi,
              operationId: 'op-p1',
              description: 'GPay settled',
              referenceNumber: 'UTR-550192',
            ),
          );
          final payPosted = payRes.valueOrNull!;
          expect(payPosted.transactionId, isNotEmpty);

          final detail = (await ledger.getTransactionDetail(
            payPosted.transactionId,
          )).valueOrNull!;
          expect(detail.shopName, 'Sri Lakshmi Kirana');
          expect(detail.shopOwner, 'Ramesh Rao');
          expect(detail.partyPhone, '9876543211');
          expect(detail.referenceNumber, 'UTR-550192');
          expect(detail.balanceBefore, Money.fromPaise(100000));
          expect(detail.balanceAfter, Money.fromPaise(40000));
          expect(detail.allocations.activeCount, 1);

          // 3. Cash expense ₹200 with ref.
          final cats = (await expenses.watchCategories().first).valueOrNull!;
          final expTxId = (await expenses.record(
            ExpensePosting(
              categoryId: cats.first.id,
              amount: Money.fromPaise(20000),
              method: PaymentMethod.cash,
              operationId: 'op-ex1',
              payee: 'Counter',
              note: 'Tea',
              referenceNumber: 'EXP-11',
            ),
          )).valueOrNull!;
          final expDetail = (await ledger.getTransactionDetail(
            expTxId,
          )).valueOrNull!;
          expect(expDetail.expenseCategoryName, cats.first.name);
          expect(expDetail.referenceNumber, 'EXP-11');

          // 4. Reports Cash vs Online register matches exact paise!
          final snap = (await reports.watchReports(ReportPeriod.today).first)
              .valueOrNull!;
          expect(snap.paymentChannels.upiIn, Money.fromPaise(60000));
          expect(snap.paymentChannels.cashIn, Money.zero);
          expect(snap.paymentChannels.cashOut, Money.fromPaise(20000));
          expect(snap.paymentChannels.onlineIn, Money.fromPaise(60000));

          // 5. Bill template style persists cleanly in app_settings.
          final settingsRepo = DriftSettingsRepository(
            dao: db.settingsDao,
            clock: clock,
            logger: logger,
          );
          final billCubit = BillStyleCubit(settings: settingsRepo);
          await billCubit.setBillStyle(BillTemplateStyle.heritage);
          await Future<void>.delayed(Duration.zero);
          expect(
            (await settingsRepo.readBillTemplateCode()).valueOrNull,
            'heritage',
          );
          expect(
            AppBillTemplates.fromCode('heritage'),
            BillTemplateStyle.heritage,
          );
          expect(
            AppBillTemplates.fromCode('thermal'),
            BillTemplateStyle.thermal,
          );
          expect(AppBillTemplates.fromCode(null), BillTemplateStyle.executive);
          await billCubit.close();
        },
      );
    },
  );

  group('PlatformShareService channel contract', () {
    test('routes shareImage, shareText, saveImage, and dialPhone', () async {
      final calls = <MethodCall>[];
      const channel = MethodChannel('com.maheshmudem.smartkhata/share');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'shareImage' => 'whatsapp',
              'shareText' => 'chooser',
              'saveImage' => true,
              'dialPhone' => true,
              _ => null,
            };
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      expect(
        await PlatformShareService.shareImage(
          pngBytes: Uint8List.fromList([1, 2, 3]),
          fileName: 'bill.png',
          text: 'Hello',
          phone: '9876543210',
          preferWhatsApp: true,
        ),
        ShareOutcome.whatsappOpened,
      );
      expect(
        await PlatformShareService.shareText(text: 'Reminder'),
        ShareOutcome.chooserOpened,
      );
      expect(
        await PlatformShareService.saveImageToGallery(
          pngBytes: Uint8List.fromList([1, 2, 3]),
          fileName: 'bill.png',
        ),
        isTrue,
      );
      expect(await PlatformShareService.dialPhone('9876543210'), isTrue);
      expect(calls.map((c) => c.method).toList(), [
        'shareImage',
        'shareText',
        'saveImage',
        'dialPhone',
      ]);
    });
  });

  group('DigitalBillCard 3 templates narrow 2.0x Telugu safety', () {
    final sampleDetail = TransactionDetail(
      transactionId: 'tx-1234abcd',
      type: TransactionType.customerPayment,
      amount: Money.fromPaise(250000),
      effectiveAt: DateTime.utc(2026, 12, 19, 9),
      recordedAt: DateTime.utc(2026, 12, 19, 9),
      businessDate: '2026-12-19',
      isReversed: false,
      partyName: 'Anil Traders',
      partyRole: PartyRole.customer,
      signedLedgerAmount: Money.fromPaise(-250000),
      balanceBefore: Money.fromPaise(473050),
      balanceAfter: Money.fromPaise(223050),
      description: '120 + 45 × 2',
      referenceNumber: '435219881240',
      shopName: 'Sri Lakshmi Kirana',
      shopOwner: 'Ramesh Rao',
      shopPhone: '9876543210',
      shopLocality: 'Hyderabad',
      allocations: TransactionAllocationSummary(
        activeCount: 2,
        activeAllocated: Money.fromPaise(250000),
      ),
      movements: [
        TransactionMovementInfo(
          accountName: 'Bank & UPI',
          method: PaymentMethod.upi,
          direction: MovementDirection.inflow,
          amount: Money.fromPaise(250000),
        ),
      ],
    );

    for (final style in BillTemplateStyle.values) {
      testWidgets('${style.name} renders cleanly at 2.0x Telugu on 320dp', (
        tester,
      ) async {
        await tester.pumpApp(
          SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                BillStyleSelector(selected: style, onChanged: (_) {}),
                const SizedBox(height: 12),
                DigitalBillCard(detail: sampleDetail, style: style),
              ],
            ),
          ),
          locale: const Locale('te'),
          textScale: 2,
          narrow: true,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}

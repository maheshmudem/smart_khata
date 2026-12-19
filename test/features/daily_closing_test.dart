import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/daily_closing/data/drift_daily_closing_repository.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';
import 'package:smart_khata/features/daily_closing/presentation/daily_closing_cubit.dart';
import 'package:smart_khata/features/ledger/data/drift_ledger_repository.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/parties/data/drift_party_repository.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/shop/data/drift_shop_repository.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late SequenceIdGenerator ids;
  late DriftDailyClosingRepository closingRepo;
  late SaveDailyClosing saveClosing;
  late DriftLedgerRepository ledgerRepo;
  late String customerAccountId;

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
      openingCash: Money.fromPaise(150000), // ₹1,500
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
      const PartyDraft(name: 'Lakshmi', roles: {PartyRole.customer}),
    )).valueOrNull!;
    final details = (await parties.watchDetails(partyId).first).valueOrNull!;
    customerAccountId = details.account(PartyRole.customer)!.accountId;

    ledgerRepo = DriftLedgerRepository(
      database: db,
      ledger: db.ledgerDao,
      parties: db.partiesDao,
      shops: db.shopDao,
      clock: clock,
      ids: ids,
      logger: logger,
    );

    closingRepo = DriftDailyClosingRepository(
      database: db,
      closings: db.dailyClosingDao,
      cashBook: db.cashBookDao,
      parties: db.partiesDao,
      shops: db.shopDao,
      clock: clock,
      ids: ids,
      logger: logger,
    );
    saveClosing = SaveDailyClosing(closingRepo);
  });

  tearDown(() => db.close());

  group('DenominationBreakdown (integer paise)', () {
    test('computes exact paise totals and roundtrips JSON cleanly', () {
      var counts = DenominationBreakdown.empty;
      expect(counts.total, Money.zero);

      counts = counts
          .withCount(500, 3) // ₹1,500
          .withCount(200, 1) // ₹200
          .withCount(50, 2) // ₹100
          .withCount(10, 4) // ₹40
          .withCount(5, 1) // ₹5
          .withCount(2, 2) // ₹4
          .withCount(1, 1) // ₹1
          .withCount(100, -5); // clamped to 0

      expect(counts.countOf(100), 0);
      expect(counts.lineTotal(500), Money.fromPaise(150000));
      expect(counts.total, Money.fromPaise(185000)); // ₹1,850 exact

      final json = counts.toJsonString();
      final decoded = DenominationBreakdown.fromJsonString(json);
      expect(decoded, counts);
      expect(decoded.total, Money.fromPaise(185000));

      // Zero removes entry; invalid JSON returns empty safely.
      expect(counts.withCount(500, 0).countOf(500), 0);
      expect(
        DenominationBreakdown.fromJsonString('[]'),
        DenominationBreakdown.empty,
      );
    });
  });

  group('Daily Cash Closing (SK-0701..0704 & Invariant 12)', () {
    test(
      'saves immutable revisions and NEVER posts to money_movements even with non-zero variance',
      () async {
        // Customer pays ₹500 cash -> expected cash becomes ₹1,500 + ₹500 = ₹2,000.
        await ledgerRepo.post(
          EntryPosting(
            type: EntryType.customerPayment,
            accountId: customerAccountId,
            amount: Money.fromPaise(50000),
            method: PaymentMethod.cash,
            operationId: 'op-cust-pay',
          ),
        );

        final movementsBefore = await db.scalar(
          'SELECT COUNT(*) FROM money_movements',
        );
        final txnsBefore = await db.scalar(
          'SELECT COUNT(*) FROM financial_transactions',
        );

        final overview0 =
            (await closingRepo.watchOverview().first).valueOrNull!;
        expect(overview0.expectedCash, Money.fromPaise(200000));
        expect(overview0.latestToday, isNull);

        // Revision 1: owner counts ₹1,800 -> ₹200 short.
        final rev1 = (await saveClosing(
          SaveDailyClosingCommand(
            denominations: DenominationBreakdown.empty
                .withCount(500, 3)
                .withCount(100, 3),
            note: 'Initial evening count',
          ),
        )).valueOrNull!;
        expect(rev1.revisionNumber, 1);
        expect(rev1.expectedCash, Money.fromPaise(200000));
        expect(rev1.countedCash, Money.fromPaise(180000));
        expect(rev1.variance, Money.fromPaise(-20000)); // -₹200 short
        expect(rev1.note, 'Initial evening count');

        // INVARIANT 12: zero new money_movements or financial_transactions!
        expect(
          await db.scalar('SELECT COUNT(*) FROM money_movements'),
          movementsBefore,
        );
        expect(
          await db.scalar('SELECT COUNT(*) FROM financial_transactions'),
          txnsBefore,
        );

        // Revision 2 on same day: owner finds ₹500 note -> ₹2,300 (+₹300 excess).
        final rev2 = (await saveClosing(
          SaveDailyClosingCommand(
            denominations: DenominationBreakdown.empty
                .withCount(500, 4)
                .withCount(100, 3),
            note: 'Found note under counter',
          ),
        )).valueOrNull!;
        expect(rev2.revisionNumber, 2);
        expect(rev2.variance, Money.fromPaise(30000)); // +₹300 excess

        // Still zero changes to money_movements or expected cash!
        expect(
          await db.scalar('SELECT COUNT(*) FROM money_movements'),
          movementsBefore,
        );
        final overview1 =
            (await closingRepo.watchOverview().first).valueOrNull!;
        expect(overview1.expectedCash, Money.fromPaise(200000));
        expect(overview1.latestToday!.id, rev2.id);
        expect(overview1.history.length, 2);
        expect(overview1.props.length, 6);
        expect(rev2.props.length, 10);

        // Next day starts fresh at revision 1.
        clock.now = clock.now.add(const Duration(days: 1));
        final revNextDay = (await saveClosing(
          SaveDailyClosingCommand(
            denominations: DenominationBreakdown.empty.withCount(500, 4),
          ),
        )).valueOrNull!;
        expect(revNextDay.revisionNumber, 1);
        expect(revNextDay.variance, Money.zero);
      },
    );

    test(
      'DailyClosingCubit manages denomination updates and saves cleanly',
      () async {
        final cubit = DailyClosingCubit(
          repository: closingRepo,
          saveClosing: saveClosing,
        );
        addTearDown(cubit.close);

        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(cubit.state.overview, isA<Loaded<DailyClosingOverview>>());
        expect(cubit.state.expectedCash, Money.fromPaise(150000));

        cubit
          ..increment(500)
          ..increment(500)
          ..increment(500)
          ..setNote('Exact match');
        expect(cubit.state.countedCash, Money.fromPaise(150000));
        expect(cubit.state.variance, Money.zero);

        await cubit.save();
        expect(cubit.state.saveStatus, SubmitStatus.success);
        expect(cubit.state.lastSaved!.variance, Money.zero);

        cubit
          ..decrement(500)
          ..clearCounts();
        expect(cubit.state.countedCash, Money.zero);

        cubit.fillExpected();
        expect(cubit.state.countedCash, Money.fromPaise(150000));
        expect(cubit.state.denominations.countOf(500), 3);

        cubit.adjustBy(100, 5);
        expect(cubit.state.denominations.countOf(100), 5);
        cubit.adjustBy(100, -10);
        expect(cubit.state.denominations.countOf(100), 0);
      },
    );

    test('DenominationBreakdown.forAmount decomposes Indian notes cleanly', () {
      final threeSix = DenominationBreakdown.forAmount(Money.fromPaise(360000));
      expect(threeSix.countOf(500), 7);
      expect(threeSix.countOf(100), 1);
      expect(threeSix.total, Money.fromPaise(360000));

      final everyNote = DenominationBreakdown.forAmount(Money.fromPaise(88800));
      for (final d in indianDenominationsRupees) {
        expect(everyNote.countOf(d), 1, reason: 'Expected 1x ₹$d in ₹888');
      }
      expect(everyNote.total, Money.fromPaise(88800));

      expect(
        DenominationBreakdown.forAmount(Money.zero),
        DenominationBreakdown.empty,
      );
      expect(
        DenominationBreakdown.forAmount(Money.fromPaise(-50000)),
        DenominationBreakdown.empty,
      );
    });
  });
}

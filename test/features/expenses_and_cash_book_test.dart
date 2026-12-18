import 'package:flutter_test/flutter_test.dart';
import 'package:smart_khata/core/database/app_database.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/cash_book/data/drift_cash_book_repository.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';
import 'package:smart_khata/features/expenses/data/drift_expense_repository.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';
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
  late DriftExpenseRepository expensesRepo;
  late RecordExpense recordExpense;
  late CreateExpenseCategory createCategory;
  late DriftCashBookRepository cashBookRepo;
  late PostCashAdjustment postAdjustment;
  late DriftLedgerRepository ledgerRepo;
  late ReverseTransaction reverseTransaction;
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
      openingCash: Money.fromPaise(250000), // ₹2,500 opening cash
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
    final details = (await parties.watchDetails(partyId).first).valueOrNull!;
    customerAccountId = details.account(PartyRole.customer)!.accountId;

    expensesRepo = DriftExpenseRepository(
      database: db,
      expenses: db.expensesDao,
      ledger: db.ledgerDao,
      parties: db.partiesDao,
      shops: db.shopDao,
      clock: clock,
      ids: ids,
      logger: logger,
    );
    recordExpense = RecordExpense(expensesRepo);
    createCategory = CreateExpenseCategory(expensesRepo);

    cashBookRepo = DriftCashBookRepository(
      database: db,
      cashBook: db.cashBookDao,
      ledger: db.ledgerDao,
      parties: db.partiesDao,
      shops: db.shopDao,
      clock: clock,
      ids: ids,
      logger: logger,
    );
    postAdjustment = PostCashAdjustment(cashBookRepo);

    ledgerRepo = DriftLedgerRepository(
      database: db,
      ledger: db.ledgerDao,
      parties: db.partiesDao,
      shops: db.shopDao,
      clock: clock,
      ids: ids,
      logger: logger,
    );
    reverseTransaction = ReverseTransaction(ledgerRepo);
  });

  tearDown(() => db.close());

  group('Expenses (SK-0601..0603)', () {
    test(
      'seeds 8 default categories and supports custom + archive without losing history',
      () async {
        final initial =
            (await expensesRepo.watchCategories().first).valueOrNull!;
        expect(initial.length, defaultExpenseCategories.length);
        expect(initial.first.isDefault, isTrue);

        // Validation: blank category rejected.
        final blankRes = await createCategory('   ');
        expect(blankRes, isA<Err<String>>());
        expect(
          (blankRes as Err<String>).failure,
          const ValidationFailure({
            ExpenseFields.name: ValidationError.required,
          }),
        );

        // Add a custom category.
        final customId = (await createCategory('Festival Pooja')).valueOrNull!;
        final afterAdd =
            (await expensesRepo.watchCategories().first).valueOrNull!;
        expect(afterAdd.any((c) => c.id == customId && !c.isDefault), isTrue);

        // Record an expense against the custom category.
        final txnId = (await recordExpense(
          RecordExpenseCommand(
            categoryId: customId,
            amount: Money.fromPaise(35000), // ₹350
            method: PaymentMethod.cash,
            operationId: 'op-exp-1',
            payee: 'Flower Vendor',
            note: 'Garlands & incense',
          ),
        )).valueOrNull!;
        expect(txnId, isNotEmpty);

        // Archive the custom category — hidden from active list, snapshot intact.
        expect(await expensesRepo.archiveCategory(customId), isA<Ok<void>>());
        final afterArchive =
            (await expensesRepo.watchCategories().first).valueOrNull!;
        expect(afterArchive.any((c) => c.id == customId), isFalse);

        final history = (await expensesRepo.watchExpenses().first).valueOrNull!;
        expect(history.length, 1);
        expect(history.single.categoryName, 'Festival Pooja');
        expect(history.single.amount, Money.fromPaise(35000));
        expect(history.single.payee, 'Flower Vendor');
        expect(history.single.note, 'Garlands & incense');
        expect(history.single.method, PaymentMethod.cash);
        expect(history.single.isReversed, isFalse);
      },
    );

    test(
      'validates fields, rejects duplicate operationId, and rolls back invalid category',
      () async {
        final invalid = await recordExpense(
          const RecordExpenseCommand(
            categoryId: null,
            amount: Money.zero,
            method: PaymentMethod.cash,
            operationId: 'op-invalid',
          ),
        );
        expect(invalid, isA<Err<String>>());
        expect(
          (invalid as Err<String>).failure,
          const ValidationFailure({
            ExpenseFields.category: ValidationError.required,
            ExpenseFields.amount: ValidationError.amountMustBePositive,
          }),
        );

        // Unknown category fails atomically — zero rows committed.
        final missingCat = await recordExpense(
          RecordExpenseCommand(
            categoryId: 'non-existent-category',
            amount: Money.fromPaise(10000),
            method: PaymentMethod.cash,
            operationId: 'op-missing-cat',
          ),
        );
        expect(missingCat, isA<Err<String>>());
        expect(
          await db.scalar('SELECT COUNT(*) FROM financial_transactions'),
          0,
        );
        expect(await db.scalar('SELECT COUNT(*) FROM expenses'), 0);
        expect(await db.scalar('SELECT COUNT(*) FROM money_movements'), 0);

        // Duplicate operationId does not double-post.
        final cats = (await expensesRepo.watchCategories().first).valueOrNull!;
        final first = await recordExpense(
          RecordExpenseCommand(
            categoryId: cats.first.id,
            amount: Money.fromPaise(50000),
            method: PaymentMethod.upi,
            operationId: 'op-dup',
          ),
        );
        expect(first, isA<Ok<String>>());
        final second = await recordExpense(
          RecordExpenseCommand(
            categoryId: cats.first.id,
            amount: Money.fromPaise(50000),
            method: PaymentMethod.upi,
            operationId: 'op-dup',
          ),
        );
        expect(second, isA<Err<String>>());
        expect(
          (second as Err<String>).failure,
          isA<DuplicateOperationFailure>(),
        );
        expect(await db.scalar('SELECT COUNT(*) FROM expenses'), 1);
      },
    );

    test(
      'reversing an expense restores cash balance and flags expense reversed',
      () async {
        final cats = (await expensesRepo.watchCategories().first).valueOrNull!;
        final txnId = (await recordExpense(
          RecordExpenseCommand(
            categoryId: cats.first.id,
            amount: Money.fromPaise(40000), // ₹400 cash
            method: PaymentMethod.cash,
            operationId: 'op-exp-rev',
          ),
        )).valueOrNull!;

        var snap = (await cashBookRepo.watchCashBook().first).valueOrNull!;
        expect(
          snap.selectedAccount!.balance,
          Money.fromPaise(210000),
        ); // 2500 - 400

        final rev = await reverseTransaction(
          ReverseTransactionCommand(
            transactionId: txnId,
            reason: 'Entered twice by mistake',
            operationId: 'op-rev-1',
          ),
        );
        expect(rev, isA<Ok<String>>());

        snap = (await cashBookRepo.watchCashBook().first).valueOrNull!;
        expect(
          snap.selectedAccount!.balance,
          Money.fromPaise(250000),
        ); // restored!

        final history = (await expensesRepo.watchExpenses().first).valueOrNull!;
        expect(history.single.isReversed, isTrue);
      },
    );
  });

  group('Cash Book & Adjustments (SK-0604..0605)', () {
    test(
      'derives Cash and Bank & UPI balances accurately and filters periods',
      () async {
        // Day 0 (10 days ago): customer pays ₹1,000 cash.
        final todayInstant = clock.now;
        clock.now = todayInstant.subtract(const Duration(days: 10));
        await ledgerRepo.post(
          EntryPosting(
            type: EntryType.customerPayment,
            accountId: customerAccountId,
            amount: Money.fromPaise(100000),
            method: PaymentMethod.cash,
            operationId: 'op-pay-old',
          ),
        );

        // Today: customer pays ₹600 UPI, and shop spends ₹200 cash on Electricity.
        clock.now = todayInstant;
        await ledgerRepo.post(
          EntryPosting(
            type: EntryType.customerPayment,
            accountId: customerAccountId,
            amount: Money.fromPaise(60000),
            method: PaymentMethod.upi,
            operationId: 'op-pay-upi',
          ),
        );
        final cats = (await expensesRepo.watchCategories().first).valueOrNull!;
        await recordExpense(
          RecordExpenseCommand(
            categoryId: cats.first.id,
            amount: Money.fromPaise(20000),
            method: PaymentMethod.cash,
            operationId: 'op-exp-today',
          ),
        );

        // Cash account: opening ₹2,500 + ₹1,000 - ₹200 = ₹3,300.
        final cashAll =
            (await cashBookRepo.watchCashBook(period: CashBookPeriod.all).first)
                .valueOrNull!;
        expect(cashAll.accounts.length, 2);
        final cashAccount = cashAll.accounts.firstWhere(
          (a) => a.accountType == MoneyAccountType.cash,
        );
        final bankAccount = cashAll.accounts.firstWhere(
          (a) => a.accountType == MoneyAccountType.bank,
        );
        expect(cashAccount.openingBalance, Money.fromPaise(250000));
        expect(cashAccount.totalInflows, Money.fromPaise(100000));
        expect(cashAccount.totalOutflows, Money.fromPaise(20000));
        expect(cashAccount.balance, Money.fromPaise(330000));
        expect(bankAccount.balance, Money.fromPaise(60000));
        expect(cashAll.movements.length, 2);

        // Period filter: today only shows today's ₹200 outflow on cash.
        final cashToday =
            (await cashBookRepo
                    .watchCashBook(
                      accountId: cashAccount.id,
                      period: CashBookPeriod.today,
                    )
                    .first)
                .valueOrNull!;
        expect(cashToday.movements.length, 1);
        expect(cashToday.periodInflows, Money.zero);
        expect(cashToday.periodOutflows, Money.fromPaise(20000));

        // Bank account shows the ₹600 UPI inflow.
        final bankSnap =
            (await cashBookRepo
                    .watchCashBook(
                      accountId: bankAccount.id,
                      period: CashBookPeriod.last7Days,
                    )
                    .first)
                .valueOrNull!;
        expect(bankSnap.selectedAccount!.id, bankAccount.id);
        expect(bankSnap.movements.length, 1);
        expect(bankSnap.periodInflows, Money.fromPaise(60000));
      },
    );

    test(
      'PostCashAdjustment validates, updates derived balance, and blocks duplicates',
      () async {
        final snap0 = (await cashBookRepo.watchCashBook().first).valueOrNull!;
        final cashId = snap0.selectedAccount!.id;

        // Validation errors.
        final invalid = await postAdjustment(
          CashAdjustmentCommand(
            moneyAccountId: cashId,
            direction: MovementDirection.inflow,
            amount: Money.zero,
            reason: '   ',
            operationId: 'op-adj-bad',
          ),
        );
        expect(invalid, isA<Err<String>>());
        expect(
          (invalid as Err<String>).failure,
          const ValidationFailure({
            CashAdjustmentFields.amount: ValidationError.amountMustBePositive,
            CashAdjustmentFields.reason: ValidationError.required,
          }),
        );

        // Valid inflow adjustment (+₹150).
        final ok = await postAdjustment(
          CashAdjustmentCommand(
            moneyAccountId: cashId,
            direction: MovementDirection.inflow,
            amount: Money.fromPaise(15000),
            reason: 'Owner added change float',
            operationId: 'op-adj-1',
          ),
        );
        expect(ok, isA<Ok<String>>());

        // Duplicate operationId blocked.
        final dup = await postAdjustment(
          CashAdjustmentCommand(
            moneyAccountId: cashId,
            direction: MovementDirection.inflow,
            amount: Money.fromPaise(15000),
            reason: 'Owner added change float',
            operationId: 'op-adj-1',
          ),
        );
        expect((dup as Err<String>).failure, isA<DuplicateOperationFailure>());

        // Outflow adjustment (-₹50).
        final out = await postAdjustment(
          CashAdjustmentCommand(
            moneyAccountId: cashId,
            direction: MovementDirection.outflow,
            amount: Money.fromPaise(5000),
            reason: 'Cash shortage reconciled',
            operationId: 'op-adj-2',
          ),
        );
        expect(out, isA<Ok<String>>());

        // Balance: ₹2,500 + ₹150 - ₹50 = ₹2,600.
        final snap1 = (await cashBookRepo.watchCashBook().first).valueOrNull!;
        expect(snap1.selectedAccount!.balance, Money.fromPaise(260000));
        expect(snap1.movements.length, 2);
        expect(snap1.movements.first.type, TransactionType.cashAdjustment);
      },
    );

    test('domain value objects implement Equatable props cleanly', () {
      const catA = ExpenseCategoryItem(id: '1', name: 'Rent', isDefault: true);
      const catB = ExpenseCategoryItem(id: '1', name: 'Rent', isDefault: true);
      expect(catA, catB);

      final exp = ExpenseRecord(
        expenseId: 'e1',
        transactionId: 't1',
        categoryName: 'Rent',
        amount: Money.fromPaise(100),
        effectiveAt: DateTime.utc(2026),
        isReversed: false,
      );
      expect(exp.props.length, 9);

      final post = ExpensePosting(
        categoryId: '1',
        amount: Money.fromPaise(100),
        method: PaymentMethod.cash,
        operationId: 'op1',
      );
      expect(post.props.length, 6);

      final cmd = RecordExpenseCommand(
        categoryId: '1',
        amount: Money.fromPaise(100),
        method: PaymentMethod.cash,
        operationId: 'op1',
      );
      expect(cmd.props.length, 6);

      const acc = MoneyAccountSummary(
        id: 'm1',
        name: 'Cash',
        accountType: MoneyAccountType.cash,
        openingBalance: Money.zero,
        totalInflows: Money.zero,
        totalOutflows: Money.zero,
        balance: Money.zero,
      );
      expect(acc.props.length, 7);

      final mv = CashBookMovement(
        movementId: 'mv1',
        transactionId: 't1',
        type: TransactionType.expense,
        direction: MovementDirection.outflow,
        method: PaymentMethod.cash,
        amount: Money.fromPaise(100),
        effectiveAt: DateTime.utc(2026),
        businessDate: '2026-01-01',
        isReversed: false,
      );
      expect(mv.props.length, 12);

      final adj = CashAdjustmentCommand(
        moneyAccountId: 'm1',
        direction: MovementDirection.inflow,
        amount: Money.fromPaise(100),
        reason: 'Float',
        operationId: 'op',
      );
      expect(adj.props.length, 5);
    });
  });
}

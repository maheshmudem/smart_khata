import 'dart:async';

import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/cash_book/domain/cash_book.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/parties/domain/party.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/reports/domain/reports.dart';
import 'package:smart_khata/features/settings/domain/data_reset_repository.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';
import 'package:smart_khata/features/shop/domain/shop_repository.dart';

/// Fixture parties from the test plan §5.3. No real names or numbers.
final ravi = PartyDetails(
  id: 'p-ravi',
  name: 'Ravi Kumar',
  status: PartyStatus.active,
  phone: '9876543210',
  creditLimit: Money.fromPaise(500000),
  accounts: [
    PartyAccountSummary(
      accountId: 'a-ravi-c',
      role: PartyRole.customer,
      balance: Money.fromPaise(130000),
      hasOpeningBalance: true,
    ),
    const PartyAccountSummary(
      accountId: 'a-ravi-s',
      role: PartyRole.supplier,
      balance: Money.zero,
      hasOpeningBalance: false,
    ),
  ],
);

final List<PartyListItem> fixtureCustomers = [
  PartyListItem(
    partyId: 'p-ravi',
    accountId: 'a-ravi-c',
    name: 'Ravi Kumar',
    phone: '9876543210',
    role: PartyRole.customer,
    balance: Money.fromPaise(130000),
    isArchived: false,
  ),
  PartyListItem(
    partyId: 'p-suresh',
    accountId: 'a-suresh-c',
    name: 'Suresh',
    role: PartyRole.customer,
    balance: Money.fromPaise(-20000),
    isArchived: false,
  ),
];

/// Party repository backed by fixed data. Set [failNextWrite] or
/// [phoneMatches] to drive the unhappy paths.
class FakePartyRepository implements PartyRepository {
  FakePartyRepository({
    this.items,
    this.details,
    this.listFailure,
  });

  List<PartyListItem>? items;
  PartyDetails? details;
  Failure? listFailure;
  Failure? failNextWrite;
  List<PhoneMatch> phoneMatches = const [];
  final List<PartyListQuery> queries = [];
  final List<PartyDraft> created = [];
  final List<OpeningBalancePosting> postings = [];
  int archiveCalls = 0;

  /// Completes writes only when the test says so, to observe "saving".
  Completer<void>? gate;

  Future<Result<T>> _write<T>(T value) async {
    await gate?.future;
    final failure = failNextWrite;
    failNextWrite = null;
    return failure == null ? Ok(value) : Err(failure);
  }

  @override
  Stream<Result<List<PartyListItem>>> watchList(PartyListQuery query) {
    queries.add(query);
    final failure = listFailure;
    if (failure != null) return Stream.value(Err(failure));
    final all = (items ?? const <PartyListItem>[])
        .where((i) => i.role == query.role)
        .where(
          (i) =>
              query.search.isEmpty ||
              i.name.toLowerCase().contains(query.search.toLowerCase()),
        )
        .toList();
    return Stream.value(Ok(all.take(query.limit).toList()));
  }

  @override
  Stream<Result<PartyDetails?>> watchDetails(String partyId) =>
      Stream.value(Ok(details?.id == partyId ? details : null));

  @override
  Future<Result<List<PhoneMatch>>> findByPhone(
    String normalizedPhone, {
    String? excludePartyId,
  }) async => Ok(phoneMatches);

  @override
  Future<Result<String>> create(PartyDraft draft) {
    created.add(draft);
    return _write('p-new');
  }

  @override
  Future<Result<void>> update(String partyId, PartyDraft draft) =>
      _write<void>(null);

  @override
  Future<Result<void>> setArchived(String partyId, {required bool archived}) {
    archiveCalls++;
    return _write<void>(null);
  }

  @override
  Future<Result<void>> postOpeningBalance(OpeningBalancePosting posting) {
    postings.add(posting);
    return _write<void>(null);
  }
}

class FakeDashboardRepository implements DashboardRepository {
  FakeDashboardRepository(this.result);

  Result<DashboardSummary> result;

  @override
  Stream<Result<DashboardSummary>> watchSummary() => Stream.value(result);
}

DashboardSummary dashboardFixture({bool empty = false}) => DashboardSummary(
  shopName: 'Test Kirana',
  today: BusinessDate(2026, 11, 15),
  customers: empty
      ? RoleTotals.empty
      : RoleTotals(
          owed: Money.fromPaise(130000),
          advance: Money.fromPaise(20000),
          accountsWithDues: 1,
          accounts: 2,
        ),
  suppliers: empty
      ? RoleTotals.empty
      : RoleTotals(
          owed: Money.fromPaise(140000),
          advance: Money.zero,
          accountsWithDues: 1,
          accounts: 1,
        ),
  todayCredit: Money.zero,
  todayCollections: Money.zero,
  todayExpenses: Money.zero,
  recent: empty
      ? const []
      : [
          ActivityItem(
            partyId: 'p-ravi',
            partyName: 'Ravi Kumar',
            role: PartyRole.customer,
            type: TransactionType.openingBalance,
            signedAmount: Money.fromPaise(30000),
            effectiveAt: DateTime.utc(2026, 11, 15, 6),
          ),
        ],
);

class FakeShopRepository implements ShopRepository {
  FakeShopRepository({this.shop});

  Shop? shop;
  Failure? failNextWrite;
  int createCalls = 0;

  @override
  Future<Result<Shop?>> getShop() async => Ok(shop);

  @override
  Stream<Result<Shop?>> watchShop() => Stream.value(Ok(shop));

  @override
  Future<Result<Shop>> createShop({
    required ShopProfile profile,
    required String localeCode,
    required Money openingCash,
  }) async {
    createCalls++;
    final failure = failNextWrite;
    failNextWrite = null;
    if (failure != null) return Err(failure);
    return Ok(
      shop = Shop(id: 's-1', profile: profile, timeZone: 'Asia/Kolkata'),
    );
  }

  @override
  Future<Result<Shop>> updateProfile(String shopId, ShopProfile profile) async {
    final failure = failNextWrite;
    failNextWrite = null;
    if (failure != null) return Err(failure);
    return Ok(
      shop = Shop(id: shopId, profile: profile, timeZone: 'Asia/Kolkata'),
    );
  }
}

/// Ledger with fixed lines; [post] records what it was asked to post.
class FakeLedgerRepository implements LedgerRepository {
  FakeLedgerRepository({this.lines = const [], this.detail});

  List<LedgerLine> lines;
  TransactionDetail? detail;
  final List<EntryPosting> posted = [];
  final List<ReverseTransactionCommand> reversed = [];
  Failure? failNextPost;

  @override
  Stream<Result<List<LedgerLine>>> watchLedger(String accountId, int limit) =>
      Stream.value(Ok(lines.take(limit).toList()));

  @override
  Future<Result<PostedEntry>> post(EntryPosting posting) async {
    posted.add(posting);
    final failure = failNextPost;
    failNextPost = null;
    if (failure != null) return Err(failure);
    return Ok(PostedEntry(balanceAfter: posting.signedAmount));
  }

  @override
  Future<Result<TransactionDetail?>> getTransactionDetail(
    String transactionId,
  ) async => Ok(detail);

  @override
  Future<Result<String>> reverse(ReverseTransactionCommand command) async {
    reversed.add(command);
    final failure = failNextPost;
    failNextPost = null;
    if (failure != null) return Err(failure);
    return const Ok('rev-1');
  }
}

/// §5.3 customer fixture as ledger lines, newest first.
final List<LedgerLine> fixtureLedger = [
  LedgerLine(
    entryId: 'e4',
    type: TransactionType.customerPayment,
    signedAmount: Money.fromPaise(-100000),
    runningBalance: Money.fromPaise(130000),
    effectiveAt: DateTime.utc(2026, 11, 15, 6),
    method: PaymentMethod.upi,
  ),
  LedgerLine(
    entryId: 'e3',
    type: TransactionType.customerCredit,
    signedAmount: Money.fromPaise(50000),
    runningBalance: Money.fromPaise(230000),
    effectiveAt: DateTime.utc(2026, 11, 14, 6),
    description: 'Rice and dal',
    dueAt: DateTime.utc(2026, 11, 30),
  ),
  LedgerLine(
    entryId: 'e1',
    type: TransactionType.openingBalance,
    signedAmount: Money.fromPaise(30000),
    runningBalance: Money.fromPaise(30000),
    effectiveAt: DateTime.utc(2026, 11, 1, 6),
  ),
];

class FakeDataResetRepository implements DataResetRepository {
  Failure? failure;
  int calls = 0;

  @override
  Future<Result<void>> eraseAllData() async {
    calls++;
    final f = failure;
    return f == null ? const Ok(null) : Err(f);
  }
}

class FakeExpenseRepository implements ExpenseRepository {
  FakeExpenseRepository({List<ExpenseCategoryItem>? categories})
    : categories =
          categories ??
          [
            for (final (i, name) in defaultExpenseCategories.indexed)
              ExpenseCategoryItem(id: 'cat-$i', name: name, isDefault: true),
          ];

  List<ExpenseCategoryItem> categories;
  List<ExpenseRecord> records = [];

  @override
  Stream<Result<List<ExpenseCategoryItem>>> watchCategories() =>
      Stream.value(Ok(categories));

  @override
  Stream<Result<List<ExpenseRecord>>> watchExpenses({int limit = 30}) =>
      Stream.value(Ok(records.take(limit).toList()));

  @override
  Future<Result<String>> createCategory(String name) async {
    final id = 'cat-custom-${categories.length}';
    categories = [
      ...categories,
      ExpenseCategoryItem(id: id, name: name, isDefault: false),
    ];
    return Ok(id);
  }

  @override
  Future<Result<void>> archiveCategory(String categoryId) async {
    categories = categories.where((c) => c.id != categoryId).toList();
    return const Ok(null);
  }

  @override
  Future<Result<String>> record(ExpensePosting posting) async =>
      const Ok('txn-exp-1');
}

CashBookSnapshot cashBookFixture() {
  final cash = MoneyAccountSummary(
    id: 'ma-cash',
    name: 'Cash',
    accountType: MoneyAccountType.cash,
    openingBalance: Money.fromPaise(450000),
    totalInflows: Money.fromPaise(320000),
    totalOutflows: Money.fromPaise(145000),
    balance: Money.fromPaise(625000),
  );
  final bank = MoneyAccountSummary(
    id: 'ma-bank',
    name: 'Bank & UPI',
    accountType: MoneyAccountType.bank,
    openingBalance: Money.zero,
    totalInflows: Money.fromPaise(240000),
    totalOutflows: Money.fromPaise(80000),
    balance: Money.fromPaise(160000),
  );
  return CashBookSnapshot(
    today: BusinessDate(2026, 11, 15),
    accounts: [cash, bank],
    selectedAccount: cash,
    periodInflows: Money.fromPaise(320000),
    periodOutflows: Money.fromPaise(145000),
    movements: [
      CashBookMovement(
        movementId: 'mv-1',
        transactionId: 't-1',
        type: TransactionType.customerPayment,
        direction: MovementDirection.inflow,
        method: PaymentMethod.cash,
        amount: Money.fromPaise(120000),
        effectiveAt: DateTime.utc(2026, 11, 15, 6),
        businessDate: '2026-11-15',
        isReversed: false,
        partyName: 'Ravi Kumar',
      ),
      CashBookMovement(
        movementId: 'mv-2',
        transactionId: 't-2',
        type: TransactionType.expense,
        direction: MovementDirection.outflow,
        method: PaymentMethod.cash,
        amount: Money.fromPaise(45000),
        effectiveAt: DateTime.utc(2026, 11, 15, 5),
        businessDate: '2026-11-15',
        isReversed: false,
        expenseCategory: 'Electricity',
        description: 'Monthly shop bill',
      ),
    ],
  );
}

class FakeCashBookRepository implements CashBookRepository {
  FakeCashBookRepository([CashBookSnapshot? snapshot])
    : snapshot = snapshot ?? cashBookFixture();

  final CashBookSnapshot snapshot;

  @override
  Stream<Result<CashBookSnapshot>> watchCashBook({
    String? accountId,
    CashBookPeriod period = CashBookPeriod.last30Days,
    int limit = 50,
  }) => Stream.value(Ok(snapshot));

  @override
  Future<Result<String>> postAdjustment({
    required String moneyAccountId,
    required MovementDirection direction,
    required Money amount,
    required String reason,
    required String operationId,
  }) async => const Ok('txn-adj-1');
}

DailyClosingOverview dailyClosingFixture() {
  final rev1 = DailyClosingRecord(
    id: 'dc-1',
    moneyAccountId: 'ma-cash',
    businessDate: '2026-11-14',
    expectedCash: Money.fromPaise(625000),
    countedCash: Money.fromPaise(620000),
    variance: Money.fromPaise(-5000),
    denominations: DenominationBreakdown.empty
        .withCount(500, 10)
        .withCount(200, 5)
        .withCount(100, 2),
    revisionNumber: 1,
    createdAt: DateTime.utc(2026, 11, 14, 15, 30),
    note: 'Evening drawer check',
  );
  return DailyClosingOverview(
    cashAccountId: 'ma-cash',
    cashAccountName: 'Cash',
    today: BusinessDate(2026, 11, 15),
    expectedCash: Money.fromPaise(625000),
    history: [rev1],
  );
}

class FakeDailyClosingRepository implements DailyClosingRepository {
  FakeDailyClosingRepository([DailyClosingOverview? overview])
    : overview = overview ?? dailyClosingFixture();

  final DailyClosingOverview overview;

  @override
  Stream<Result<DailyClosingOverview>> watchOverview() =>
      Stream.value(Ok(overview));

  @override
  Future<Result<DailyClosingRecord>> saveClosing(
    SaveDailyClosingCommand command,
  ) async => Ok(
    DailyClosingRecord(
      id: 'dc-new',
      moneyAccountId: overview.cashAccountId,
      businessDate: overview.today.toIso(),
      expectedCash: overview.expectedCash,
      countedCash: command.denominations.total,
      variance: command.denominations.total - overview.expectedCash,
      denominations: command.denominations,
      revisionNumber: 1,
      createdAt: DateTime.utc(2026, 11, 15, 16),
      note: command.note.isEmpty ? null : command.note,
    ),
  );
}

ReportsSnapshot reportsFixture() {
  final today = BusinessDate(2026, 11, 15);
  return ReportsSnapshot(
    today: today,
    period: ReportPeriod.last30Days,
    creditGiven: Money.fromPaise(1850000),
    customerCollections: Money.fromPaise(1240000),
    supplierPurchases: Money.fromPaise(1120000),
    supplierPayments: Money.fromPaise(840000),
    totalExpenses: Money.fromPaise(265000),
    customerDues: [
      OutstandingPartyItem(
        partyId: 'p-ravi',
        accountId: 'a-ravi',
        partyName: 'Ravi Kumar',
        role: PartyRole.customer,
        balance: Money.fromPaise(180000),
      ),
      OutstandingPartyItem(
        partyId: 'p-sita',
        accountId: 'a-sita',
        partyName: 'Sita Devi',
        role: PartyRole.customer,
        balance: Money.fromPaise(95000),
      ),
    ],
    customerAdvances: [
      OutstandingPartyItem(
        partyId: 'p-anita',
        accountId: 'a-anita',
        partyName: 'Anita Sharma',
        role: PartyRole.customer,
        balance: Money.fromPaise(-30000),
      ),
    ],
    supplierDues: [
      OutstandingPartyItem(
        partyId: 'p-metro',
        accountId: 'a-metro',
        partyName: 'Metro Wholesale',
        role: PartyRole.supplier,
        balance: Money.fromPaise(420000),
      ),
    ],
    supplierAdvances: const [],
    customerAging: computeAgingBuckets(
      today: today,
      charges: [
        OpenChargeForAging(
          entryId: 'c1',
          partyId: 'p-ravi',
          partyName: 'Ravi Kumar',
          openAmount: Money.fromPaise(60000),
          referenceDate: BusinessDate(2026, 11, 12),
        ),
        OpenChargeForAging(
          entryId: 'c2',
          partyId: 'p-sita',
          partyName: 'Sita Devi',
          openAmount: Money.fromPaise(95000),
          referenceDate: BusinessDate(2026, 11, 3),
        ),
        OpenChargeForAging(
          entryId: 'c3',
          partyId: 'p-ravi',
          partyName: 'Ravi Kumar',
          openAmount: Money.fromPaise(120000),
          referenceDate: BusinessDate(2026, 10, 10),
        ),
      ],
    ),
    supplierAging: computeAgingBuckets(
      today: today,
      charges: [
        OpenChargeForAging(
          entryId: 's1',
          partyId: 'p-metro',
          partyName: 'Metro Wholesale',
          openAmount: Money.fromPaise(420000),
          referenceDate: BusinessDate(2026, 10, 26),
        ),
      ],
    ),
    expenseCategories: [
      ExpenseCategorySummary(
        categoryName: 'Rent',
        total: Money.fromPaise(150000),
        entryCount: 1,
      ),
      ExpenseCategorySummary(
        categoryName: 'Electricity',
        total: Money.fromPaise(65000),
        entryCount: 2,
      ),
      ExpenseCategorySummary(
        categoryName: 'Transport',
        total: Money.fromPaise(50000),
        entryCount: 3,
      ),
    ],
  );
}

class FakeReportsRepository implements ReportsRepository {
  FakeReportsRepository([ReportsSnapshot? snapshot])
    : snapshot = snapshot ?? reportsFixture();

  final ReportsSnapshot snapshot;

  @override
  Stream<Result<ReportsSnapshot>> watchReports(ReportPeriod period) =>
      Stream.value(Ok(snapshot));
}

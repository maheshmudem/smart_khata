import 'package:smart_khata/core/date_time/clock.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/ids/id_generator.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/daily_closing/domain/daily_closing.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/parties/domain/party.dart';
import 'package:smart_khata/features/parties/domain/party_repository.dart';
import 'package:smart_khata/features/shop/domain/shop.dart';
import 'package:smart_khata/features/shop/domain/shop_repository.dart';

/// Populates a realistic offline Indian Kirana store dataset through the real
/// domain repositories so every financial invariant (integer paise, append-only
/// ledger, FIFO allocations, separate customer/supplier accounts, Invariant 12
/// daily closing) stays strictly enforced.
final class SeedSampleShopData {
  const SeedSampleShopData({
    required this._shops,
    required this._parties,
    required this._ledger,
    required this._expenses,
    required this._saveDailyClosing,
    required this._clock,
    required this._ids,
  });

  final ShopRepository _shops;
  final PartyRepository _parties;
  final LedgerRepository _ledger;
  final ExpenseRepository _expenses;
  final SaveDailyClosing _saveDailyClosing;
  final Clock _clock;
  final IdGenerator _ids;

  /// Seeds sample customers, suppliers, bills, payments, expenses, and a
  /// tallied daily cash count. Creates a default shop if none exists yet.
  Future<Result<void>> call({String localeCode = 'en'}) async {
    final existingShop = await _shops.getShop();
    if (existingShop case Err(:final failure)) return Err(failure);

    final createdFreshShop = existingShop.valueOrNull == null;
    if (createdFreshShop) {
      final created = await _shops.createShop(
        profile: const ShopProfile(
          name: 'Sri Lakshmi Kirana',
          ownerName: 'Ramesh Rao',
          phone: '9876543210',
          address: '14-2 Main Bazaar, Jubilee Road',
          locality: 'Hyderabad',
        ),
        localeCode: localeCode,
        openingCash: Money.fromPaise(500000),
      );
      if (created case Err(:final failure)) return Err(failure);
    }

    final now = _clock.nowUtc();
    DateTime daysAgo(int days) => now.subtract(Duration(days: days));
    DateTime daysAhead(int days) => now.add(Duration(days: days));

    Future<Result<PartyDetails>> createParty({
      required String name,
      required Set<PartyRole> roles,
      String? phone,
      String? locality,
      Money? creditLimit,
      Map<PartyRole, int> openingPaise = const {},
    }) async {
      final created = await _parties.create(
        PartyDraft(
          name: name,
          roles: roles,
          phone: phone,
          locality: locality,
          creditLimit: creditLimit,
        ),
      );
      if (created case Err(:final failure)) return Err(failure);
      final id = created.valueOrNull!;
      final detailsResult = await _parties.watchDetails(id).first;
      if (detailsResult case Err(:final failure)) return Err(failure);
      final details = detailsResult.valueOrNull!;
      for (final MapEntry(key: role, value: paise) in openingPaise.entries) {
        final account = details.account(role);
        if (account == null) continue;
        final posted = await _parties.postOpeningBalance(
          OpeningBalancePosting(
            accountId: account.accountId,
            signedAmount: Money.fromPaise(paise),
            operationId: _ids.newId(),
          ),
        );
        if (posted case Err(:final failure)) return Err(failure);
      }
      return Ok(details);
    }

    // 1. Dual-role Customer + Supplier (Anil Traders) with overdue bills & FIFO.
    final anilResult = await createParty(
      name: 'Anil Traders',
      roles: const {PartyRole.customer, PartyRole.supplier},
      phone: '9000000007',
      locality: 'Begum Bazaar',
      creditLimit: Money.fromPaise(500000),
      openingPaise: const {
        PartyRole.customer: 300000,
        PartyRole.supplier: 420000,
      },
    );
    if (anilResult case Err(:final failure)) return Err(failure);
    final anil = anilResult.valueOrNull!;

    // 2. Customer with 8-15d & 16-30d aging bills.
    final lakshmiResult = await createParty(
      name: 'Lakshmi Devi',
      roles: const {PartyRole.customer},
      phone: '9700000042',
      locality: 'SR Nagar',
      creditLimit: Money.fromPaise(400000),
    );
    if (lakshmiResult case Err(:final failure)) return Err(failure);
    final lakshmi = lakshmiResult.valueOrNull!;

    // 3. Customer with 30+d aging bill & partial cash payment.
    final raviResult = await createParty(
      name: 'Ravi Kumar',
      roles: const {PartyRole.customer},
      phone: '9876543211',
      locality: 'Ameerpet',
    );
    if (raviResult case Err(:final failure)) return Err(failure);
    final ravi = raviResult.valueOrNull!;

    // 4. Customer holding an advance balance.
    final sureshResult = await createParty(
      name: 'Suresh Reddy',
      roles: const {PartyRole.customer},
      phone: '9848011223',
      openingPaise: const {PartyRole.customer: -20000},
    );
    if (sureshResult case Err(:final failure)) return Err(failure);

    // 5. Settled customer (₹0 due).
    final meenaResult = await createParty(
      name: 'Meena Kirana',
      roles: const {PartyRole.customer},
      phone: '9600000023',
    );
    if (meenaResult case Err(:final failure)) return Err(failure);

    // 6. Dedicated supplier.
    final balajiResult = await createParty(
      name: 'Sri Balaji Wholesale',
      roles: const {PartyRole.supplier},
      phone: '9123456780',
      locality: 'Osmangunj',
      openingPaise: const {PartyRole.supplier: 140000},
    );
    if (balajiResult case Err(:final failure)) return Err(failure);
    final balaji = balajiResult.valueOrNull!;

    // Post realistic customer & supplier ledger entries.
    final postings = <EntryPosting>[
      EntryPosting(
        accountId: anil.account(PartyRole.customer)!.accountId,
        type: EntryType.customerCredit,
        amount: Money.fromPaise(125000),
        operationId: _ids.newId(),
        description: 'Monthly groceries (25kg rice + dal)',
        dueAt: daysAgo(5),
      ),
      EntryPosting(
        accountId: anil.account(PartyRole.customer)!.accountId,
        type: EntryType.customerPayment,
        amount: Money.fromPaise(250000),
        operationId: _ids.newId(),
        method: PaymentMethod.upi,
        description: 'PhonePe transfer',
      ),
      EntryPosting(
        accountId: anil.account(PartyRole.customer)!.accountId,
        type: EntryType.customerCredit,
        amount: Money.fromPaise(48050),
        operationId: _ids.newId(),
        description: 'Sunflower oil & spices',
        dueAt: daysAgo(3),
      ),
      EntryPosting(
        accountId: lakshmi.account(PartyRole.customer)!.accountId,
        type: EntryType.customerCredit,
        amount: Money.fromPaise(145050),
        operationId: _ids.newId(),
        description: 'Monthly staples',
        dueAt: daysAgo(20),
      ),
      EntryPosting(
        accountId: lakshmi.account(PartyRole.customer)!.accountId,
        type: EntryType.customerCredit,
        amount: Money.fromPaise(98000),
        operationId: _ids.newId(),
        description: 'Festival provisions',
        dueAt: daysAgo(10),
      ),
      EntryPosting(
        accountId: ravi.account(PartyRole.customer)!.accountId,
        type: EntryType.customerCredit,
        amount: Money.fromPaise(180000),
        operationId: _ids.newId(),
        description: 'Sugar & flour bags',
        dueAt: daysAgo(36),
      ),
      EntryPosting(
        accountId: ravi.account(PartyRole.customer)!.accountId,
        type: EntryType.customerPayment,
        amount: Money.fromPaise(60000),
        operationId: _ids.newId(),
        method: PaymentMethod.cash,
        description: 'Counter cash part payment',
      ),
      EntryPosting(
        accountId: anil.account(PartyRole.supplier)!.accountId,
        type: EntryType.supplierPurchase,
        amount: Money.fromPaise(240000),
        operationId: _ids.newId(),
        description: 'Wholesale dal & oil cartons',
        dueAt: daysAhead(7),
      ),
      EntryPosting(
        accountId: anil.account(PartyRole.supplier)!.accountId,
        type: EntryType.supplierPayment,
        amount: Money.fromPaise(100000),
        operationId: _ids.newId(),
        method: PaymentMethod.bankTransfer,
        description: 'NEFT supplier settlement',
      ),
      EntryPosting(
        accountId: balaji.account(PartyRole.supplier)!.accountId,
        type: EntryType.supplierPurchase,
        amount: Money.fromPaise(185000),
        operationId: _ids.newId(),
        description: 'Tea & masala bulk stock',
        dueAt: daysAgo(12),
      ),
    ];

    for (final posting in postings) {
      final res = await _ledger.post(posting);
      if (res case Err(:final failure)) return Err(failure);
    }

    // Seed categorized shop expenses across 4 distinct categories.
    final catResult = await _expenses.watchCategories().first;
    if (catResult case Err(:final failure)) return Err(failure);
    final categories = catResult.valueOrNull!;
    String categoryIdFor(String name) => categories
        .firstWhere(
          (c) => c.name.toLowerCase() == name.toLowerCase(),
          orElse: () => categories.first,
        )
        .id;

    final expenses = <ExpensePosting>[
      ExpensePosting(
        categoryId: categoryIdFor('Rent'),
        amount: Money.fromPaise(150000),
        method: PaymentMethod.cash,
        operationId: _ids.newId(),
        payee: 'Shop Landlord',
        note: 'Monthly shop rent',
      ),
      ExpensePosting(
        categoryId: categoryIdFor('Electricity'),
        amount: Money.fromPaise(65000),
        method: PaymentMethod.upi,
        operationId: _ids.newId(),
        payee: 'TSSPDCL',
        note: 'Shop power bill',
      ),
      ExpensePosting(
        categoryId: categoryIdFor('Transport'),
        amount: Money.fromPaise(32000),
        method: PaymentMethod.cash,
        operationId: _ids.newId(),
        payee: 'Auto delivery',
        note: 'Wholesale market tempo',
      ),
      ExpensePosting(
        categoryId: categoryIdFor('Tea & snacks'),
        amount: Money.fromPaise(18000),
        method: PaymentMethod.cash,
        operationId: _ids.newId(),
        payee: 'Counter refreshments',
        note: 'Staff tea and snacks',
      ),
    ];

    for (final exp in expenses) {
      final res = await _expenses.record(exp);
      if (res case Err(:final failure)) return Err(failure);
    }

    // Record a tallied Day-End Cash Closing snapshot (₹3,600 on fresh shop:
    // ₹5,000 opening + ₹600 cash payment - ₹2,000 cash expenses = ₹3,600).
    if (createdFreshShop) {
      final closing = await _saveDailyClosing(
        SaveDailyClosingCommand(
          denominations: DenominationBreakdown.empty
              .withCount(500, 7)
              .withCount(100, 1),
          note: 'Evening drawer check',
        ),
      );
      if (closing case Err(:final failure)) return Err(failure);
    }

    return const Ok(null);
  }
}

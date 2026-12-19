import 'package:equatable/equatable.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';

/// Period selector for Reports & Analytics (SK-0806).
enum ReportPeriod { today, last7Days, last30Days, thisMonth, all }

/// One party account balance in the Outstanding report (dues and advances kept
/// in separate sections per SK-0803).
final class OutstandingPartyItem extends Equatable {
  const OutstandingPartyItem({
    required this.partyId,
    required this.accountId,
    required this.partyName,
    required this.role,
    required this.balance,
    this.phone,
  });

  final String partyId;
  final String accountId;
  final String partyName;
  final PartyRole role;

  /// Positive = normal due; negative = advance.
  final Money balance;
  final String? phone;

  @override
  List<Object?> get props => [
    partyId,
    accountId,
    partyName,
    role,
    balance,
    phone,
  ];
}

/// Charge-level aging buckets (schema §5.4).
enum AgingBucketKind { current0To7, days8To15, days16To30, over30Days }

/// One unpaid charge input to the pure aging calculator.
final class OpenChargeForAging extends Equatable {
  const OpenChargeForAging({
    required this.entryId,
    required this.partyId,
    required this.partyName,
    required this.openAmount,
    required this.referenceDate,
  });

  final String entryId;
  final String partyId;
  final String partyName;
  final Money openAmount;

  /// The charge's due date if present, otherwise its effective business date
  /// (schema §5.4).
  final BusinessDate referenceDate;

  @override
  List<Object?> get props => [
    entryId,
    partyId,
    partyName,
    openAmount,
    referenceDate,
  ];
}

/// One aged bucket with total open amount and party breakdown.
final class AgingBucketSummary extends Equatable {
  const AgingBucketSummary({
    required this.kind,
    required this.total,
    required this.chargeCount,
    required this.charges,
  });

  final AgingBucketKind kind;
  final Money total;
  final int chargeCount;
  final List<OpenChargeForAging> charges;

  @override
  List<Object?> get props => [kind, total, chargeCount, charges];
}

/// Pure charge-level aging computation (SK-0804, schema §5.4).
///
/// Ages each open charge from its `due_at ?? effective_at` business date
/// against [today]. Charges not yet due or aged 0–7 days land in
/// [AgingBucketKind.current0To7].
List<AgingBucketSummary> computeAgingBuckets({
  required BusinessDate today,
  required List<OpenChargeForAging> charges,
}) {
  final buckets = <AgingBucketKind, List<OpenChargeForAging>>{
    for (final k in AgingBucketKind.values) k: [],
  };

  for (final charge in charges) {
    if (!charge.openAmount.isPositive) continue;
    final ageDays = today.differenceInDays(charge.referenceDate);
    final kind = switch (ageDays) {
      <= 7 => AgingBucketKind.current0To7,
      <= 15 => AgingBucketKind.days8To15,
      <= 30 => AgingBucketKind.days16To30,
      _ => AgingBucketKind.over30Days,
    };
    buckets[kind]!.add(charge);
  }

  return [
    for (final kind in AgingBucketKind.values)
      AgingBucketSummary(
        kind: kind,
        total: Money.sum(buckets[kind]!.map((c) => c.openAmount)),
        chargeCount: buckets[kind]!.length,
        charges: List.unmodifiable(buckets[kind]!),
      ),
  ];
}

/// Aggregated expense spend for one category snapshot.
final class ExpenseCategorySummary extends Equatable {
  const ExpenseCategorySummary({
    required this.categoryName,
    required this.total,
    required this.entryCount,
  });

  final String categoryName;
  final Money total;
  final int entryCount;

  @override
  List<Object?> get props => [categoryName, total, entryCount];
}

/// Period money-movement split across Cash vs Online (UPI & Bank transfer).
///
/// Pure integer paise derived read-only from `money_movements`.
final class PaymentChannelSummary extends Equatable {
  const PaymentChannelSummary({
    this.cashIn = Money.zero,
    this.upiIn = Money.zero,
    this.bankIn = Money.zero,
    this.cashOut = Money.zero,
    this.upiOut = Money.zero,
    this.bankOut = Money.zero,
  });

  static const PaymentChannelSummary empty = PaymentChannelSummary();

  final Money cashIn;
  final Money upiIn;
  final Money bankIn;
  final Money cashOut;
  final Money upiOut;
  final Money bankOut;

  Money get totalIn => cashIn + upiIn + bankIn;
  Money get totalOut => cashOut + upiOut + bankOut;
  Money get onlineIn => upiIn + bankIn;
  Money get onlineOut => upiOut + bankOut;
  bool get hasActivity => totalIn.isPositive || totalOut.isPositive;

  @override
  List<Object?> get props => [cashIn, upiIn, bankIn, cashOut, upiOut, bankOut];
}

/// Full offline analytical snapshot rendered by the Reports tab (SK-0803..0806).
///
/// Never computes or displays "Profit" (Rule 13).
final class ReportsSnapshot extends Equatable {
  const ReportsSnapshot({
    required this.today,
    required this.period,
    required this.creditGiven,
    required this.customerCollections,
    required this.supplierPurchases,
    required this.supplierPayments,
    required this.totalExpenses,
    required this.customerDues,
    required this.customerAdvances,
    required this.supplierDues,
    required this.supplierAdvances,
    required this.customerAging,
    required this.supplierAging,
    required this.expenseCategories,
    this.paymentChannels = PaymentChannelSummary.empty,
  });

  final BusinessDate today;
  final ReportPeriod period;
  final Money creditGiven;
  final Money customerCollections;
  final Money supplierPurchases;
  final Money supplierPayments;
  final Money totalExpenses;
  final List<OutstandingPartyItem> customerDues;
  final List<OutstandingPartyItem> customerAdvances;
  final List<OutstandingPartyItem> supplierDues;
  final List<OutstandingPartyItem> supplierAdvances;
  final List<AgingBucketSummary> customerAging;
  final List<AgingBucketSummary> supplierAging;
  final List<ExpenseCategorySummary> expenseCategories;
  final PaymentChannelSummary paymentChannels;

  Money get totalCustomerDue =>
      Money.sum(customerDues.map((e) => e.balance.abs()));
  Money get totalCustomerAdvance =>
      Money.sum(customerAdvances.map((e) => e.balance.abs()));
  Money get totalSupplierDue =>
      Money.sum(supplierDues.map((e) => e.balance.abs()));
  Money get totalSupplierAdvance =>
      Money.sum(supplierAdvances.map((e) => e.balance.abs()));

  @override
  List<Object?> get props => [
    today,
    period,
    creditGiven,
    customerCollections,
    supplierPurchases,
    supplierPayments,
    totalExpenses,
    customerDues,
    customerAdvances,
    supplierDues,
    supplierAdvances,
    customerAging,
    supplierAging,
    expenseCategories,
    paymentChannels,
  ];
}

// Repository boundary isolates domain from Drift DAO implementation.
// ignore: one_member_abstracts
abstract interface class ReportsRepository {
  Stream<Result<ReportsSnapshot>> watchReports(ReportPeriod period);
}

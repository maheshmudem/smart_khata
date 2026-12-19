import 'package:equatable/equatable.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';

/// Totals for one side of the business. Owed and advance are kept apart
/// (PRD 9.5); customer and supplier totals are never combined.
final class RoleTotals extends Equatable {
  const RoleTotals({
    required this.owed,
    required this.advance,
    required this.accountsWithDues,
    required this.accounts,
  });

  static const RoleTotals empty = RoleTotals(
    owed: Money.zero,
    advance: Money.zero,
    accountsWithDues: 0,
    accounts: 0,
  );

  /// Sum of positive balances.
  final Money owed;

  /// Sum of advance magnitudes (negative balances).
  final Money advance;
  final int accountsWithDues;
  final int accounts;

  @override
  List<Object?> get props => [owed, advance, accountsWithDues, accounts];
}

/// One recent ledger or expense line for the Home activity stream.
final class ActivityItem extends Equatable {
  const ActivityItem({
    required this.partyId,
    required this.partyName,
    required this.role,
    required this.type,
    required this.signedAmount,
    required this.effectiveAt,
    this.transactionId = '',
    this.description,
    this.paymentMethod,
    this.isExpense = false,
  });

  final String partyId;
  final String partyName;
  final PartyRole role;
  final TransactionType type;
  final Money signedAmount;
  final DateTime effectiveAt;
  final String transactionId;

  /// Optional entry note or expense memo shown as crisp secondary context.
  final String? description;

  /// Payment channel (`cash`, `upi`, `bankTransfer`, etc.) when money moved.
  final PaymentMethod? paymentMethod;

  /// True for shop expense rows (`partyId` is empty; `partyName` is category).
  final bool isExpense;

  @override
  List<Object?> get props => [
    partyId,
    partyName,
    role,
    type,
    signedAmount,
    effectiveAt,
    transactionId,
    description,
    paymentMethod,
    isExpense,
  ];
}

/// Priority follow-up alert kinds surfaced on the Home command center.
enum ActionableAlertKind {
  /// Active customer with one or more open overdue credit bills.
  overdueCustomer,

  /// Active supplier with open overdue or due-within-3-days purchase bills.
  overdueSupplier,

  /// Active customer at or above 80% of their configured credit limit.
  nearCreditLimit,
}

/// One actionable follow-up card derived from live ledger balances and bills.
///
/// Customer and supplier items are strictly separated (Invariant 4).
final class ActionableAlert extends Equatable {
  const ActionableAlert({
    required this.kind,
    required this.partyId,
    required this.partyName,
    required this.role,
    required this.amount,
    this.secondaryAmount,
    this.daysCount = 0,
    this.billCount = 1,
    this.phone,
  });

  final ActionableAlertKind kind;
  final String partyId;
  final String partyName;
  final PartyRole role;

  /// Open overdue amount (bill alerts) or current customer balance (limit alert).
  final Money amount;

  /// Configured credit limit for [ActionableAlertKind.nearCreditLimit].
  final Money? secondaryAmount;

  /// Positive = days overdue; 0 = due today; negative = due in `abs` days.
  final int daysCount;
  final int billCount;
  final String? phone;

  /// Integer credit-limit utilization percentage (`0..999`), or `0` if N/A.
  int get utilizationPercent {
    final limit = secondaryAmount?.paise ?? 0;
    if (limit <= 0 || amount.paise <= 0) return 0;
    return (amount.paise * 100) ~/ limit;
  }

  @override
  List<Object?> get props => [
    kind,
    partyId,
    partyName,
    role,
    amount,
    secondaryAmount,
    daysCount,
    billCount,
    phone,
  ];
}

/// One business-day point on the 7-day Home pulse chart.
final class DailyPulsePoint extends Equatable {
  const DailyPulsePoint({
    required this.date,
    required this.credit,
    required this.collected,
    required this.expenses,
    required this.purchases,
  });

  final BusinessDate date;
  final Money credit;
  final Money collected;
  final Money expenses;
  final Money purchases;

  @override
  List<Object?> get props => [date, credit, collected, expenses, purchases];
}

/// Today's cash-drawer snapshot state (read-only from `daily_closings`).
enum TodayClosingState { notClosed, tallied, short, excess }

/// Live read-only summary of today's latest cash-drawer closing snapshot.
///
/// Never mutates `money_movements` (Invariant 7 / 12).
final class TodayClosingStatus extends Equatable {
  const TodayClosingStatus({
    required this.state,
    required this.variance,
    required this.counted,
    required this.revisionNumber,
  });

  static const TodayClosingStatus notClosed = TodayClosingStatus(
    state: TodayClosingState.notClosed,
    variance: Money.zero,
    counted: Money.zero,
    revisionNumber: 0,
  );

  final TodayClosingState state;

  /// Non-negative variance magnitude (`Money.zero` when tallied or not closed).
  final Money variance;
  final Money counted;
  final int revisionNumber;

  bool get isClosed => state != TodayClosingState.notClosed;

  @override
  List<Object?> get props => [state, variance, counted, revisionNumber];
}

/// Everything the Home dashboard shows (WF-010, FR-REP-001).
final class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.shopName,
    required this.today,
    required this.customers,
    required this.suppliers,
    required this.todayCredit,
    required this.todayCollections,
    required this.todayExpenses,
    required this.recent,
    this.cashBalance = Money.zero,
    this.bankBalance = Money.zero,
    this.overdueCount = 0,
    this.overdueTotal = Money.zero,
    this.supplierOverdueCount = 0,
    this.supplierOverdueTotal = Money.zero,
    this.alerts = const <ActionableAlert>[],
    this.weeklyPulse = const <DailyPulsePoint>[],
    this.todayClosing = TodayClosingStatus.notClosed,
  });

  final String shopName;

  /// The shop's business date, in the shop time zone.
  final BusinessDate today;
  final RoleTotals customers;
  final RoleTotals suppliers;
  final Money todayCredit;
  final Money todayCollections;
  final Money todayExpenses;
  final List<ActivityItem> recent;

  /// Derived Cash drawer balance (opening + inflows - outflows).
  final Money cashBalance;

  /// Derived Bank & UPI account balance (opening + inflows - outflows).
  final Money bankBalance;

  /// Count of open customer credit bills past their due date.
  final int overdueCount;

  /// Sum of remaining unpaid amounts across overdue customer bills.
  final Money overdueTotal;

  /// Count of open supplier purchase bills past their due date.
  final int supplierOverdueCount;

  /// Sum of remaining unpaid amounts across overdue supplier bills.
  final Money supplierOverdueTotal;

  /// Priority follow-up cards (overdue customers, overdue/due-soon suppliers,
  /// near credit-limit customers).
  final List<ActionableAlert> alerts;

  /// Seven consecutive days ending on [today], oldest first.
  final List<DailyPulsePoint> weeklyPulse;

  /// Read-only status of today's latest daily cash closing snapshot.
  final TodayClosingStatus todayClosing;

  bool get hasNoParties => customers.accounts == 0 && suppliers.accounts == 0;

  @override
  List<Object?> get props => [
    shopName,
    today,
    customers,
    suppliers,
    todayCredit,
    todayCollections,
    todayExpenses,
    recent,
    cashBalance,
    bankBalance,
    overdueCount,
    overdueTotal,
    supplierOverdueCount,
    supplierOverdueTotal,
    alerts,
    weeklyPulse,
    todayClosing,
  ];
}

// One stream method on purpose: the dashboard is one live query.
// ignore: one_member_abstracts
abstract interface class DashboardRepository {
  /// Re-emits whenever parties, ledgers or money change.
  Stream<Result<DashboardSummary>> watchSummary();
}

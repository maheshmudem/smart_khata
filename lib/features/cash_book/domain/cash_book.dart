import 'package:equatable/equatable.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';

/// Derived summary of one money account (`Cash`, `Bank & UPI`).
final class MoneyAccountSummary extends Equatable {
  const MoneyAccountSummary({
    required this.id,
    required this.name,
    required this.accountType,
    required this.openingBalance,
    required this.totalInflows,
    required this.totalOutflows,
    required this.balance,
  });

  final String id;
  final String name;
  final MoneyAccountType accountType;
  final Money openingBalance;
  final Money totalInflows;
  final Money totalOutflows;
  final Money balance;

  @override
  List<Object?> get props => [
    id,
    name,
    accountType,
    openingBalance,
    totalInflows,
    totalOutflows,
    balance,
  ];
}

/// One chronological inflow or outflow on a money account.
final class CashBookMovement extends Equatable {
  const CashBookMovement({
    required this.movementId,
    required this.transactionId,
    required this.type,
    required this.direction,
    required this.method,
    required this.amount,
    required this.effectiveAt,
    required this.businessDate,
    required this.isReversed,
    this.partyName,
    this.expenseCategory,
    this.description,
  });

  final String movementId;
  final String transactionId;
  final TransactionType type;
  final MovementDirection direction;
  final PaymentMethod method;
  final Money amount;
  final DateTime effectiveAt;
  final String businessDate;
  final bool isReversed;
  final String? partyName;
  final String? expenseCategory;
  final String? description;

  @override
  List<Object?> get props => [
    movementId,
    transactionId,
    type,
    direction,
    method,
    amount,
    effectiveAt,
    businessDate,
    isReversed,
    partyName,
    expenseCategory,
    description,
  ];
}

/// Date filter for the Cash Book view.
enum CashBookPeriod { today, last7Days, last30Days, all }

/// Live snapshot shown by the Cash Book screen.
final class CashBookSnapshot extends Equatable {
  const CashBookSnapshot({
    required this.today,
    required this.accounts,
    required this.selectedAccount,
    required this.periodInflows,
    required this.periodOutflows,
    required this.movements,
  });

  final BusinessDate today;
  final List<MoneyAccountSummary> accounts;
  final MoneyAccountSummary? selectedAccount;
  final Money periodInflows;
  final Money periodOutflows;
  final List<CashBookMovement> movements;

  @override
  List<Object?> get props => [
    today,
    accounts,
    selectedAccount,
    periodInflows,
    periodOutflows,
    movements,
  ];
}

abstract final class CashAdjustmentFields {
  static const String amount = 'amount';
  static const String reason = 'reason';
}

/// Explicit, reasoned cash or bank balance adjustment (separate from a daily
/// cash count per Invariant 7 & 12).
final class CashAdjustmentCommand extends Equatable {
  const CashAdjustmentCommand({
    required this.moneyAccountId,
    required this.direction,
    required this.amount,
    required this.reason,
    required this.operationId,
  });

  final String moneyAccountId;
  final MovementDirection direction;
  final Money? amount;
  final String reason;
  final String operationId;

  @override
  List<Object?> get props => [
    moneyAccountId,
    direction,
    amount,
    reason,
    operationId,
  ];
}

abstract interface class CashBookRepository {
  Stream<Result<CashBookSnapshot>> watchCashBook({
    String? accountId,
    CashBookPeriod period = CashBookPeriod.last30Days,
    int limit = 50,
  });

  Future<Result<String>> postAdjustment({
    required String moneyAccountId,
    required MovementDirection direction,
    required Money amount,
    required String reason,
    required String operationId,
  });
}

/// Validates and posts a reasoned cash/bank adjustment.
final class PostCashAdjustment {
  const PostCashAdjustment(this._cashBook);

  final CashBookRepository _cashBook;

  Future<Result<String>> call(CashAdjustmentCommand command) async {
    final errors = <String, ValidationError>{};
    final amount = command.amount;
    if (amount == null || !amount.isPositive) {
      errors[CashAdjustmentFields.amount] =
          ValidationError.amountMustBePositive;
    }
    final reason = command.reason.trim();
    if (reason.isEmpty) {
      errors[CashAdjustmentFields.reason] = ValidationError.required;
    }
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));

    return _cashBook.postAdjustment(
      moneyAccountId: command.moneyAccountId,
      direction: command.direction,
      amount: amount!,
      reason: reason,
      operationId: command.operationId,
    );
  }
}

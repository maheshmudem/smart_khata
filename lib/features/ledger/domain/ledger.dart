import 'package:equatable/equatable.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';

/// One line of a party account's ledger (WF-023), with the running balance
/// after it in ledger order (effective, recorded, ID; schema 5.5).
final class LedgerLine extends Equatable {
  const LedgerLine({
    required this.entryId,
    required this.type,
    required this.signedAmount,
    required this.runningBalance,
    required this.effectiveAt,
    this.transactionId = '',
    this.isReversed = false,
    this.description,
    this.dueAt,
    this.method,
  });

  final String entryId;
  final String transactionId;
  final TransactionType type;

  /// Positive raises the account's normal balance; negative settles it.
  final Money signedAmount;
  final Money runningBalance;
  final DateTime effectiveAt;
  final bool isReversed;
  final String? description;
  final DateTime? dueAt;

  /// How money moved, for a payment.
  final PaymentMethod? method;

  bool get isReversal => type == TransactionType.transactionReversal;

  @override
  List<Object?> get props => [
    entryId,
    transactionId,
    type,
    signedAmount,
    runningBalance,
    effectiveAt,
    isReversed,
    description,
    dueAt,
    method,
  ];
}

/// One money-account movement attached to a transaction.
final class TransactionMovementInfo extends Equatable {
  const TransactionMovementInfo({
    required this.accountName,
    required this.method,
    required this.direction,
    required this.amount,
  });

  final String accountName;
  final PaymentMethod method;
  final MovementDirection direction;
  final Money amount;

  @override
  List<Object?> get props => [accountName, method, direction, amount];
}

/// Net active allocation count & magnitude linked to a ledger entry.
final class TransactionAllocationSummary extends Equatable {
  const TransactionAllocationSummary({
    required this.activeCount,
    required this.activeAllocated,
  });

  static const TransactionAllocationSummary empty =
      TransactionAllocationSummary(activeCount: 0, activeAllocated: Money.zero);

  final int activeCount;
  final Money activeAllocated;

  @override
  List<Object?> get props => [activeCount, activeAllocated];
}

/// Full auditable detail of one posted transaction (WF-034 / SK-0408).
final class TransactionDetail extends Equatable {
  const TransactionDetail({
    required this.transactionId,
    required this.type,
    required this.amount,
    required this.effectiveAt,
    required this.recordedAt,
    required this.businessDate,
    required this.isReversed,
    required this.movements,
    this.partyName,
    this.partyRole,
    this.partyPhone,
    this.signedLedgerAmount,
    this.balanceBefore,
    this.balanceAfter,
    this.dueAt,
    this.description,
    this.referenceNumber,
    this.expenseCategoryName,
    this.expensePayee,
    this.shopName = '',
    this.shopOwner,
    this.shopPhone,
    this.shopLocality,
    this.reversalOfTransactionId,
    this.reversedByTransactionId,
    this.allocations = TransactionAllocationSummary.empty,
  });

  final String transactionId;
  final TransactionType type;
  final Money amount;
  final DateTime effectiveAt;
  final DateTime recordedAt;
  final String businessDate;
  final bool isReversed;
  final List<TransactionMovementInfo> movements;
  final String? partyName;
  final PartyRole? partyRole;
  final String? partyPhone;
  final Money? signedLedgerAmount;
  final Money? balanceBefore;
  final Money? balanceAfter;
  final DateTime? dueAt;
  final String? description;
  final String? referenceNumber;
  final String? expenseCategoryName;
  final String? expensePayee;
  final String shopName;
  final String? shopOwner;
  final String? shopPhone;
  final String? shopLocality;
  final String? reversalOfTransactionId;
  final String? reversedByTransactionId;
  final TransactionAllocationSummary allocations;

  bool get isReversal =>
      type == TransactionType.transactionReversal ||
      reversalOfTransactionId != null;

  bool get canReverse => !isReversed && !isReversal;

  /// Short human-readable voucher code (`SK-YYMMDD-XXXX`) derived
  /// deterministically from [businessDate] and [transactionId].
  String get voucherCode {
    final compactDate = businessDate.replaceAll('-', '');
    final yyMmDd = compactDate.length >= 8
        ? compactDate.substring(2, 8)
        : compactDate;
    final cleaned = transactionId
        .replaceAll(RegExp('[^A-Za-z0-9]'), '')
        .toUpperCase();
    final suffix = cleaned.length >= 4
        ? cleaned.substring(cleaned.length - 4)
        : cleaned.padLeft(4, '0');
    return 'SK-$yyMmDd-$suffix';
  }

  /// Primary payment method when money moved, or `null` for non-cash credit.
  PaymentMethod? get primaryMethod =>
      movements.isEmpty ? null : movements.first.method;

  @override
  List<Object?> get props => [
    transactionId,
    type,
    amount,
    effectiveAt,
    recordedAt,
    businessDate,
    isReversed,
    movements,
    partyName,
    partyRole,
    partyPhone,
    signedLedgerAmount,
    balanceBefore,
    balanceAfter,
    dueAt,
    description,
    referenceNumber,
    expenseCategoryName,
    expensePayee,
    shopName,
    shopOwner,
    shopPhone,
    shopLocality,
    reversalOfTransactionId,
    reversedByTransactionId,
    allocations,
  ];
}

/// A validated entry, ready to post in one database transaction.
final class EntryPosting extends Equatable {
  const EntryPosting({
    required this.accountId,
    required this.type,
    required this.amount,
    required this.operationId,
    this.method,
    this.dueAt,
    this.effectiveAt,
    this.description,
    this.referenceNumber,
  });

  final String accountId;
  final EntryType type;

  /// The magnitude; the sign comes from [type].
  final Money amount;
  final String operationId;

  /// Required for a payment, absent for a charge.
  final PaymentMethod? method;

  /// Optional due date for a charge (FR-LED-005).
  final DateTime? dueAt;

  /// Optional effective timestamp (defaults to clock now when omitted).
  final DateTime? effectiveAt;
  final String? description;

  /// Optional UTR / UPI transaction reference or bill slip number.
  final String? referenceNumber;

  /// The signed ledger effect.
  Money get signedAmount => type.isCharge ? amount : -amount;

  @override
  List<Object?> get props => [
    accountId,
    type,
    amount,
    operationId,
    method,
    dueAt,
    effectiveAt,
    description,
    referenceNumber,
  ];
}

/// What a committed entry did, for the success message and post-save bill.
final class PostedEntry extends Equatable {
  const PostedEntry({required this.balanceAfter, this.transactionId = ''});

  /// The account balance after the commit (ADR-016 sign).
  final Money balanceAfter;

  /// Committed `financial_transactions.id`, used to render the proof bill.
  final String transactionId;

  @override
  List<Object?> get props => [balanceAfter, transactionId];
}

/// Command to reverse a previously posted financial transaction (SK-0408).
final class ReverseTransactionCommand extends Equatable {
  const ReverseTransactionCommand({
    required this.transactionId,
    required this.reason,
    required this.operationId,
  });

  final String transactionId;
  final String reason;
  final String operationId;

  @override
  List<Object?> get props => [transactionId, reason, operationId];
}

abstract interface class LedgerRepository {
  /// The newest [limit] lines of one account, newest first, re-emitted
  /// whenever the ledger changes.
  Stream<Result<List<LedgerLine>>> watchLedger(String accountId, int limit);

  /// Posts [posting] atomically: transaction header, signed ledger entry,
  /// oldest-first allocations, money movement for a payment, and an audit
  /// record (schema 9). A repeated operation ID posts nothing.
  Future<Result<PostedEntry>> post(EntryPosting posting);

  /// Loads full auditable detail for [transactionId], or `null` if not found.
  Future<Result<TransactionDetail?>> getTransactionDetail(String transactionId);

  /// Atomically reverses a posted transaction: releases active allocations,
  /// posts an equal opposite ledger entry and/or money movements, and records
  /// an audit log with the reversal reason (schema 9, Invariant 10).
  Future<Result<String>> reverse(ReverseTransactionCommand command);
}

/// Field names used in an entry [ValidationFailure].
abstract final class EntryFields {
  static const String party = 'party';
  static const String amount = 'amount';
  static const String method = 'method';
  static const String reason = 'reason';
}

final class PostEntryCommand extends Equatable {
  const PostEntryCommand({
    required this.type,
    required this.accountId,
    required this.amount,
    required this.operationId,
    this.method,
    this.dueAt,
    this.description = '',
    this.referenceNumber = '',
  });

  final EntryType type;

  /// `null` until the owner picks a party.
  final String? accountId;

  /// `null` when the field is empty or not a valid amount.
  final Money? amount;

  /// Created when the form opens, so a retry or double tap posts once.
  final String operationId;
  final PaymentMethod? method;
  final DateTime? dueAt;
  final String description;
  final String referenceNumber;

  @override
  List<Object?> get props => [
    type,
    accountId,
    amount,
    operationId,
    method,
    dueAt,
    description,
    referenceNumber,
  ];
}

/// Gives credit, receives a payment, records a purchase or pays a supplier
/// (SK-0404, SK-0405, SK-0505, SK-0507).
final class PostEntry {
  const PostEntry(this._ledger);

  final LedgerRepository _ledger;

  Future<Result<PostedEntry>> call(PostEntryCommand command) async {
    final errors = <String, ValidationError>{};
    final accountId = command.accountId;
    if (accountId == null) errors[EntryFields.party] = ValidationError.required;
    final amount = command.amount;
    if (amount == null || !amount.isPositive) {
      errors[EntryFields.amount] = ValidationError.amountMustBePositive;
    }
    final method = command.type.isPayment ? command.method : null;
    if (command.type.isPayment && method == null) {
      errors[EntryFields.method] = ValidationError.required;
    }
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));

    final description = command.description.trim();
    final ref = command.referenceNumber.trim();
    return _ledger.post(
      EntryPosting(
        accountId: accountId!,
        type: command.type,
        amount: amount!,
        operationId: command.operationId,
        method: method,
        dueAt: command.type.isCharge ? command.dueAt : null,
        description: description.isEmpty ? null : description,
        referenceNumber: ref.isEmpty ? null : ref,
      ),
    );
  }
}

/// Validates the required reason and executes an atomic transaction reversal
/// (SK-0408, Invariant 10).
final class ReverseTransaction {
  const ReverseTransaction(this._ledger);

  final LedgerRepository _ledger;

  Future<Result<String>> call(ReverseTransactionCommand command) async {
    final reason = command.reason.trim();
    if (reason.isEmpty) {
      return const Err(
        ValidationFailure({EntryFields.reason: ValidationError.required}),
      );
    }
    return _ledger.reverse(
      ReverseTransactionCommand(
        transactionId: command.transactionId,
        reason: reason,
        operationId: command.operationId,
      ),
    );
  }
}

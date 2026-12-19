import 'package:equatable/equatable.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';

/// Default Kirana shop expense categories seeded once per shop (SK-0601).
const List<String> defaultExpenseCategories = [
  'Rent',
  'Electricity',
  'Transport',
  'Packaging',
  'Staff wages',
  'Maintenance',
  'Tea & snacks',
  'Other',
];

/// An active expense category owned by the shop.
final class ExpenseCategoryItem extends Equatable {
  const ExpenseCategoryItem({
    required this.id,
    required this.name,
    required this.isDefault,
  });

  final String id;
  final String name;
  final bool isDefault;

  @override
  List<Object?> get props => [id, name, isDefault];
}

/// One posted shop expense for display.
final class ExpenseRecord extends Equatable {
  const ExpenseRecord({
    required this.expenseId,
    required this.transactionId,
    required this.categoryName,
    required this.amount,
    required this.effectiveAt,
    required this.isReversed,
    this.payee,
    this.note,
    this.method,
  });

  final String expenseId;
  final String transactionId;
  final String categoryName;
  final Money amount;
  final DateTime effectiveAt;
  final bool isReversed;
  final String? payee;
  final String? note;
  final PaymentMethod? method;

  @override
  List<Object?> get props => [
    expenseId,
    transactionId,
    categoryName,
    amount,
    effectiveAt,
    isReversed,
    payee,
    note,
    method,
  ];
}

/// Validated expense ready to commit atomically (Invariant 9).
final class ExpensePosting extends Equatable {
  const ExpensePosting({
    required this.categoryId,
    required this.amount,
    required this.method,
    required this.operationId,
    this.payee,
    this.note,
    this.referenceNumber,
    this.effectiveAt,
  });

  final String categoryId;
  final Money amount;
  final PaymentMethod method;
  final String operationId;
  final String? payee;
  final String? note;

  /// Optional UTR / UPI or bill slip reference number.
  final String? referenceNumber;

  /// Optional effective timestamp (defaults to clock now when omitted).
  final DateTime? effectiveAt;

  @override
  List<Object?> get props => [
    categoryId,
    amount,
    method,
    operationId,
    payee,
    note,
    referenceNumber,
    effectiveAt,
  ];
}

abstract interface class ExpenseRepository {
  /// Active categories (seeding defaults on first use).
  Stream<Result<List<ExpenseCategoryItem>>> watchCategories();

  /// Recent posted expenses, newest first.
  Stream<Result<List<ExpenseRecord>>> watchExpenses({int limit = 30});

  /// Creates a custom expense category and returns its ID.
  Future<Result<String>> createCategory(String name);

  /// Archives a category without breaking historical expense snapshots.
  Future<Result<void>> archiveCategory(String categoryId);

  /// Atomically posts the expense transaction, expense detail, outflow money
  /// movement, and audit record (Invariant 9).
  Future<Result<String>> record(ExpensePosting posting);
}

abstract final class ExpenseFields {
  static const String category = 'category';
  static const String amount = 'amount';
  static const String name = 'name';
}

final class RecordExpenseCommand extends Equatable {
  const RecordExpenseCommand({
    required this.categoryId,
    required this.amount,
    required this.method,
    required this.operationId,
    this.payee = '',
    this.note = '',
    this.referenceNumber = '',
  });

  final String? categoryId;
  final Money? amount;
  final PaymentMethod method;
  final String operationId;
  final String payee;
  final String note;
  final String referenceNumber;

  @override
  List<Object?> get props => [
    categoryId,
    amount,
    method,
    operationId,
    payee,
    note,
    referenceNumber,
  ];
}

/// Validates and commits a shop expense (SK-0602).
final class RecordExpense {
  const RecordExpense(this._expenses);

  final ExpenseRepository _expenses;

  Future<Result<String>> call(RecordExpenseCommand command) async {
    final errors = <String, ValidationError>{};
    if (command.categoryId == null) {
      errors[ExpenseFields.category] = ValidationError.required;
    }
    final amount = command.amount;
    if (amount == null || !amount.isPositive) {
      errors[ExpenseFields.amount] = ValidationError.amountMustBePositive;
    }
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));

    return _expenses.record(
      ExpensePosting(
        categoryId: command.categoryId!,
        amount: amount!,
        method: command.method,
        operationId: command.operationId,
        payee: ContactText.optional(command.payee),
        note: ContactText.optional(command.note),
        referenceNumber: ContactText.optional(command.referenceNumber),
      ),
    );
  }
}

/// Validates and creates a custom expense category (SK-0601).
final class CreateExpenseCategory {
  const CreateExpenseCategory(this._expenses);

  final ExpenseRepository _expenses;

  Future<Result<String>> call(String rawName) async {
    final name = ContactText.optional(rawName);
    if (name == null) {
      return const Err(
        ValidationFailure({ExpenseFields.name: ValidationError.required}),
      );
    }
    return _expenses.createCategory(name);
  }
}

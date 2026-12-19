import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/expenses/domain/expense.dart';

sealed class ExpenseFormEvent extends Equatable {
  const ExpenseFormEvent();

  @override
  List<Object?> get props => [];
}

final class ExpenseFormStarted extends ExpenseFormEvent {
  const ExpenseFormStarted();
}

final class ExpenseAmountChanged extends ExpenseFormEvent {
  const ExpenseAmountChanged(this.amount);
  final Money? amount;

  @override
  List<Object?> get props => [amount];
}

final class ExpenseCategorySelected extends ExpenseFormEvent {
  const ExpenseCategorySelected(this.categoryId);
  final String categoryId;

  @override
  List<Object?> get props => [categoryId];
}

final class ExpenseMethodChanged extends ExpenseFormEvent {
  const ExpenseMethodChanged(this.method);
  final PaymentMethod method;

  @override
  List<Object?> get props => [method];
}

final class ExpensePayeeChanged extends ExpenseFormEvent {
  const ExpensePayeeChanged(this.payee);
  final String payee;

  @override
  List<Object?> get props => [payee];
}

final class ExpenseNoteChanged extends ExpenseFormEvent {
  const ExpenseNoteChanged(this.note);
  final String note;

  @override
  List<Object?> get props => [note];
}

final class ExpenseReferenceChanged extends ExpenseFormEvent {
  const ExpenseReferenceChanged(this.referenceNumber);
  final String referenceNumber;

  @override
  List<Object?> get props => [referenceNumber];
}

final class ExpenseCategoryAdded extends ExpenseFormEvent {
  const ExpenseCategoryAdded(this.name);
  final String name;

  @override
  List<Object?> get props => [name];
}

final class ExpenseFormSubmitted extends ExpenseFormEvent {
  const ExpenseFormSubmitted();
}

final class _CategoriesLoaded extends ExpenseFormEvent {
  const _CategoriesLoaded(this.result);
  final Result<List<ExpenseCategoryItem>> result;

  @override
  List<Object?> get props => [result];
}

final class ExpenseFormState extends Equatable {
  const ExpenseFormState({
    this.categories = const Loading(),
    this.categoryId,
    this.amount,
    this.method = PaymentMethod.cash,
    this.payee = '',
    this.note = '',
    this.referenceNumber = '',
    this.errors = const {},
    this.status = SubmitStatus.idle,
    this.failure,
    this.savedTransactionId,
  });

  final LoadState<List<ExpenseCategoryItem>> categories;
  final String? categoryId;
  final Money? amount;
  final PaymentMethod method;
  final String payee;
  final String note;
  final String referenceNumber;
  final Map<String, ValidationError> errors;
  final SubmitStatus status;
  final Failure? failure;
  final String? savedTransactionId;

  bool get isDirty =>
      amount != null ||
      payee.trim().isNotEmpty ||
      note.trim().isNotEmpty ||
      referenceNumber.trim().isNotEmpty;

  ExpenseFormState copyWith({
    LoadState<List<ExpenseCategoryItem>>? categories,
    String? categoryId,
    Money? amount,
    bool clearAmount = false,
    PaymentMethod? method,
    String? payee,
    String? note,
    String? referenceNumber,
    Map<String, ValidationError>? errors,
    SubmitStatus? status,
    Failure? failure,
    bool clearFailure = false,
    String? savedTransactionId,
  }) => ExpenseFormState(
    categories: categories ?? this.categories,
    categoryId: categoryId ?? this.categoryId,
    amount: clearAmount ? null : amount ?? this.amount,
    method: method ?? this.method,
    payee: payee ?? this.payee,
    note: note ?? this.note,
    referenceNumber: referenceNumber ?? this.referenceNumber,
    errors: errors ?? this.errors,
    status: status ?? this.status,
    failure: clearFailure ? null : failure ?? this.failure,
    savedTransactionId: savedTransactionId ?? this.savedTransactionId,
  );

  @override
  List<Object?> get props => [
    categories,
    categoryId,
    amount,
    method,
    payee,
    note,
    referenceNumber,
    errors,
    status,
    failure,
    savedTransactionId,
  ];
}

/// WF-042: Shop expense entry BLoC with droppable submit and live categories.
class ExpenseFormBloc extends Bloc<ExpenseFormEvent, ExpenseFormState> {
  ExpenseFormBloc({
    required this._expenses,
    required this._recordExpense,
    required this._createCategory,
    required this.operationId,
    Money? initialAmount,
    String? initialNote,
  }) : super(
         ExpenseFormState(
           amount: initialAmount,
           note: initialNote ?? '',
         ),
       ) {
    on<ExpenseFormStarted>(_onStarted);
    on<_CategoriesLoaded>(_onCategoriesLoaded);
    on<ExpenseAmountChanged>(
      (event, emit) => emit(
        state.copyWith(
          amount: event.amount,
          clearAmount: event.amount == null,
          errors: const {},
          status: SubmitStatus.idle,
          clearFailure: true,
        ),
      ),
    );
    on<ExpenseCategorySelected>(
      (event, emit) => emit(
        state.copyWith(
          categoryId: event.categoryId,
          errors: const {},
          clearFailure: true,
        ),
      ),
    );
    on<ExpenseMethodChanged>(
      (event, emit) => emit(state.copyWith(method: event.method)),
    );
    on<ExpensePayeeChanged>(
      (event, emit) => emit(state.copyWith(payee: event.payee)),
    );
    on<ExpenseNoteChanged>(
      (event, emit) => emit(state.copyWith(note: event.note)),
    );
    on<ExpenseReferenceChanged>(
      (event, emit) =>
          emit(state.copyWith(referenceNumber: event.referenceNumber)),
    );
    on<ExpenseCategoryAdded>(_onCategoryAdded);
    on<ExpenseFormSubmitted>(_onSubmitted, transformer: droppable());
  }

  final ExpenseRepository _expenses;
  final RecordExpense _recordExpense;
  final CreateExpenseCategory _createCategory;
  final String operationId;
  StreamSubscription<Result<List<ExpenseCategoryItem>>>? _sub;

  void _onStarted(ExpenseFormStarted event, Emitter<ExpenseFormState> emit) {
    unawaited(_sub?.cancel());
    _sub = _expenses.watchCategories().listen(
      (result) => add(_CategoriesLoaded(result)),
    );
  }

  void _onCategoriesLoaded(
    _CategoriesLoaded event,
    Emitter<ExpenseFormState> emit,
  ) {
    final loaded = LoadState.from(event.result);
    final items = loaded.valueOrNull;
    final selected =
        state.categoryId ??
        (items != null && items.isNotEmpty ? items.first.id : null);
    emit(state.copyWith(categories: loaded, categoryId: selected));
  }

  Future<void> _onCategoryAdded(
    ExpenseCategoryAdded event,
    Emitter<ExpenseFormState> emit,
  ) async {
    final result = await _createCategory(event.name);
    if (result case Ok(value: final newId)) {
      emit(state.copyWith(categoryId: newId, clearFailure: true));
    } else if (result case Err(:final failure)) {
      emit(state.copyWith(failure: failure));
    }
  }

  Future<void> _onSubmitted(
    ExpenseFormSubmitted event,
    Emitter<ExpenseFormState> emit,
  ) async {
    emit(state.copyWith(status: SubmitStatus.submitting, clearFailure: true));
    final result = await _recordExpense(
      RecordExpenseCommand(
        categoryId: state.categoryId,
        amount: state.amount,
        method: state.method,
        operationId: operationId,
        payee: state.payee,
        note: state.note,
        referenceNumber: state.referenceNumber,
      ),
    );
    switch (result) {
      case Ok(value: final txId):
        emit(
          state.copyWith(
            status: SubmitStatus.success,
            savedTransactionId: txId,
          ),
        );
      case Err(failure: DuplicateOperationFailure()):
        emit(state.copyWith(status: SubmitStatus.success));
      case Err(failure: ValidationFailure(:final errors)):
        emit(state.copyWith(status: SubmitStatus.failure, errors: errors));
      case Err(:final failure):
        emit(state.copyWith(status: SubmitStatus.failure, failure: failure));
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}

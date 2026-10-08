import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../data/sales_repository.dart';
import '../model/expense.dart';
import '../model/expense_draft.dart';
import 'expense_state.dart';

class ExpenseCubit extends Cubit<ExpenseState> {
  final SalesRepository repository;
  final DateTime Function() now;

  ExpenseCubit({required this.repository, this.now = DateTime.now})
    : super(ExpenseState(day: now()));

  Future<void> start(DateTime day, [Expense? expense]) async {
    emit(
      ExpenseState(
        day: day,
        expense: expense,
        amount: expense == null ? '' : '${expense.amount.piasters ~/ 100}',
        title: expense?.title ?? '',
      ),
    );
    final result = await repository.recentExpenseTitles();
    if (isClosed) return;
    result.fold((_) {}, (titles) => emit(state.copyWith(titles: titles)));
  }

  void amountChanged(String text) {
    if (state.amount == text) return;
    emit(state.copyWith(amount: text, errors: const {}));
  }

  void titleChanged(String text) {
    if (state.title == text) return;
    emit(state.copyWith(title: text));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final text = state.amount.trim();
    final pounds = DigitsInputFormatter.wholeNumber(text);
    if (pounds == null || pounds <= 0) {
      emit(
        state.copyWith(
          errors: {
            ExpenseField.amount: text.isEmpty
                ? FieldError.required
                : FieldError.invalidNumber,
          },
          status: ExpenseStatus.editing,
        ),
      );
      return;
    }
    final expense = state.expense;
    final title = state.title.trim();
    final draft = ExpenseDraft(
      spentAt: expense?.spentAt ?? _atNow(state.day),
      amount: Money.pounds(pounds),
      title: title.isEmpty ? null : title,
    );
    await _write(
      () => expense == null
          ? repository.addExpense(draft)
          : repository.updateExpense(expense.id, draft),
      ExpenseStatus.saved,
    );
  }

  Future<void> delete() async {
    final expense = state.expense;
    if (expense == null || state.isBusy) return;
    await _write(
      () => repository.deleteExpense(expense.id),
      ExpenseStatus.deleted,
    );
  }

  DateTime _atNow(DateTime day) {
    final clock = now();
    return DateTime(
      day.year,
      day.month,
      day.day,
      clock.hour,
      clock.minute,
      clock.second,
    );
  }

  Future<void> _write(
    Future<Either<Failure, Object>> Function() write,
    ExpenseStatus done,
  ) async {
    emit(state.copyWith(errors: const {}, status: ExpenseStatus.inProgress));
    final result = await write();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: ExpenseStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: done),
      ),
    );
  }
}

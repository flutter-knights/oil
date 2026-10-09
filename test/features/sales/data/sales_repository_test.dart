import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/customer.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/model/sale_summary.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/sales.dart';

class _MockSource extends Mock implements SalesLocalDataSource {}

final _day = DateTime(2026, 10, 8);

final _saleDraft = sampleSaleDraft();

final _expenseDraft = ExpenseDraft(
  spentAt: DateTime(2026, 10, 8, 9, 30),
  amount: const Money.pounds(50),
  title: 'شاي',
);

final _sqlite = SqliteException(
  extendedResultCode: 787,
  message: 'FOREIGN KEY constraint failed',
);

Matcher _failed<T>() => isA<Left<Failure, T>>().having(
  (left) => left.fold((failure) => failure, (_) => null),
  'failure',
  isA<DatabaseFailure>(),
);

void main() {
  late _MockSource source;
  late SalesRepository repository;

  setUp(() {
    source = _MockSource();
    repository = SalesRepository(local: source);
  });

  test('watchDay passes sales and turns errors into Lefts', () {
    final summaries = [
      sampleSummary(isDebt: true, paid: const Money.pounds(1000)),
    ];
    final sales = StreamController<List<SaleSummary>>();
    when(() => source.watchDay(_day)).thenAnswer((_) => sales.stream);
    final guarded = repository.watchDay(_day);
    sales
      ..add(summaries)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        Right<Failure, List<SaleSummary>>(summaries),
        _failed<List<SaleSummary>>(),
        emitsDone,
      ]),
    );
  });

  test('watchExpenses passes expenses and turns errors into Lefts', () {
    final list = [sampleExpense()];
    final expenses = StreamController<List<Expense>>();
    when(() => source.watchExpenses(_day)).thenAnswer((_) => expenses.stream);
    final guarded = repository.watchExpenses(_day);
    expenses
      ..add(list)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        Right<Failure, List<Expense>>(list),
        _failed<List<Expense>>(),
        emitsDone,
      ]),
    );
  });

  test('watchMonthCustomers passes the count and turns errors into Lefts', () {
    final counts = StreamController<int>();
    when(
      () => source.watchMonthCustomers(_day),
    ).thenAnswer((_) => counts.stream);
    final guarded = repository.watchMonthCustomers(_day);
    counts
      ..add(143)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([const Right<Failure, int>(143), _failed<int>(), emitsDone]),
    );
  });

  test('getCustomers returns the customers or a failure', () async {
    final customers = [sampleCustomer(phone: '01012345678')];
    when(() => source.getCustomers()).thenAnswer((_) async => customers);

    expect(
      await repository.getCustomers(),
      Right<Failure, List<Customer>>(customers),
    );

    when(() => source.getCustomers()).thenThrow(_sqlite);

    expect(await repository.getCustomers(), _failed<List<Customer>>());
  });

  test('recentExpenseTitles returns the titles or a failure', () async {
    final titles = ['شاي', 'كهربا'];
    when(() => source.recentExpenseTitles()).thenAnswer((_) async => titles);

    expect(
      await repository.recentExpenseTitles(),
      Right<Failure, List<String>>(titles),
    );

    when(() => source.recentExpenseTitles()).thenThrow(_sqlite);

    expect(await repository.recentExpenseTitles(), _failed<List<String>>());
  });

  test('add returns the sale id or a failure', () async {
    when(() => source.add(_saleDraft)).thenAnswer((_) async => 1065);

    expect(await repository.add(_saleDraft), const Right<Failure, int>(1065));

    when(() => source.add(_saleDraft)).thenThrow(_sqlite);

    expect(await repository.add(_saleDraft), _failed<int>());
  });

  test('addExpense returns the expense id or a failure', () async {
    when(() => source.addExpense(_expenseDraft)).thenAnswer((_) async => 4);

    expect(
      await repository.addExpense(_expenseDraft),
      const Right<Failure, int>(4),
    );

    when(() => source.addExpense(_expenseDraft)).thenThrow(_sqlite);

    expect(await repository.addExpense(_expenseDraft), _failed<int>());
  });

  test('updateExpense and deleteExpense return unit or a failure', () async {
    when(() => source.updateExpense(4, _expenseDraft)).thenAnswer((_) async {});
    when(() => source.deleteExpense(4)).thenAnswer((_) async {});

    expect(
      await repository.updateExpense(4, _expenseDraft),
      const Right<Failure, Unit>(unit),
    );
    expect(await repository.deleteExpense(4), const Right<Failure, Unit>(unit));

    when(() => source.updateExpense(4, _expenseDraft)).thenThrow(_sqlite);
    when(() => source.deleteExpense(4)).thenThrow(_sqlite);

    expect(await repository.updateExpense(4, _expenseDraft), _failed<Unit>());
    expect(await repository.deleteExpense(4), _failed<Unit>());
  });

  test('getInvoice returns the invoice or a failure', () async {
    final invoice = sampleInvoice();
    when(() => source.getInvoice(1065)).thenAnswer((_) async => invoice);

    expect(await repository.getInvoice(1065), Right<Failure, Invoice>(invoice));

    when(() => source.getInvoice(1065)).thenThrow(_sqlite);

    expect(await repository.getInvoice(1065), _failed<Invoice>());
  });
}

import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/costed_sale.dart';
import 'package:oil/features/sales/model/customer.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/model/profit.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/model/sale_summary.dart';
import 'package:oil/features/sales/model/void_preview.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/sales.dart';

class _MockSource extends Mock implements SalesLocalDataSource {}

final _day = DateTime(2026, 10, 8);
final _start = DateTime(2026, 9);
final _end = DateTime(2026, 10);

final _sales = [
  sampleCostedSale(id: 2, createdAt: DateTime(2026, 9, 25, 15, 40)),
  sampleCostedSale(isDebt: true, paid: const Money.pounds(100)),
];

final _expenses = [sampleExpense()];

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

  test('voidPreview returns the preview or a failure', () async {
    final preview = VoidPreview(hasCollections: true);
    when(() => source.voidPreview(1065)).thenAnswer((_) async => preview);

    expect(
      await repository.voidPreview(1065),
      Right<Failure, VoidPreview>(preview),
    );

    when(() => source.voidPreview(1065)).thenThrow(_sqlite);

    expect(await repository.voidPreview(1065), _failed<VoidPreview>());
  });

  test('voidSale returns unit or a failure', () async {
    when(() => source.voidSale(1065)).thenAnswer((_) async {});

    expect(await repository.voidSale(1065), Right<Failure, Unit>(unit));

    when(() => source.voidSale(1065)).thenThrow(_sqlite);

    expect(await repository.voidSale(1065), _failed<Unit>());
  });

  test('watchReminders passes reminders and turns errors into Lefts', () {
    final list = [sampleReminder(phone: '01012345678')];
    final reminders = StreamController<List<Reminder>>();
    when(
      () => source.watchReminders(sentSince: any(named: 'sentSince')),
    ).thenAnswer((_) => reminders.stream);
    final guarded = repository.watchReminders(sentSince: DateTime(2026));
    reminders
      ..add(list)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        Right<Failure, List<Reminder>>(list),
        _failed<List<Reminder>>(),
        emitsDone,
      ]),
    );
  });

  test('the reminder writes return unit or a failure', () async {
    final day = DateTime(2026, 7, 10);
    when(
      () => source.setReminder(1065, OilKind.engine, day, phone: '01012345678'),
    ).thenAnswer((_) async {});
    when(() => source.setSentAt(1065, day)).thenAnswer((_) async {});
    when(() => source.setSentAt(1065, null)).thenAnswer((_) async {});

    expect(
      await repository.setReminder(
        1065,
        OilKind.engine,
        day,
        phone: '01012345678',
      ),
      Right<Failure, Unit>(unit),
    );
    expect(await repository.setSentAt(1065, day), Right<Failure, Unit>(unit));
    expect(await repository.setSentAt(1065, null), Right<Failure, Unit>(unit));

    when(
      () => source.setReminder(1065, OilKind.engine, day, phone: '01012345678'),
    ).thenThrow(_sqlite);
    when(() => source.setSentAt(1065, day)).thenThrow(_sqlite);
    when(() => source.setSentAt(1065, null)).thenThrow(_sqlite);

    expect(
      await repository.setReminder(
        1065,
        OilKind.engine,
        day,
        phone: '01012345678',
      ),
      _failed<Unit>(),
    );
    expect(await repository.setSentAt(1065, day), _failed<Unit>());
    expect(await repository.setSentAt(1065, null), _failed<Unit>());
  });

  test('the own-oil writes return their result or a failure', () async {
    final day = DateTime(2026, 7, 10);
    final draft = sampleReminderDraft();
    when(() => source.addReminder(draft)).thenAnswer((_) async => 9);
    when(
      () => source.rescheduleReminder(9, day, phone: '01012345678'),
    ).thenAnswer((_) async {});
    when(() => source.deleteReminder(9)).thenAnswer((_) async {});

    expect(await repository.addReminder(draft), Right<Failure, int>(9));
    expect(
      await repository.rescheduleReminder(9, day, phone: '01012345678'),
      Right<Failure, Unit>(unit),
    );
    expect(await repository.deleteReminder(9), Right<Failure, Unit>(unit));

    when(() => source.addReminder(draft)).thenThrow(_sqlite);
    when(
      () => source.rescheduleReminder(9, day, phone: '01012345678'),
    ).thenThrow(_sqlite);
    when(() => source.deleteReminder(9)).thenThrow(_sqlite);

    expect(await repository.addReminder(draft), _failed<int>());
    expect(
      await repository.rescheduleReminder(9, day, phone: '01012345678'),
      _failed<Unit>(),
    );
    expect(await repository.deleteReminder(9), _failed<Unit>());
  });

  test(
    'getPeriodSales returns the period\'s costed sales or a failure',
    () async {
      when(
        () => source.getPeriodSales(_start, _end),
      ).thenAnswer((_) async => _sales);

      expect(
        await repository.getPeriodSales(_start, _end),
        Right<Failure, List<CostedSale>>(_sales),
      );

      when(() => source.getPeriodSales(_start, _end)).thenThrow(_sqlite);

      expect(
        await repository.getPeriodSales(_start, _end),
        _failed<List<CostedSale>>(),
      );
    },
  );

  test('watchPeriodSales passes costed sales and turns errors into Lefts', () {
    final sales = StreamController<List<CostedSale>>();
    when(
      () => source.watchPeriodSales(_start, _end),
    ).thenAnswer((_) => sales.stream);
    final guarded = repository.watchPeriodSales(_start, _end);
    sales
      ..add(_sales)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        Right<Failure, List<CostedSale>>(_sales),
        _failed<List<CostedSale>>(),
        emitsDone,
      ]),
    );
  });

  test('watchPeriodExpenses passes expenses and turns errors into Lefts', () {
    final expenses = StreamController<List<Expense>>();
    when(
      () => source.watchPeriodExpenses(_start, _end),
    ).thenAnswer((_) => expenses.stream);
    final guarded = repository.watchPeriodExpenses(_start, _end);
    expenses
      ..add(_expenses)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        Right<Failure, List<Expense>>(_expenses),
        _failed<List<Expense>>(),
        emitsDone,
      ]),
    );
  });

  test('getProfit joins the period\'s sales and expenses', () async {
    when(
      () => source.getPeriodSales(_start, _end),
    ).thenAnswer((_) async => _sales);
    when(
      () => source.getPeriodExpenses(_start, _end),
    ).thenAnswer((_) async => _expenses);

    expect(
      await repository.getProfit(_start, _end),
      Right<Failure, Profit>(Profit(sales: _sales, expenses: _expenses)),
    );
  });

  test('getProfit fails when either read fails', () async {
    when(() => source.getPeriodSales(_start, _end)).thenThrow(_sqlite);
    when(
      () => source.getPeriodExpenses(_start, _end),
    ).thenAnswer((_) async => _expenses);

    expect(await repository.getProfit(_start, _end), _failed<Profit>());

    when(
      () => source.getPeriodSales(_start, _end),
    ).thenAnswer((_) async => _sales);
    when(() => source.getPeriodExpenses(_start, _end)).thenThrow(_sqlite);

    expect(await repository.getProfit(_start, _end), _failed<Profit>());
  });
}

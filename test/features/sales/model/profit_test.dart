import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/costed_sale.dart';
import 'package:oil/features/sales/model/day_profit.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/profit.dart';

import '../../../support/sales.dart';

Profit _profit({
  List<CostedSale> sales = const [],
  List<Expense> expenses = const [],
}) => Profit(sales: sales, expenses: expenses);

void main() {
  test('a day counts every sale on it in full, cash or debt, paid or not', () {
    final profit = _profit(
      sales: [
        sampleCostedSale(id: 1, createdAt: DateTime(2026, 9, 25, 9)),
        sampleCostedSale(
          id: 2,
          createdAt: DateTime(2026, 9, 25, 18),
          isDebt: true,
          total: const Money.pounds(1000),
          cost: const Money.pounds(820),
        ),
      ],
    );

    expect(profit.days, [
      DayProfit(
        day: DateTime(2026, 9, 25),
        salesProfit: const Money.pounds(280),
        expenses: Money.zero,
      ),
    ]);
  });

  test('a sale at 23:59:59 counts on its own day', () {
    final profit = _profit(
      sales: [
        sampleCostedSale(id: 1, createdAt: DateTime(2026, 9, 24, 23, 59, 59)),
        sampleCostedSale(
          id: 2,
          createdAt: DateTime(2026, 9, 25),
          total: const Money.pounds(500),
        ),
      ],
    );

    expect(profit.days, [
      DayProfit(
        day: DateTime(2026, 9, 25),
        salesProfit: const Money.pounds(200),
        expenses: Money.zero,
      ),
      DayProfit(
        day: DateTime(2026, 9, 24),
        salesProfit: const Money.pounds(100),
        expenses: Money.zero,
      ),
    ]);
  });

  test('a day with only expenses nets below zero', () {
    final profit = _profit(
      expenses: [
        sampleExpense(id: 1, spentAt: DateTime(2026, 9, 26, 9)),
        sampleExpense(
          id: 2,
          spentAt: DateTime(2026, 9, 26, 18),
          amount: const Money.pounds(200),
        ),
      ],
    );

    final day = profit.days.single;
    expect(
      day,
      DayProfit(
        day: DateTime(2026, 9, 26),
        salesProfit: Money.zero,
        expenses: const Money.pounds(250),
      ),
    );
    expect(day.net, const Money.pounds(-250));
  });

  test('a sale below its cost takes its day below zero', () {
    final profit = _profit(
      sales: [
        sampleCostedSale(
          total: const Money.pounds(700),
          cost: const Money.pounds(820),
        ),
      ],
    );

    expect(profit.days.single.salesProfit, const Money.pounds(-120));
    expect(profit.days.single.net, const Money.pounds(-120));
  });

  test('days run newest first over every day with a sale or an expense', () {
    final profit = _profit(
      sales: [
        sampleCostedSale(id: 2, createdAt: DateTime(2026, 9, 25, 15, 40)),
        sampleCostedSale(
          id: 1,
          createdAt: DateTime(2026, 9, 3, 10),
          total: const Money(109050),
          cost: const Money.pounds(820),
        ),
      ],
      expenses: [
        sampleExpense(id: 2, spentAt: DateTime(2026, 9, 25, 11, 20)),
        sampleExpense(
          id: 1,
          spentAt: DateTime(2026, 9, 10, 9),
          amount: const Money.pounds(200),
        ),
      ],
    );

    expect(profit.days, [
      DayProfit(
        day: DateTime(2026, 9, 25),
        salesProfit: const Money.pounds(100),
        expenses: const Money.pounds(50),
      ),
      DayProfit(
        day: DateTime(2026, 9, 10),
        salesProfit: Money.zero,
        expenses: const Money.pounds(200),
      ),
      DayProfit(
        day: DateTime(2026, 9, 3),
        salesProfit: const Money(27050),
        expenses: Money.zero,
      ),
    ]);
    expect(
      [for (final day in profit.days) day.net],
      [const Money.pounds(50), const Money.pounds(-200), const Money(27050)],
    );
    expect(
      (profit.salesProfit, profit.expenseTotal, profit.net),
      (const Money(37050), const Money.pounds(250), const Money(12050)),
    );
  });

  test('an empty period has no days and sums to 0 · 0 · 0', () {
    final profit = _profit();

    expect(profit.days, isEmpty);
    expect(
      (profit.salesProfit, profit.expenseTotal, profit.net),
      (Money.zero, Money.zero, Money.zero),
    );
    expect((profit.salesTotal, profit.cost), (Money.zero, Money.zero));
  });

  test(
    'the period sums its prices and its costs, and their difference is the sales profit',
    () {
      final profit = _profit(
        sales: [
          sampleCostedSale(id: 1),
          sampleCostedSale(
            id: 2,
            isDebt: true,
            total: const Money(109050),
            cost: const Money.pounds(820),
          ),
          sampleCostedSale(
            id: 3,
            total: const Money.pounds(700),
            cost: const Money.pounds(820),
          ),
        ],
      );

      expect(
        (profit.salesTotal, profit.cost),
        (const Money(219050), const Money.pounds(1940)),
      );
      expect(profit.salesProfit, const Money(25050));
      expect(profit.salesProfit, profit.salesTotal - profit.cost);
    },
  );
}

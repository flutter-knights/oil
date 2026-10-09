import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/model/day_profit.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/model/export_sale.dart';
import 'package:oil/features/sales/model/expense.dart';

import '../../../support/export.dart';
import '../../../support/sales.dart';

final _september = DateTime(2026, 9);

ProfitsExport _profits({
  List<ExportSale> sales = const [],
  List<Expense> expenses = const [],
}) => ProfitsExport(month: _september, sales: sales, expenses: expenses);

void main() {
  group('ExportSale', () {
    test('a cash sale writes no payment and reads fully collected', () {
      final sale = sampleExportSale();

      expect(
        (sale.paid, sale.remaining, sale.collected),
        (Money.zero, Money.zero, const Money.pounds(400)),
      );
    });

    test('a part-paid debt sale owes the rest of its total', () {
      final sale = sampleExportSale(
        isDebt: true,
        total: const Money.pounds(1000),
        paid: const Money.pounds(400),
      );

      expect(
        (sale.remaining, sale.collected),
        (const Money.pounds(600), const Money.pounds(400)),
      );
    });

    test('a paid-off debt sale owes nothing', () {
      final sale = sampleExportSale(
        isDebt: true,
        total: const Money.pounds(1000),
        paid: const Money.pounds(1000),
      );

      expect(
        (sale.remaining, sale.collected),
        (Money.zero, const Money.pounds(1000)),
      );
    });

    test('profit is the total less the cost, negative below cost', () {
      expect(sampleExportSale().profit, const Money.pounds(100));
      expect(
        sampleExportSale(
          total: const Money.pounds(700),
          cost: const Money.pounds(820),
        ).profit,
        const Money.pounds(-120),
      );
    });
  });

  group('ProfitsExport', () {
    test(
      'a day counts every sale on it in full, cash or debt, paid or not',
      () {
        final profits = _profits(
          sales: [
            sampleExportSale(id: 1, createdAt: DateTime(2026, 9, 25, 9)),
            sampleExportSale(
              id: 2,
              createdAt: DateTime(2026, 9, 25, 18),
              isDebt: true,
              total: const Money.pounds(1000),
              cost: const Money.pounds(820),
            ),
          ],
        );

        expect(profits.days, [
          DayProfit(
            day: DateTime(2026, 9, 25),
            salesProfit: const Money.pounds(280),
            expenses: Money.zero,
          ),
        ]);
      },
    );

    test('a sale at 23:59:59 counts on its own day', () {
      final profits = _profits(
        sales: [
          sampleExportSale(id: 1, createdAt: DateTime(2026, 9, 24, 23, 59, 59)),
          sampleExportSale(
            id: 2,
            createdAt: DateTime(2026, 9, 25),
            total: const Money.pounds(500),
          ),
        ],
      );

      expect(profits.days, [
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
      final profits = _profits(
        expenses: [
          sampleExpense(id: 1, spentAt: DateTime(2026, 9, 26, 9)),
          sampleExpense(
            id: 2,
            spentAt: DateTime(2026, 9, 26, 18),
            amount: const Money.pounds(200),
          ),
        ],
      );

      final day = profits.days.single;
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
      final profits = _profits(
        sales: [
          sampleExportSale(
            total: const Money.pounds(700),
            cost: const Money.pounds(820),
          ),
        ],
      );

      expect(profits.days.single.salesProfit, const Money.pounds(-120));
      expect(profits.days.single.net, const Money.pounds(-120));
    });

    test('days run newest first over every day with a sale or an expense', () {
      final profits = _profits(
        sales: [
          sampleExportSale(id: 2, createdAt: DateTime(2026, 9, 25, 15, 40)),
          sampleExportSale(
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

      expect(profits.days, [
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
        [for (final day in profits.days) day.net],
        [const Money.pounds(50), const Money.pounds(-200), const Money(27050)],
      );
      expect(
        (profits.salesProfit, profits.expenseTotal, profits.net),
        (const Money(37050), const Money.pounds(250), const Money(12050)),
      );
    });

    test('an empty month has no days and sums to 0 · 0 · 0', () {
      final profits = _profits();

      expect(profits.days, isEmpty);
      expect(
        (profits.salesProfit, profits.expenseTotal, profits.net),
        (Money.zero, Money.zero, Money.zero),
      );
    });
  });

  test('each export names its kind, in 09\'s order', () {
    final day = DateTime(2026, 9, 25);

    expect([
      StockExport(day: day, products: const []).kind,
      ShortagesExport(day: day, products: const []).kind,
      CustomersExport(day: day, customers: const []).kind,
      SalesExport(month: _september, sales: const []).kind,
      _profits().kind,
    ], ExportKind.values);
  });
}

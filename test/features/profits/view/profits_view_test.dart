import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/features/profits/model/profit_period.dart';
import 'package:oil/features/profits/view/profits_view.dart';
import 'package:oil/features/profits/view_model/profits_cubit.dart';
import 'package:oil/features/profits/view_model/profits_state.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/profit.dart';

import '../../../support/debts.dart';
import '../../../support/pump_app.dart';
import '../../../support/sales.dart';

class _FakeProfitsCubit extends Cubit<ProfitsState> implements ProfitsCubit {
  _FakeProfitsCubit(super.initialState);

  final calls = <String>[];

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void watch() => calls.add('watch');

  @override
  void select(ProfitPeriod period) => calls.add('select ${period.name}');

  @override
  void previous() => calls.add('previous');

  @override
  void next() => calls.add('next');

  @override
  void refreshDay() => calls.add('refresh');

  void push(ProfitsState state) => emit(state);
}

final _week = Profit(
  sales: [
    sampleCostedSale(
      createdAt: DateTime(2026, 9, 25, 10),
      total: const Money.pounds(3000),
      cost: const Money.pounds(1800),
    ),
  ],
  expenses: [
    sampleExpense(spentAt: DateTime(2026, 9, 25, 11, 20)),
    sampleExpense(
      id: 2,
      spentAt: DateTime(2026, 9, 23, 9),
      amount: const Money.pounds(200),
    ),
  ],
);

ProfitsLoaded _loaded(ProfitPeriod period, DateTime start, Profit profit) =>
    ProfitsLoaded(
      period: period,
      start: start,
      today: sampleToday,
      profit: profit,
    );

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!.color;

String _labelOf(WidgetTester tester, String title) =>
    tester.getSemantics(find.widgetWithText(AppListTile, title)).label;

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Future<_FakeProfitsCubit> pump(
    WidgetTester tester,
    ProfitsState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeProfitsCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        BlocProvider<ProfitsCubit>.value(
          value: cubit,
          child: const ProfitsView(),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  IconButton arrow(WidgetTester tester, IconData icon) =>
      tester.widget(find.widgetWithIcon(IconButton, icon));

  testWidgets('the segments read يوم · أسبوع · شهر and select a kind', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _loaded(ProfitPeriod.day, sampleToday, _week),
    );

    expect(find.text('الأرباح'), findsOneWidget);
    final xs = [
      for (final label in ['يوم', 'أسبوع', 'شهر'])
        tester.getCenter(find.text(label)).dx,
    ];
    expect(xs, [...xs]..sort((a, b) => b.compareTo(a)));

    await tester.tap(find.text('أسبوع'));
    expect(cubit.calls, ['select week']);
  });

  testWidgets('the navigator words each kind and stops on the current period', (
    tester,
  ) async {
    final table = [
      (
        ProfitPeriod.day,
        sampleToday,
        'النهارده',
        'الجمعة 25 سبتمبر 2026',
        false,
        ('اليوم اللي قبله', 'اليوم اللي بعده'),
      ),
      (
        ProfitPeriod.week,
        DateTime(2026, 9, 19),
        'الأسبوع ده',
        '19 سبتمبر – 25 سبتمبر 2026',
        false,
        ('الأسبوع اللي قبله', 'الأسبوع اللي بعده'),
      ),
      (
        ProfitPeriod.week,
        DateTime(2026, 9, 12),
        'أسبوع 12 سبتمبر',
        '12 سبتمبر – 18 سبتمبر 2026',
        true,
        ('الأسبوع اللي قبله', 'الأسبوع اللي بعده'),
      ),
      (
        ProfitPeriod.month,
        DateTime(2026, 9),
        'الشهر ده',
        '1 سبتمبر – 30 سبتمبر 2026',
        false,
        ('الشهر اللي قبله', 'الشهر اللي بعده'),
      ),
      (
        ProfitPeriod.month,
        DateTime(2026, 8),
        'أغسطس 2026',
        '1 أغسطس – 31 أغسطس 2026',
        true,
        ('الشهر اللي قبله', 'الشهر اللي بعده'),
      ),
    ];
    final cubit = await pump(
      tester,
      _loaded(ProfitPeriod.day, sampleToday, _week),
    );
    for (final (period, start, title, subtitle, canGoNext, (back, forward))
        in table) {
      cubit.push(_loaded(period, start, _week));
      await tester.pumpAndSettle();

      expect(find.text(title), findsOneWidget, reason: title);
      expect(find.text(subtitle), findsOneWidget, reason: subtitle);
      expect(find.byTooltip(back), findsOneWidget, reason: back);
      expect(find.byTooltip(forward), findsOneWidget, reason: forward);
      expect(
        arrow(tester, AppIcons.forward).onPressed != null,
        canGoNext,
        reason: title,
      );
    }
  });

  testWidgets('the navigator reads in English', (tester) async {
    final cubit = await pump(
      tester,
      _loaded(ProfitPeriod.week, DateTime(2026, 9, 19), _week),
      locale: AppLocales.english,
    );

    expect(find.text('This week'), findsOneWidget);
    expect(find.text('19 September – 25 September 2026'), findsOneWidget);

    cubit.push(_loaded(ProfitPeriod.month, DateTime(2026, 8), _week));
    await tester.pumpAndSettle();

    expect(find.text('August 2026'), findsOneWidget);
  });

  testWidgets('previous and next call the cubit', (tester) async {
    final cubit = await pump(
      tester,
      _loaded(ProfitPeriod.week, DateTime(2026, 9, 12), _week),
    );

    await tester.tap(find.byTooltip('الأسبوع اللي قبله'));
    await tester.tap(find.byTooltip('الأسبوع اللي بعده'));

    expect(cubit.calls, ['previous', 'next']);
  });

  testWidgets('the hero reads the net with its label as one node', (
    tester,
  ) async {
    await pump(
      tester,
      _loaded(ProfitPeriod.week, DateTime(2026, 9, 19), _week),
    );

    final hero = tester.getSemantics(find.text('الصافي')).label;
    expect(hero, contains('الصافي'));
    expect(hero, contains('950 جنيه'));
    expect(find.text('خسارة'), findsNothing);
  });

  testWidgets(
    'the four figures read the period\'s sales, cost, sales profit and expenses',
    (tester) async {
      await pump(
        tester,
        _loaded(ProfitPeriod.week, DateTime(2026, 9, 19), _week),
      );

      expect(_labelOf(tester, 'المبيعات'), contains('3,000 جنيه'));
      expect(_labelOf(tester, 'التكلفة'), contains('1,800 جنيه'));
      expect(_labelOf(tester, 'ربح المبيعات'), contains('1,200 جنيه'));
      expect(_labelOf(tester, 'المصروفات'), contains('250 جنيه'));
      expect(_colorOf(tester, '250 ج.م'), AppTone.danger.colors.color);
      expect(_colorOf(tester, '1,200 ج.م'), isNot(AppTone.danger.colors.color));
    },
  );

  testWidgets(
    'a losing period reads «خسارة» with the amount unsigned, in red',
    (tester) async {
      await pump(
        tester,
        _loaded(
          ProfitPeriod.day,
          sampleToday,
          Profit(
            sales: const [],
            expenses: [sampleExpense(amount: const Money.pounds(200))],
          ),
        ),
      );

      final hero = tester.getSemantics(find.text('خسارة')).label;
      expect(hero, contains('خسارة'));
      expect(hero, contains('200 جنيه'));
      expect(hero, isNot(contains('-')));
      expect(_colorOf(tester, '200'), AppTone.danger.colors.color);
      expect(find.text('الصافي'), findsNothing);
    },
  );

  testWidgets(
    '«ملخص يومي» lists a week\'s days newest first, the losing one signed in red',
    (tester) async {
      await pump(
        tester,
        _loaded(ProfitPeriod.week, DateTime(2026, 9, 19), _week),
      );
      final today = find.widgetWithText(AppListTile, 'النهارده');
      final earlier = find.widgetWithText(AppListTile, '23 سبتمبر');

      expect(find.text('ملخص يومي'), findsOneWidget);
      expect(
        find.descendant(
          of: today,
          matching: find.text('ربح المبيعات 1,200 · المصروفات 50'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: today, matching: find.text('1,150 ج.م')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: earlier,
          matching: find.text('ربح المبيعات 0 · المصروفات 200'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: earlier, matching: find.text('‎-200 ج.م')),
        findsOneWidget,
      );
      expect(_colorOf(tester, '‎-200 ج.م'), AppTone.danger.colors.color);
      expect(
        tester.getTopLeft(today).dy,
        lessThan(tester.getTopLeft(earlier).dy),
      );
      final row = _labelOf(tester, 'النهارده');
      expect(row, contains('النهارده'));
      expect(row, contains('1,150 جنيه'));
    },
  );

  testWidgets('a month lists its days too', (tester) async {
    await pump(tester, _loaded(ProfitPeriod.month, DateTime(2026, 9), _week));

    expect(find.text('ملخص يومي'), findsOneWidget);
  });

  testWidgets('«ربح المبيعات» below cost reads signed, in red', (tester) async {
    await pump(
      tester,
      _loaded(
        ProfitPeriod.day,
        sampleToday,
        Profit(
          sales: [
            sampleCostedSale(
              total: const Money.pounds(700),
              cost: const Money.pounds(820),
            ),
          ],
          expenses: const [],
        ),
      ),
    );

    expect(_colorOf(tester, '‎-120 ج.م'), AppTone.danger.colors.color);
  });

  testWidgets('a day, or an empty period, has no daily summary', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _loaded(ProfitPeriod.day, sampleToday, _week),
    );

    expect(find.text('ملخص يومي'), findsNothing);

    cubit.push(
      _loaded(
        ProfitPeriod.week,
        DateTime(2026, 9, 19),
        const Profit(sales: [], expenses: []),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ملخص يومي'), findsNothing);
    expect(find.text('0 ج.م'), findsNWidgets(4));
  });

  testWidgets('loading shows the spinner; an error offers retry', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      ProfitsLoading(
        period: ProfitPeriod.day,
        start: sampleToday,
        today: sampleToday,
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('يوم'), findsOneWidget);
    expect(find.text('النهارده'), findsOneWidget);

    cubit.push(
      ProfitsError(
        period: ProfitPeriod.day,
        start: sampleToday,
        today: sampleToday,
        failure: const DatabaseFailure('x'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    await tester.tap(find.text('حاول تاني'));
    expect(cubit.calls, ['watch']);
  });

  testWidgets('coming back to the app refreshes the day', (tester) async {
    final cubit = await pump(
      tester,
      _loaded(ProfitPeriod.day, sampleToday, _week),
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(cubit.calls, isEmpty);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(cubit.calls, ['refresh']);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(
        tester,
        _loaded(ProfitPeriod.month, DateTime(2026, 9), _week),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }
}

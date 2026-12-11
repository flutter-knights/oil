import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/model/sale_summary.dart';
import 'package:oil/features/sales/model/void_preview.dart';
import 'package:oil/features/sales/view/sales_view.dart';
import 'package:oil/features/sales/view/widgets/expense_tile.dart';
import 'package:oil/features/sales/view/widgets/sale_tile.dart';
import 'package:oil/features/sales/view_model/expense_cubit.dart';
import 'package:oil/features/sales/view_model/sales_cubit.dart';
import 'package:oil/features/sales/view_model/sales_state.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_state.dart';
import 'package:oil/features/sales/view_model/void_sale_cubit.dart';

import '../../../support/pump_app.dart';
import '../../../support/reminders.dart';
import '../../../support/sales.dart';

class _FakeSalesCubit extends Cubit<SalesState> implements SalesCubit {
  _FakeSalesCubit(super.initialState);

  final calls = <String>[];
  SalesState? refreshed;

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void watch() => calls.add('watch');

  @override
  void previousDay() => calls.add('previous');

  @override
  void nextDay() => calls.add('next');

  @override
  void search(String query) => calls.add('search $query');

  @override
  void refreshDay() {
    calls.add('refresh');
    final next = refreshed;
    if (next != null) emit(next);
  }
}

final _today = DateTime(2026, 9, 25);
final _yesterday = DateTime(2026, 9, 24);

final _partial = sampleSummary(
  isDebt: true,
  plate: 'ن ص ق 7310',
  paid: const Money.pounds(1000),
);
final _cash = sampleSummary(
  id: 1064,
  customerName: 'محمود عبد الله',
  createdAt: DateTime(2026, 9, 25, 14, 15),
  total: const Money.pounds(950),
  lineCount: 1,
);
final _nile = sampleSummary(
  id: 1062,
  customerName: 'شركة النيل للنقل',
  createdAt: DateTime(2026, 9, 25, 12, 30),
  total: const Money.pounds(1900),
  isDebt: true,
  plate: 'ق ط ر 1234',
  lineCount: 1,
);
final _tea = sampleExpense();
final _freight = sampleExpense(
  id: 2,
  spentAt: DateTime(2026, 9, 25, 13, 30),
  amount: const Money.pounds(100),
  title: 'مواصلات بضاعة',
);

SalesLoaded _loaded({
  DateTime? day,
  DateTime? today,
  List<SaleSummary>? sales,
  List<SaleSummary>? matches,
  List<Expense>? expenses,
  String query = '',
}) {
  final all = sales ?? [_partial, _cash, _nile];
  return SalesLoaded(
    day: day ?? _today,
    today: today ?? _today,
    sales: all,
    matches: matches ?? all,
    expenses: expenses ?? [_tea, _freight],
    query: query,
  );
}

Finder _field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(CustomTextInput),
  ),
  matching: find.byType(TextField),
);

final _noPhoneDue = RemindersState(
  all: [sampleReminder(remindOn: DateTime(2026, 9, 26))],
  today: _today,
);

void main() {
  late MockSalesRepository repository;
  late FakeRemindersCubit reminders;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
    registerFallbackValue(ExpenseDraft(spentAt: _today, amount: Money.zero));
  });

  setUp(() async {
    repository = MockSalesRepository();
    when(
      () => repository.recentExpenseTitles(),
    ).thenAnswer((_) async => const Right([]));
    await sl.reset();
    sl.registerFactory(
      () => ExpenseCubit(
        repository: repository,
        now: () => DateTime(2026, 9, 25, 15, 40),
      ),
    );
    sl.registerFactory(() => VoidSaleCubit(repository: repository));
    reminders = FakeRemindersCubit(
      RemindersState(all: const [], today: _today),
    );
    addTearDown(reminders.close);
  });

  tearDown(() => sl.reset());

  Future<_FakeSalesCubit> pump(
    WidgetTester tester,
    SalesState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeSalesCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        MultiBlocProvider(
          providers: [
            BlocProvider<SalesCubit>.value(value: cubit),
            BlocProvider<RemindersCubit>.value(value: reminders),
          ],
          child: const SalesView(),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  testWidgets('loading keeps the search bar and the day above a spinner', (
    tester,
  ) async {
    await pump(tester, SalesLoading(day: _today, today: _today));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      find.text('ابحث باسم العميل أو رقم الفاتورة أو اللوحة'),
      findsOneWidget,
    );
    expect(find.text('النهارده'), findsOneWidget);
  });

  testWidgets('an error shows the localized message and retries', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      SalesError(
        day: _yesterday,
        today: _today,
        failure: const DatabaseFailure('x'),
      ),
    );

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('امبارح'), findsOneWidget);

    await tester.tap(find.text('حاول تاني'));
    expect(cubit.calls, ['watch']);
  });

  testWidgets('a day lists its metrics, invoices and expenses', (tester) async {
    await pump(tester, _loaded());

    expect(find.text('إجمالي اليوم'), findsOneWidget);
    expect(find.text('5,940 ج.م'), findsOneWidget);
    expect(find.text('150 ج.م'), findsNWidgets(2));
    expect(find.text('فاتورتين'), findsOneWidget);
    expect(find.text('الفواتير · 3'), findsOneWidget);
    expect(find.byType(SaleTile), findsNWidgets(3));
    expect(find.text('مصروفات اليوم · 2'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.byType(ExpenseTile), findsNWidgets(2));
  });

  testWidgets(
    'a day without sales says so and keeps its metrics and expenses',
    (tester) async {
      await pump(tester, _loaded(sales: const [], expenses: [_tea]));

      expect(find.text('مفيش فواتير في اليوم ده'), findsOneWidget);
      expect(find.byType(SaleTile), findsNothing);
      expect(find.text('0 ج.م'), findsOneWidget);
      expect(find.text('0 فاتورة'), findsOneWidget);
      expect(find.text('مصروفات اليوم · 1'), findsOneWidget);
    },
  );

  testWidgets('a search with no match says so, and the metrics stay', (
    tester,
  ) async {
    await pump(tester, _loaded(matches: const [], query: 'zzz'));

    expect(find.text('مفيش نتايج'), findsOneWidget);
    expect(find.byType(SaleTile), findsNothing);
    expect(find.text('5,940 ج.م'), findsOneWidget);
  });

  testWidgets('the invoices header counts the matches', (tester) async {
    await pump(tester, _loaded(matches: [_cash], query: '1064'));

    expect(find.text('الفواتير · 1'), findsOneWidget);
    expect(find.byType(SaleTile), findsOneWidget);
  });

  testWidgets('a day without expenses hides their section', (tester) async {
    await pump(tester, _loaded(expenses: const []));

    expect(find.text('الفواتير · 3'), findsOneWidget);
    expect(find.textContaining('مصروفات اليوم'), findsNothing);
    expect(find.byType(ExpenseTile), findsNothing);
  });

  testWidgets('the arrows and the search reach the cubit', (tester) async {
    final cubit = await pump(tester, _loaded(day: _yesterday));

    await tester.tap(find.byTooltip('اليوم اللي قبله'));
    await tester.tap(find.byTooltip('اليوم اللي بعده'));
    await tester.enterText(find.byType(TextField), '1064');
    await tester.pump(const Duration(milliseconds: 400));

    expect(cubit.calls, ['previous', 'next', 'search 1064']);
  });

  testWidgets('«+ مصروف» records an expense on the shown day', (tester) async {
    when(
      () => repository.addExpense(any()),
    ).thenAnswer((_) async => const Right(3));
    await pump(tester, _loaded(day: _yesterday));

    await tester.tap(find.widgetWithText(CustomElevatedButton, 'مصروف'));
    await tester.pumpAndSettle();
    expect(
      find.text('الخميس 24 سبتمبر 2026 · بيتسجل على اليوم المعروض'),
      findsOneWidget,
    );

    await tester.enterText(_field('المبلغ'), '75');
    await tester.tap(find.text('حفظ المصروف'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addExpense(
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 24, 15, 40),
          amount: const Money.pounds(75),
        ),
      ),
    ).called(1);
    expect(find.text('اتسجل المصروف'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('«+ مصروف» moves a stale today to the new day before the sheet', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _loaded(day: _yesterday, today: _yesterday),
    );
    cubit.refreshed = _loaded();

    await tester.tap(find.widgetWithText(CustomElevatedButton, 'مصروف'));
    await tester.pumpAndSettle();

    expect(cubit.calls, ['refresh']);
    expect(
      find.text('الجمعة 25 سبتمبر 2026 · بيتسجل على اليوم المعروض'),
      findsOneWidget,
    );
  });

  testWidgets('coming back to the app refreshes the day', (tester) async {
    final cubit = await pump(tester, _loaded());

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(cubit.calls, isEmpty);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(cubit.calls, ['refresh']);
  });

  testWidgets('an expense row opens it for editing, and «حذف» deletes it', (
    tester,
  ) async {
    when(
      () => repository.deleteExpense(1),
    ).thenAnswer((_) async => const Right(unit));
    await pump(tester, _loaded());

    await tester.ensureVisible(find.text('شاي وقهوة'));
    await tester.tap(find.text('شاي وقهوة'));
    await tester.pumpAndSettle();
    expect(find.text('تعديل المصروف'), findsOneWidget);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    verify(() => repository.deleteExpense(1)).called(1);
    expect(find.text('اتمسح المصروف'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('an invoice row opens its invoice and shows no chevron', (
    tester,
  ) async {
    final cubit = _FakeSalesCubit(_loaded());
    addTearDown(cubit.close);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider<SalesCubit>.value(value: cubit),
              BlocProvider<RemindersCubit>.value(value: reminders),
            ],
            child: const SalesView(),
          ),
        ),
        GoRoute(
          path: AppRoutes.invoicePath,
          builder: (context, state) => Text('invoice ${state.extra}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router));

    expect(
      find.descendant(
        of: find.byType(SaleTile),
        matching: find.byIcon(AppIcons.forward),
      ),
      findsNothing,
    );

    await tester.ensureVisible(find.text('محمود عبد الله'));
    await tester.tap(find.text('محمود عبد الله'));
    await tester.pumpAndSettle();

    expect(find.text('invoice 1064'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SalesView), findsOneWidget);
  });

  group('the reminders row', () {
    testWidgets('is hidden while nothing is due', (tester) async {
      reminders.push(
        RemindersState(
          all: [sampleReminder(remindOn: DateTime(2026, 10, 10))],
          today: _today,
        ),
      );
      await pump(tester, _loaded());

      expect(find.text('معادهم للتغيير'), findsNothing);
    });

    testWidgets('shows a due reminder with no phone and opens the list', (
      tester,
    ) async {
      reminders.push(_noPhoneDue);
      final cubit = _FakeSalesCubit(_loaded());
      addTearDown(cubit.close);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => MultiBlocProvider(
              providers: [
                BlocProvider<SalesCubit>.value(value: cubit),
                BlocProvider<RemindersCubit>.value(value: reminders),
              ],
              child: const SalesView(),
            ),
          ),
          GoRoute(
            path: AppRoutes.oilRemindersPath,
            builder: (context, state) => const Text('the list'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(testRouterApp(router));

      expect(find.text('معادهم للتغيير'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.byIcon(AppIcons.forward), findsWidgets);
      await expectMeetsGuidelines(tester);

      await tester.tap(find.text('معادهم للتغيير'));
      await tester.pumpAndSettle();

      expect(find.text('the list'), findsOneWidget);
    });

    for (final locale in testLocales) {
      final title = locale == AppLocales.arabic ? 'المبيعات' : 'Sales';

      testWidgets(
        'leaves the title whole at 360 wide, ${locale.languageCode}',
        (tester) async {
          tester.view.physicalSize = const Size(360, 700);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          reminders.push(_noPhoneDue);

          await pump(tester, _loaded(), locale: locale);

          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(title),
            ),
          );
          expect(paragraph.didExceedMaxLines, isFalse);
          expect(find.byIcon(AppIcons.droplet), findsOneWidget);
          await expectMeetsGuidelines(tester);
        },
      );

      testWidgets('holds at 360 wide and 2x text, ${locale.languageCode}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        reminders.push(_noPhoneDue);

        await pump(tester, _loaded(), locale: locale, textScale: 2);

        expect(tester.takeException(), isNull);
        expect(find.byIcon(AppIcons.droplet), findsOneWidget);
      });
    }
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
        _loaded(
          sales: [
            _partial,
            sampleSummary(
              id: 1063,
              customerName: 'شركة النيل للنقل والتوريدات العامة',
              total: const Money.pounds(123450),
              isDebt: true,
              plate: 'ق ط ر 1234',
              paid: const Money.pounds(45000),
            ),
            _cash,
          ],
        ),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'long-press voids a sale and says «اتلغت الفاتورة»; a voided row stays, marked',
    (tester) async {
      when(
        () => repository.voidPreview(1064),
      ).thenAnswer((_) async => Right(VoidPreview(hasCollections: false)));
      when(
        () => repository.voidSale(1064),
      ).thenAnswer((_) async => const Right(unit));
      final voided = sampleSummary(
        id: 1061,
        customerName: 'سيد',
        createdAt: DateTime(2026, 9, 25, 9),
        isVoided: true,
      );
      await pump(tester, _loaded(sales: [_partial, _cash, _nile, voided]));

      await tester.ensureVisible(find.text('سيد'));
      expect(find.text('ملغاة'), findsOneWidget);
      expect(
        tester
            .widget<SaleTile>(find.widgetWithText(SaleTile, 'سيد'))
            .onLongPress,
        isNull,
      );

      await tester.ensureVisible(find.text('محمود عبد الله'));
      await tester.longPress(find.text('محمود عبد الله'));
      await tester.pumpAndSettle();
      expect(find.text('إلغاء الفاتورة'), findsOneWidget);

      await tester.tap(find.text('ألغِ الفاتورة'));
      await tester.pumpAndSettle();

      verify(() => repository.voidSale(1064)).called(1);
      expect(find.text('اتلغت الفاتورة'), findsOneWidget);
    },
  );
}

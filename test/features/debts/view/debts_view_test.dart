import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_search_bar.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/debts_view.dart';
import 'package:oil/features/debts/view/widgets/debtor_tile.dart';
import 'package:oil/features/debts/view_model/debts_cubit.dart';
import 'package:oil/features/debts/view_model/debts_state.dart';

import '../../../support/debts.dart';
import '../../../support/pump_app.dart';
import '../../../support/sales.dart';

class _FakeDebtsCubit extends Cubit<DebtsState> implements DebtsCubit {
  _FakeDebtsCubit(super.initialState);

  final calls = <String>[];

  @override
  DebtsRepository get repository => throw UnimplementedError();

  @override
  void watch() => calls.add('watch');

  @override
  void search(String query) => calls.add('search $query');

  void push(DebtsState state) => emit(state);
}

final _ahmed = sampleStatement();
final _mohamed = sampleStatement(
  customer: sampleCustomer(id: 3),
  open: [
    sampleDebtInvoice(
      id: 1065,
      plate: 'ن ص ق 7310',
      total: const Money.pounds(3090),
      paid: const Money.pounds(1000),
    ),
  ],
  payments: const [],
);

DebtsLoaded _loaded({List<Statement>? matches, String query = ''}) {
  final debtors = [_mohamed, _ahmed];
  return DebtsLoaded(
    debtors: debtors,
    matches: matches ?? debtors,
    query: query,
  );
}

void main() {
  setUpAll(loadAppFonts);

  Future<_FakeDebtsCubit> pump(
    WidgetTester tester,
    DebtsState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeDebtsCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        BlocProvider<DebtsCubit>.value(value: cubit, child: const DebtsView()),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  testWidgets('loading shows the title over a spinner', (tester) async {
    await pump(tester, const DebtsLoading());

    expect(find.text('المديونيات'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(AppSearchBar), findsNothing);
  });

  testWidgets('an error shows the localized message and retries', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      const DebtsError(failure: DatabaseFailure('x')),
    );

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);

    await tester.tap(find.text('حاول تاني'));
    expect(cubit.calls, ['watch']);
  });

  testWidgets(
    'the summary, the order and one row per debtor, highest debt first',
    (tester) async {
      await pump(tester, _loaded());

      expect(find.text('إجمالي الديون'), findsOneWidget);
      expect(find.text('3,390'), findsOneWidget);
      expect(find.text('عدد العملاء'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('ابحث بالاسم أو التليفون أو اللوحة'), findsOneWidget);
      expect(find.text('مرتبين من الأعلى مديونية'), findsOneWidget);
      expect(find.byType(DebtorTile), findsNWidgets(2));
      expect(
        tester.getTopLeft(find.text('محمد فتحي')).dy,
        lessThan(tester.getTopLeft(find.text('أحمد سعيد')).dy),
      );
      expect(find.text('بدون تليفون'), findsOneWidget);
      expect(find.text('فاتورة واحدة'), findsOneWidget);
      expect(
        find.text('${AppFormat.isolate('01012345678')} · فاتورتين'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a search with no match says so, and the summary and the typed text stay',
    (tester) async {
      final cubit = await pump(tester, _loaded());

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(const Duration(milliseconds: 400));
      expect(cubit.calls, ['search zzz']);

      cubit.push(_loaded(matches: const [], query: 'zzz'));
      await tester.pump();

      expect(find.text('مفيش نتايج'), findsOneWidget);
      expect(find.text('مرتبين من الأعلى مديونية'), findsNothing);
      expect(find.byType(DebtorTile), findsNothing);
      expect(find.text('3,390'), findsOneWidget);
      expect(find.text('zzz'), findsOneWidget);
    },
  );

  testWidgets('no debtors shows «مفيش ديون» alone', (tester) async {
    final cubit = await pump(tester, _loaded());

    cubit.push(const DebtsLoaded(debtors: [], matches: []));
    await tester.pump();

    expect(find.text('مفيش ديون'), findsOneWidget);
    expect(find.text('إجمالي الديون'), findsNothing);
    expect(find.byType(AppSearchBar), findsNothing);
  });

  testWidgets('a row opens its customer\'s statement', (tester) async {
    final cubit = _FakeDebtsCubit(_loaded());
    addTearDown(cubit.close);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => BlocProvider<DebtsCubit>.value(
            value: cubit,
            child: const DebtsView(),
          ),
        ),
        GoRoute(
          path: AppRoutes.customerStatementPath,
          builder: (context, state) => Text('statement ${state.extra}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router));

    await tester.tap(find.text('أحمد سعيد'));
    await tester.pumpAndSettle();

    expect(find.text('statement 12'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(DebtsView), findsOneWidget);
  });

  testWidgets(
    'the store button sits before «مديونية قديمة» and opens /suppliers',
    (tester) async {
      final cubit = _FakeDebtsCubit(_loaded());
      addTearDown(cubit.close);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => BlocProvider<DebtsCubit>.value(
              value: cubit,
              child: const DebtsView(),
            ),
          ),
          GoRoute(
            path: AppRoutes.suppliersPath,
            builder: (context, state) => const Text('suppliers'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(testRouterApp(router));

      final store = find.byTooltip('الموردين');
      expect(store, findsOneWidget);
      expect(
        find.descendant(of: store, matching: find.byIcon(AppIcons.store)),
        findsOneWidget,
      );
      expect(
        tester.getCenter(store).dx,
        greaterThan(tester.getCenter(find.text('مديونية قديمة')).dx),
      );

      await tester.tap(store);
      await tester.pumpAndSettle();

      expect(find.text('suppliers'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(DebtsView), findsOneWidget);
    },
  );

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final nile = sampleStatement(
        customer: sampleCustomer(
          id: 4,
          name: 'شركة النيل للنقل والتوريدات العامة',
          phone: '01122334455',
        ),
        open: [
          sampleDebtInvoice(
            total: const Money.pounds(1234500),
            paid: const Money.pounds(450),
          ),
        ],
      );
      await pump(
        tester,
        DebtsLoaded(
          debtors: [nile, _mohamed, _ahmed],
          matches: [nile, _mohamed, _ahmed],
        ),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  }
}

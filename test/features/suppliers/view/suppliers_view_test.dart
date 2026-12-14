import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/suppliers/data/suppliers_repository.dart';
import 'package:oil/features/suppliers/model/supplier_account.dart';
import 'package:oil/features/suppliers/view/suppliers_view.dart';
import 'package:oil/features/suppliers/view_model/new_supplier_cubit.dart';
import 'package:oil/features/suppliers/view_model/suppliers_cubit.dart';
import 'package:oil/features/suppliers/view_model/suppliers_state.dart';

import '../../../support/pump_app.dart';
import '../../../support/suppliers.dart';

class _FakeSuppliersCubit extends Cubit<SuppliersState>
    implements SuppliersCubit {
  _FakeSuppliersCubit(super.initialState);

  final calls = <String>[];

  @override
  SuppliersRepository get repository => throw UnimplementedError();

  @override
  void watch() => calls.add('watch');

  void push(SuppliersState state) => emit(state);
}

final _nile = sampleSupplierAccount(
  open: [
    sampleSupplierInvoice(total: const Money.pounds(32000), paid: Money.zero),
  ],
  payments: const [],
);

final _delta = sampleSupplierAccount(
  supplier: sampleSupplier(id: 4, name: 'مصنع الدلتا', phone: null),
  open: const [],
  paidOff: [
    sampleSupplierInvoice(
      id: 9,
      total: const Money.pounds(500),
      paid: const Money.pounds(500),
    ),
  ],
  payments: const [],
);

SuppliersLoaded _loaded([List<SupplierAccount>? accounts]) =>
    SuppliersLoaded(accounts: accounts ?? [_nile, _delta]);

void main() {
  late MockSuppliersRepository repository;

  setUpAll(loadAppFonts);

  setUp(() async {
    repository = MockSuppliersRepository();
    await sl.reset();
    sl.registerFactory(() => NewSupplierCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<_FakeSuppliersCubit> pump(
    WidgetTester tester,
    SuppliersState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeSuppliersCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        BlocProvider<SuppliersCubit>.value(
          value: cubit,
          child: const SuppliersView(),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  testWidgets('loading shows the title over a spinner', (tester) async {
    await pump(tester, const SuppliersLoading());

    expect(find.text('حسابات الموردين'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('«مورد جديد» opens nothing until the list has loaded', (
    tester,
  ) async {
    for (final state in [
      const SuppliersLoading(),
      const SuppliersError(failure: DatabaseFailure('x')),
    ]) {
      await pump(tester, state);

      await tester.tap(find.text('مورد جديد'));
      await tester.pump();

      expect(find.text('اسم المورد'), findsNothing, reason: '$state');
    }
  });

  testWidgets('an error retries by watching again', (tester) async {
    final cubit = await pump(
      tester,
      const SuppliersError(failure: DatabaseFailure('x')),
    );

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);

    await tester.tap(find.text('حاول تاني'));

    expect(cubit.calls, ['watch']);
  });

  testWidgets(
    'shows the total owed, the count still owed and one row per supplier',
    (tester) async {
      await pump(tester, _loaded());

      expect(find.text('علينا للموردين'), findsOneWidget);
      expect(find.text('32,000'), findsOneWidget);
      expect(find.text('مورد واحد من 2 لسه ليه فلوس'), findsOneWidget);
      expect(find.text('مرتبين من الأكتر علينا'), findsOneWidget);
      expect(find.text('شركة النيل لتوزيع الزيوت'), findsOneWidget);
      expect(find.text('علينا 32,000 ج.م'), findsOneWidget);
      expect(find.text('مصنع الدلتا'), findsOneWidget);
      expect(find.text('خالص'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('خالص'),
          matching: find.byType(CustomBadge),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('شركة النيل لتوزيع الزيوت')).dy,
        lessThan(tester.getTopLeft(find.text('مصنع الدلتا')).dy),
      );
    },
  );

  testWidgets('the new-supplier button opens the sheet with the taken names', (
    tester,
  ) async {
    await pump(tester, _loaded());

    await tester.tap(find.text('مورد جديد'));
    await tester.pumpAndSettle();

    expect(find.text('اسم المورد'), findsOneWidget);
    expect(find.text('حفظ المورد'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.ancestor(
          of: find.text('اسم المورد'),
          matching: find.byType(CustomTextInput),
        ),
        matching: find.byType(TextField),
      ),
      ' شركه  النيل لتوزيع الزيوت ',
    );
    await tester.tap(find.text('حفظ المورد'));
    await tester.pumpAndSettle();

    expect(find.text('فيه مورد بالاسم ده'), findsOneWidget);
  });

  testWidgets(
    'empty shows «لسه مفيش موردين», and «ضيف أول مورد» opens the new-supplier sheet',
    (tester) async {
      await pump(tester, const SuppliersLoaded(accounts: []));

      expect(find.text('لسه مفيش موردين'), findsOneWidget);
      expect(
        find.text(
          'ضيف الشركة اللي بتاخد منها زيت بالأجل، وسجّل فواتيرها ودفعاتها، وهتعرف فاضل كام لكل شركة.',
        ),
        findsOneWidget,
      );
      expect(find.text('علينا للموردين'), findsNothing);

      await tester.tap(find.text('ضيف أول مورد'));
      await tester.pumpAndSettle();

      expect(find.text('حفظ المورد'), findsOneWidget);
    },
  );

  testWidgets('a row pushes /supplier with its id', (tester) async {
    final cubit = _FakeSuppliersCubit(_loaded());
    addTearDown(cubit.close);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => BlocProvider<SuppliersCubit>.value(
            value: cubit,
            child: const SuppliersView(),
          ),
        ),
        GoRoute(
          path: AppRoutes.supplierPath,
          builder: (context, state) => Text('supplier ${state.extra}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router));

    await tester.tap(find.text('مصنع الدلتا'));
    await tester.pumpAndSettle();

    expect(find.text('supplier 4'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SuppliersView), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final long = sampleSupplierAccount(
        supplier: sampleSupplier(
          id: 5,
          name: 'شركة النيل للنقل والتوريدات العامة والزيوت المعدنية',
        ),
        open: [
          sampleSupplierInvoice(
            total: const Money.pounds(1234500),
            paid: const Money.pounds(450),
          ),
        ],
      );
      await pump(
        tester,
        _loaded([long, _nile, _delta]),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }
}

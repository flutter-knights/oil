import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/features/suppliers/data/suppliers_repository.dart';
import 'package:oil/features/suppliers/model/supplier_account.dart';
import 'package:oil/features/suppliers/model/supplier_payment.dart';
import 'package:oil/features/suppliers/view/supplier_view.dart';
import 'package:oil/features/suppliers/view_model/supplier_cubit.dart';
import 'package:oil/features/suppliers/view_model/supplier_invoice_cubit.dart';
import 'package:oil/features/suppliers/view_model/supplier_payment_cubit.dart';
import 'package:oil/features/suppliers/view_model/supplier_state.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_invoice_cubit.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_payment_cubit.dart';

import '../../../support/pump_app.dart';
import '../../../support/suppliers.dart';

class _FakeSupplierCubit extends Cubit<SupplierState> implements SupplierCubit {
  _FakeSupplierCubit(super.initialState);

  final calls = <int>[];

  @override
  SuppliersRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now =>
      () => supplierToday;

  @override
  void watch(int supplierId) => calls.add(supplierId);
}

SupplierLoaded _loaded(SupplierAccount account) =>
    SupplierLoaded(account: account, today: supplierToday);

Finder _tile(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(AppListTile));

final _paidNow = sampleSupplierPayment(
  id: 6,
  createdAt: DateTime(2026, 10, 2, 9),
  amount: const Money.pounds(12000),
  shares: [
    SupplierShare(
      invoiceId: 8,
      invoiceAt: DateTime(2026, 10, 2, 9),
      amount: const Money.pounds(12000),
    ),
  ],
  withInvoice: true,
);

final _voided = sampleSupplierPayment(
  id: 7,
  createdAt: DateTime(2026, 11, 4, 9),
  amount: const Money.pounds(4000),
  shares: [
    SupplierShare(
      invoiceId: 2,
      invoiceAt: DateTime(2026, 9, 10, 10),
      amount: const Money.pounds(4000),
    ),
  ],
  isVoided: true,
);

void main() {
  late MockSuppliersRepository repository;

  setUpAll(loadAppFonts);

  setUp(() async {
    repository = MockSuppliersRepository();
    await sl.reset();
    sl
      ..registerFactory(() => SupplierInvoiceCubit(repository: repository))
      ..registerFactory(() => SupplierPaymentCubit(repository: repository))
      ..registerFactory(() => VoidSupplierInvoiceCubit(repository: repository))
      ..registerFactory(() => VoidSupplierPaymentCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<_FakeSupplierCubit> pump(
    WidgetTester tester,
    SupplierState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeSupplierCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        BlocProvider<SupplierCubit>.value(
          value: cubit,
          child: const SupplierView(id: 3),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  testWidgets(
    'shows the remaining, the open count, and «دفعة» before «فاتورة جديدة»',
    (tester) async {
      await pump(tester, _loaded(sampleSupplierAccount()));

      expect(find.text('شركة النيل لتوزيع الزيوت'), findsOneWidget);
      expect(find.text('فاضل علينا'), findsOneWidget);
      expect(find.text('32,000'), findsOneWidget);
      expect(find.text('فاتورتين مفتوحتين'), findsOneWidget);
      expect(
        tester.getCenter(find.text('دفعة')).dx,
        greaterThan(tester.getCenter(find.text('فاتورة جديدة')).dx),
      );
    },
  );

  testWidgets('nothing owed shows «خالص» and hides «دفعة»', (tester) async {
    await pump(
      tester,
      _loaded(
        sampleSupplierAccount(
          open: const [],
          paidOff: [sampleSupplierInvoice(paid: const Money.pounds(32000))],
          payments: const [],
        ),
      ),
    );

    expect(
      find.ancestor(of: find.text('خالص'), matching: find.byType(CustomBadge)),
      findsOneWidget,
    );
    expect(find.text('مفيش فواتير مفتوحة'), findsOneWidget);
    expect(find.text('دفعة'), findsNothing);
    expect(find.text('فاتورة جديدة'), findsOneWidget);
    expect(find.text('الفواتير المفتوحة'), findsNothing);
    expect(find.text('سجل الدفعات'), findsNothing);
  });

  testWidgets(
    'an open opening balance reads its year and «مديونية قديمة»; an invoice reads «الدفع 7,000 من 32,000» and «فاضل»',
    (tester) async {
      await pump(tester, _loaded(sampleSupplierAccount()));

      expect(find.text('الفواتير المفتوحة'), findsOneWidget);
      expect(
        find.descendant(
          of: _tile('1 سبتمبر 2026'),
          matching: find.text('مديونية قديمة'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _tile('10 سبتمبر'),
          matching: find.text('الدفع 7,000 من 32,000'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _tile('10 سبتمبر'), matching: find.text('فاضل')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _tile('10 سبتمبر'), matching: find.text('25,000')),
        findsOneWidget,
      );
      expect(find.text('الدفعة بتسدد الأقدم الأول'), findsOneWidget);
    },
  );

  testWidgets('an open invoice with nothing paid reads «لسه مفيش دفعات»', (
    tester,
  ) async {
    await pump(
      tester,
      _loaded(
        sampleSupplierAccount(
          open: [sampleSupplierInvoice(paid: Money.zero)],
          payments: const [],
        ),
      ),
    );

    expect(
      find.descendant(
        of: _tile('10 سبتمبر'),
        matching: find.text('لسه مفيش دفعات'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a paid-off invoice reads «الإجمالي 15,500 ج.م» with «خالصة»', (
    tester,
  ) async {
    await pump(
      tester,
      _loaded(
        sampleSupplierAccount(
          paidOff: [
            sampleSupplierInvoice(
              id: 4,
              createdAt: DateTime(2026, 8, 20),
              total: const Money.pounds(15500),
              paid: const Money.pounds(15500),
            ),
          ],
        ),
      ),
    );

    expect(find.text('فواتير خالصة'), findsOneWidget);
    expect(
      find.descendant(
        of: _tile('20 أغسطس'),
        matching: find.text('الإجمالي 15,500 ج.م'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _tile('20 أغسطس'), matching: find.text('خالصة')),
      findsOneWidget,
    );
  });

  testWidgets('a paid-off opening balance reads «المديونية القديمة»', (
    tester,
  ) async {
    await pump(tester, _loaded(paidOffOpening));

    expect(
      find.descendant(
        of: _tile('المديونية القديمة'),
        matching: find.text('الإجمالي 18,000 ج.م'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _tile('المديونية القديمة'),
        matching: find.text('خالصة'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'a paid-now reads «مع الفاتورة» and opens nothing; a voided payment reads «ملغاة» and is struck through',
    (tester) async {
      await pump(
        tester,
        _loaded(sampleSupplierAccount(payments: [_voided, _paidNow])),
      );

      expect(find.text('سجل الدفعات'), findsOneWidget);
      expect(
        find.text('اللي اتدفع مع الفاتورة بيتلغي مع فاتورته'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _tile('2 أكتوبر'),
          matching: find.text('مع الفاتورة'),
        ),
        findsOneWidget,
      );
      expect(tester.widget<AppListTile>(_tile('2 أكتوبر')).onTap, isNull);

      await tester.tap(find.text('2 أكتوبر'));
      await tester.pumpAndSettle();

      expect(find.text('إلغاء الدفعة'), findsNothing);

      expect(
        find.descendant(of: _tile('4 نوفمبر'), matching: find.text('ملغاة')),
        findsOneWidget,
      );
      expect(tester.widget<AppListTile>(_tile('4 نوفمبر')).onTap, isNull);
      expect(
        tester.widget<Text>(find.text('4,000 ج.م')).style?.decoration,
        TextDecoration.lineThrough,
      );
      expect(
        tester.widget<Text>(find.text('12,000 ج.م')).style?.decoration,
        isNot(TextDecoration.lineThrough),
      );
    },
  );

  testWidgets('a payment of two shares reads as two lines', (tester) async {
    await pump(tester, _loaded(sampleSupplierAccount()));

    expect(
      find.descendant(
        of: _tile('20 سبتمبر'),
        matching: find.text(
          '18,000 على المديونية القديمة\n7,000 على فاتورة 10 سبتمبر',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'tapping an invoice opens its void sheet; tapping a payment opens the void-payment sheet',
    (tester) async {
      await pump(tester, _loaded(sampleSupplierAccount()));

      await tester.tap(find.text('10 سبتمبر'));
      await tester.pumpAndSettle();

      expect(find.text('إلغاء فاتورة 10 سبتمبر'), findsOneWidget);

      await tester.tap(find.text('رجوع'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('20 سبتمبر'));
      await tester.tap(find.text('20 سبتمبر'));
      await tester.pumpAndSettle();

      expect(find.text('إلغاء الدفعة'), findsNWidgets(2));
    },
  );

  testWidgets('«دفعة» and «فاتورة جديدة» open their sheets', (tester) async {
    await pump(tester, _loaded(sampleSupplierAccount()));

    await tester.tap(find.text('دفعة'));
    await tester.pumpAndSettle();

    expect(find.text('تأكيد الدفعة'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('فاتورة جديدة'));
    await tester.pumpAndSettle();

    expect(find.text('حفظ الفاتورة'), findsOneWidget);
  });

  testWidgets('the dial button shows only with a phone', (tester) async {
    await pump(tester, _loaded(sampleSupplierAccount()));

    expect(find.byTooltip('اتصال'), findsOneWidget);
    expect(find.text(AppFormat.isolate('01001234567')), findsOneWidget);

    await pump(
      tester,
      _loaded(sampleSupplierAccount(supplier: sampleSupplier(phone: null))),
    );

    expect(find.byTooltip('اتصال'), findsNothing);
  });

  testWidgets('an error retries', (tester) async {
    final cubit = await pump(
      tester,
      const SupplierError(failure: DatabaseFailure('x')),
    );

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);

    await tester.tap(find.text('حاول تاني'));

    expect(cubit.calls, [3]);
  });

  testWidgets('loading shows a spinner', (tester) async {
    await pump(tester, const SupplierLoading());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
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
          sampleSupplierAccount(
            supplier: sampleSupplier(
              name: 'شركة النيل للنقل والتوريدات العامة والزيوت المعدنية',
            ),
            open: [
              sampleSupplierInvoice(
                id: 1,
                createdAt: DateTime(2025, 9, 1),
                total: const Money.pounds(1234500),
                paid: const Money.pounds(18000),
                isOpening: true,
              ),
              sampleSupplierInvoice(),
            ],
            paidOff: [
              sampleSupplierInvoice(
                id: 4,
                total: const Money.pounds(15500),
                paid: const Money.pounds(15500),
              ),
            ],
            payments: [sampleSupplierPayment(), _paidNow, _voided],
          ),
        ),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }
}

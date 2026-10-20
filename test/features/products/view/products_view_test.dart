import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/view/products_view.dart';
import 'package:oil/features/products/view_model/products_cubit.dart';
import 'package:oil/features/products/view_model/products_state.dart';

import '../../../support/products.dart';
import '../../../support/pump_app.dart';

class _FakeProductsCubit extends Cubit<ProductsState> implements ProductsCubit {
  _FakeProductsCubit(super.initialState);

  final stops = <int>[];
  final reactivations = <int>[];

  @override
  ProductsRepository get repository => throw UnimplementedError();

  @override
  void watch() {}

  @override
  void search(String query) {}

  @override
  Future<void> stop(int id) async => stops.add(id);

  @override
  Future<void> reactivate(int id) async => reactivations.add(id);

  void push(ProductsState state) => emit(state);
}

final _mobil = sampleProduct(name: 'Mobil Super 5W-30');
final _valvoline = sampleProduct(
  id: 2,
  name: 'Valvoline 15W-40',
  stoppedAt: DateTime(2026, 8, 2),
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Future<_FakeProductsCubit> pump(
    WidgetTester tester,
    ProductsState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeProductsCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        BlocProvider<ProductsCubit>.value(
          value: cubit,
          child: const ProductsView(),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  testWidgets('loading shows a spinner', (tester) async {
    await pump(tester, const ProductsLoading());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('an error shows the localized message', (tester) async {
    await pump(tester, const ProductsError(failure: DatabaseFailure('x')));

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
  });

  testWidgets('no products and no search shows the empty view', (tester) async {
    await pump(tester, const ProductsLoaded(active: [], stopped: []));

    expect(find.text('لسه مفيش منتجات'), findsOneWidget);
  });

  testWidgets('a search with no match says so', (tester) async {
    await pump(
      tester,
      const ProductsLoaded(active: [], stopped: [], query: 'zzz'),
    );

    expect(find.text('مفيش نتايج'), findsOneWidget);
  });

  testWidgets('lists active products, with stopped ones folded away', (
    tester,
  ) async {
    await pump(tester, ProductsLoaded(active: [_mobil], stopped: [_valvoline]));

    expect(find.text('Mobil Super 5W-30'), findsOneWidget);
    expect(find.text('منتجات موقوفة'), findsOneWidget);
    expect(find.text('Valvoline 15W-40'), findsNothing);
  });

  testWidgets('a long-press opens the actions menu', (tester) async {
    await pump(tester, ProductsLoaded(active: [_mobil], stopped: const []));

    await tester.longPress(find.text('Mobil Super 5W-30'));
    await tester.pumpAndSettle();

    expect(find.text('توريد'), findsOneWidget);
    expect(find.text('إيقاف'), findsOneWidget);
  });

  testWidgets('the ⋮ button opens the actions menu', (tester) async {
    await pump(tester, ProductsLoaded(active: [_mobil], stopped: const []));

    await tester.tap(find.byTooltip('إجراءات المنتج'));
    await tester.pumpAndSettle();

    expect(find.text('تعديل المنتج'), findsOneWidget);
    expect(find.text('توريد'), findsOneWidget);
  });

  testWidgets('the menu\'s stop action confirms, then stops', (tester) async {
    final cubit = await pump(
      tester,
      ProductsLoaded(active: [_mobil], stopped: const []),
    );

    await tester.longPress(find.text('Mobil Super 5W-30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إيقاف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إيقاف'));
    await tester.pumpAndSettle();

    expect(cubit.stops, [1]);
  });

  testWidgets('a stopped product reactivates from its ⋮ menu', (tester) async {
    final cubit = await pump(
      tester,
      ProductsLoaded(active: const [], stopped: [_valvoline]),
    );

    await tester.tap(find.text('منتجات موقوفة'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('إجراءات المنتج'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تفعيل المنتج'));
    await tester.pumpAndSettle();

    expect(cubit.reactivations, [2]);
  });

  testWidgets('a write that lands shows its snackbar', (tester) async {
    final cubit = await pump(
      tester,
      ProductsLoaded(active: [_mobil], stopped: const []),
    );

    cubit.push(
      ProductsLoaded(
        active: const [],
        stopped: [_mobil],
        write: ProductWrite.stopped,
      ),
    );
    await tester.pump();

    expect(find.text('اتوقف المنتج'), findsOneWidget);
    await settleSnackBar(tester);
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
        ProductsLoaded(active: [_mobil], stopped: [_valvoline]),
        locale: locale,
        textScale: 1.3,
      );
      await tester.tap(
        find.text(
          locale.languageCode == 'ar' ? 'منتجات موقوفة' : 'Stopped products',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Valvoline 15W-40'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/view/edit_product_view.dart';
import 'package:oil/features/products/view_model/edit_product_cubit.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../support/products.dart';
import '../../../support/pump_app.dart';

void main() {
  late MockProductsRepository repository;
  final l10n = lookupAppLocalizations(AppLocales.arabic);

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(sampleDraft());
  });

  setUp(() {
    repository = MockProductsRepository();
    when(
      () => repository.update(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    when(
      () => repository.reactivate(any()),
    ).thenAnswer((_) async => const Right(unit));
  });

  Future<GoRouter> pump(WidgetTester tester, List<Product> products) async {
    when(() => repository.getAll()).thenAnswer((_) async => Right(products));
    final id = products.first.id;
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/edit',
          builder: (context, state) => BlocProvider(
            create: (_) => EditProductCubit(repository: repository)..load(id),
            child: EditProductView(id: id, scan: (_) async => null),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router, locale: AppLocales.arabic));
    router.push('/edit');
    await tester.pumpAndSettle();
    return router;
  }

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );

  testWidgets('seeds the fields from the product', (tester) async {
    await pump(tester, [sampleProduct(id: 7, name: 'Mobil Super 5W-30')]);

    expect(
      tester.widget<TextField>(field(l10n.productName)).controller!.text,
      'Mobil Super 5W-30',
    );
    expect(
      tester.widget<TextField>(field(l10n.minSealed)).controller!.text,
      '3',
    );
  });

  testWidgets('the size field is read-only', (tester) async {
    await pump(tester, [sampleProduct(id: 7)]);

    expect(tester.widget<TextField>(field(l10n.size)).enabled, isFalse);
  });

  testWidgets('the sale mode switches and saves, with no history caption', (
    tester,
  ) async {
    await pump(tester, [sampleProduct(id: 7)]);

    expect(find.text(l10n.lockedByHistory), findsOneWidget);
    expect(find.text(l10n.literPrice), findsOneWidget);
    await tester.ensureVisible(find.text(l10n.saleModeWhole));
    await tester.tap(find.text(l10n.saleModeWhole));
    await tester.pumpAndSettle();

    expect(find.text(l10n.literPrice), findsNothing);
    await tester.tap(find.text(l10n.saveChanges));
    await tester.pumpAndSettle();

    final draft =
        verify(() => repository.update(7, captureAny())).captured.single
            as ProductDraft;
    expect(draft.saleMode, SaleMode.whole);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a stopped product shows the reactivate callout', (tester) async {
    await pump(tester, [sampleProduct(id: 7, stoppedAt: DateTime(2026, 9, 1))]);

    expect(find.text(l10n.editStoppedTitle), findsOneWidget);
    expect(find.text(l10n.reactivateProduct), findsOneWidget);
  });

  testWidgets('saving a change pops with the success snackbar', (tester) async {
    await pump(tester, [sampleProduct(id: 7, name: 'Mobil')]);

    await tester.enterText(field(l10n.grade), '0W-40');
    await tester.pump();
    await tester.tap(find.text(l10n.saveChanges));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text(l10n.changesSaved), findsOneWidget);
    verify(() => repository.update(7, any())).called(1);
  });

  testWidgets('a piece shows its name, average price, threshold and pieces', (
    tester,
  ) async {
    await pump(tester, [samplePiece()]);

    for (final label in ['اسم المنتج', 'متوسط السعر', 'حد النقص', '12 قطعة']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    for (final label in [
      'الباركود',
      'الماركة',
      'اللزوجة',
      'الحجم',
      'طريقة البيع',
      'سعر الجركن',
      'سعر اللتر',
    ]) {
      expect(find.text(label), findsNothing, reason: label);
    }
  });

  testWidgets('used oil shows the reduced form (no barcode)', (tester) async {
    await pump(tester, [sampleUsedOil(id: 9)]);

    expect(find.text(l10n.productName), findsOneWidget);
    expect(find.text(l10n.barcode), findsNothing);
    expect(find.text(l10n.minSealed), findsNothing);
  });
}

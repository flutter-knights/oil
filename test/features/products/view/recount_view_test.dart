import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/view/recount_view.dart';
import 'package:oil/features/products/view_model/recount_cubit.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../support/products.dart';
import '../../../support/pump_app.dart';

void main() {
  late MockProductsRepository repository;
  final l10n = lookupAppLocalizations(AppLocales.arabic);

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue((sealedQty: 0, looseMl: 0));
  });

  setUp(() {
    repository = MockProductsRepository();
    when(
      () => repository.setStock(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
  });

  Future<GoRouter> pump(WidgetTester tester, Product product) async {
    when(
      () => repository.getById(product.id),
    ).thenAnswer((_) async => Right(product));
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/recount',
          builder: (context, state) => BlocProvider(
            create: (_) =>
                RecountCubit(repository: repository)..load(product.id),
            child: RecountView(id: product.id),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router, locale: AppLocales.arabic));
    router.push('/recount');
    await tester.pumpAndSettle();
    return router;
  }

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );

  testWidgets('seeds the current count and disables save with no change', (
    tester,
  ) async {
    await pump(
      tester,
      sampleProduct(id: 7, sealedQty: 12, looseMl: 0, saleMode: SaleMode.whole),
    );

    expect(
      tester.widget<TextField>(field(l10n.sealedQty)).controller!.text,
      '12',
    );
    expect(find.text(l10n.recountNoChange), findsOneWidget);
  });

  testWidgets('a piece is counted by «العدد», with no loose litres', (
    tester,
  ) async {
    await pump(tester, samplePiece());

    expect(
      tester.widget<TextField>(field(l10n.pieceCount)).controller!.text,
      '12',
    );
    expect(find.text(l10n.sealedQty), findsNothing);
    expect(find.text(l10n.looseLitres), findsNothing);
  });

  testWidgets('a count past nine digits says «رقم مش صحيح» on save', (
    tester,
  ) async {
    await pump(
      tester,
      sampleProduct(id: 7, sealedQty: 12, looseMl: 0, saleMode: SaleMode.whole),
    );

    await tester.enterText(field(l10n.sealedQty), '1000000000');
    await tester.pump();

    expect(find.text(l10n.recountNoChange), findsNothing);
    expect(find.text(l10n.afterRecount), findsNothing);

    await tester.tap(find.text(l10n.recountSave));
    await tester.pumpAndSettle();

    expect(find.text(l10n.fieldInvalidNumber), findsOneWidget);
    verifyNever(() => repository.setStock(any(), any()));
  });

  testWidgets('a small count saves and pops', (tester) async {
    await pump(
      tester,
      sampleProduct(id: 7, sealedQty: 12, looseMl: 0, saleMode: SaleMode.whole),
    );

    await tester.enterText(field(l10n.sealedQty), '13');
    await tester.pump();
    await tester.tap(find.text(l10n.recountSave));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text(l10n.recountSaved), findsOneWidget);
    verify(() => repository.setStock(7, (sealedQty: 13, looseMl: 0))).called(1);
  });

  testWidgets('a large drop opens the confirmation sheet', (tester) async {
    await pump(
      tester,
      sampleProduct(
        id: 7,
        sealedQty: 12,
        minSealed: 3,
        saleMode: SaleMode.whole,
      ),
    );

    await tester.enterText(field(l10n.sealedQty), '2');
    await tester.pump();
    await tester.tap(find.text(l10n.recountSave));
    await tester.pumpAndSettle();

    expect(find.text(l10n.recountConfirmTitle), findsOneWidget);
    verifyNever(() => repository.setStock(any(), any()));
  });

  testWidgets('a load failure shows the specific error, not not-found', (
    tester,
  ) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => BlocProvider(
            create: (_) => RecountCubit(repository: repository)..load(7),
            child: const RecountView(id: 7),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router, locale: AppLocales.arabic));
    await tester.pumpAndSettle();

    expect(find.text(l10n.databaseError), findsWidgets);
    expect(find.text(l10n.restockNotFound), findsNothing);
  });

  testWidgets('a missing product shows the not-found view', (tester) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => const Right(null));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => BlocProvider(
            create: (_) => RecountCubit(repository: repository)..load(7),
            child: const RecountView(id: 7),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router, locale: AppLocales.arabic));
    await tester.pumpAndSettle();

    expect(find.text(l10n.restockNotFound), findsOneWidget);
  });
}

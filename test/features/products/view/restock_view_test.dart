import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/view/restock_view.dart';
import 'package:oil/features/products/view/widgets/product_text.dart';
import 'package:oil/features/products/view_model/restock_cubit.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../support/products.dart';
import '../../../support/pump_app.dart';

void main() {
  late MockProductsRepository repository;
  final l10n = lookupAppLocalizations(AppLocales.arabic);

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(Money.zero);
  });

  setUp(() {
    repository = MockProductsRepository();
    when(
      () => repository.restock(
        any(),
        addedSealed: any(named: 'addedSealed'),
        addedLooseMl: any(named: 'addedLooseMl'),
        cost: any(named: 'cost'),
      ),
    ).thenAnswer((_) async => const Right(unit));
  });

  Future<GoRouter> pump(WidgetTester tester, {int id = 7}) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/restock',
          builder: (context, state) => BlocProvider(
            create: (_) => RestockCubit(repository: repository)..load(id),
            child: RestockView(id: id),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router, locale: AppLocales.arabic));
    router.push('/restock');
    await tester.pumpAndSettle();
    return router;
  }

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );

  testWidgets('shows the current stock and the prefilled cost', (tester) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => Right(sampleProduct(id: 7)));

    await pump(tester);

    expect(find.text(sampleProduct(id: 7).stockLine(l10n)), findsNWidgets(2));
    expect(
      tester.widget<TextField>(field(l10n.restockCostField)).controller!.text,
      '820',
    );
  });

  testWidgets('the after line updates as a quantity is typed', (tester) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => Right(sampleProduct(id: 7)));
    await pump(tester);

    await tester.enterText(field(l10n.addedSealed), '6');
    await tester.pump();

    expect(
      find.text(
        sampleProduct(id: 7).stockLine(l10n, (sealedQty: 18, looseMl: 2500)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a piece restocks in pieces, with no loose litres', (
    tester,
  ) async {
    when(
      () => repository.getById(11),
    ).thenAnswer((_) async => Right(samplePiece()));
    await pump(tester, id: 11);

    await tester.enterText(field(l10n.addedSealed), '2');
    await tester.pump();

    expect(find.text('14 قطعة'), findsOneWidget);
    expect(find.text(l10n.looseLitres), findsNothing);
  });

  testWidgets('a missing product shows the not-found view', (tester) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => const Right(null));

    await pump(tester);

    expect(find.text(l10n.restockNotFound), findsOneWidget);
  });

  testWidgets('a successful restock pops and shows the success snackbar', (
    tester,
  ) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => Right(sampleProduct(id: 7)));
    await pump(tester);

    await tester.enterText(field(l10n.addedSealed), '6');
    await tester.tap(find.text(l10n.restockConfirm));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text(l10n.restockSaved), findsOneWidget);
  });

  testWidgets('submitting with nothing added shows the quantity error', (
    tester,
  ) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => Right(sampleProduct(id: 7)));
    await pump(tester);

    await tester.tap(find.text(l10n.restockConfirm));
    await tester.pump();

    expect(find.text(l10n.fieldAddedRequired), findsOneWidget);
  });

  testWidgets('the quantity field rejects a decimal', (tester) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => Right(sampleProduct(id: 7)));
    await pump(tester);

    await tester.enterText(field(l10n.addedSealed), '2.5');
    await tester.pump();

    expect(
      tester.widget<TextField>(field(l10n.addedSealed)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('the cost field groups thousands', (tester) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => Right(sampleProduct(id: 7)));
    await pump(tester);

    await tester.enterText(field(l10n.restockCostField), '1500');
    await tester.pump();

    expect(
      tester.widget<TextField>(field(l10n.restockCostField)).controller!.text,
      '1,500',
    );
  });

  testWidgets('a load failure shows the specific error, not the generic one', (
    tester,
  ) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await pump(tester);

    expect(find.text(l10n.databaseError), findsWidgets);
    expect(find.text(l10n.genericError), findsNothing);
  });

  testWidgets('the not-found retry reloads the product', (tester) async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => const Right(null));
    await pump(tester);

    await tester.tap(find.text(l10n.retry));
    await tester.pumpAndSettle();

    verify(() => repository.getById(7)).called(2);
  });
}

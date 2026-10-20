import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/view/widgets/product_actions_sheet.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';

void main() {
  testWidgets('an active product offers edit, restock and stop', (
    tester,
  ) async {
    ProductAction? result;
    await tester.pumpWidget(
      launcherApp(
        (context) async =>
            result = await showProductActionsSheet(context, sampleProduct()),
      ),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.text('تعديل المنتج'), findsOneWidget);
    expect(find.text('توريد'), findsOneWidget);
    expect(find.text('جرد المخزون'), findsOneWidget);
    expect(find.text('إيقاف'), findsOneWidget);

    await tester.tap(find.text('توريد'));
    await tester.pumpAndSettle();
    expect(result, ProductAction.restock);
  });

  testWidgets('used oil offers edit and stop only (no restock or recount)', (
    tester,
  ) async {
    ProductAction? result;
    await tester.pumpWidget(
      launcherApp(
        (context) async =>
            result = await showProductActionsSheet(context, sampleUsedOil()),
      ),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.text('تعديل المنتج'), findsOneWidget);
    expect(find.text('توريد'), findsNothing);
    expect(find.text('جرد المخزون'), findsNothing);
    expect(find.text('إيقاف'), findsOneWidget);

    await tester.tap(find.text('تعديل المنتج'));
    await tester.pumpAndSettle();
    expect(result, ProductAction.edit);
  });

  testWidgets('a stopped product offers edit and reactivate only', (
    tester,
  ) async {
    ProductAction? result;
    await tester.pumpWidget(
      launcherApp(
        (context) async => result = await showProductActionsSheet(
          context,
          sampleProduct(stoppedAt: DateTime(2026, 9, 1)),
        ),
      ),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.text('تعديل المنتج'), findsOneWidget);
    expect(find.text('تفعيل المنتج'), findsOneWidget);
    expect(find.text('توريد'), findsNothing);
    expect(find.text('جرد المخزون'), findsNothing);
    expect(find.text('إيقاف'), findsNothing);

    await tester.tap(find.text('تفعيل المنتج'));
    await tester.pumpAndSettle();
    expect(result, ProductAction.reactivate);
  });
}

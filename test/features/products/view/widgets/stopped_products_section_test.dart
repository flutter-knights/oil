import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/view/widgets/stopped_products_section.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  final valvoline = sampleProduct(
    id: 2,
    name: 'Valvoline 15W-40',
    stoppedAt: DateTime(2026, 8, 2),
  );

  testWidgets('starts collapsed and opens on a tap of its header', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final reactivated = <Product>[];
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: StoppedProductsSection(
            stopped: [valvoline],
            onReactivate: reactivated.add,
          ),
        ),
      ),
    );

    expect(find.text('Valvoline 15W-40'), findsNothing);
    expect(
      tester.getSemantics(find.text('منتجات موقوفة')),
      isSemantics(hasExpandedState: true, isExpanded: false),
    );

    await tester.tap(find.text('منتجات موقوفة'));
    await tester.pumpAndSettle();

    expect(find.text('Valvoline 15W-40'), findsOneWidget);
    expect(find.text('اتوقف 2 أغسطس'), findsOneWidget);
    await tester.tap(find.text('تفعيل'));
    expect(reactivated, [valvoline]);
    handle.dispose();
  });
}

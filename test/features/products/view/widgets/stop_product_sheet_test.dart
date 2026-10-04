import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/view/widgets/stop_product_sheet.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';

void main() {
  for (final (button, expected) in [('إيقاف', true), ('إلغاء', false)]) {
    testWidgets('«$button» closes the sheet with $expected', (tester) async {
      bool? result;
      await tester.pumpWidget(
        launcherApp(
          (context) async =>
              result = await showStopProductSheet(context, sampleProduct()),
        ),
      );

      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();
      expect(find.text('إيقاف المنتج؟'), findsOneWidget);

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(result, expected);
    });
  }
}

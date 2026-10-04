import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_error_view.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows the message and a localized retry', (tester) async {
        var retries = 0;
        await tester.pumpWidget(
          testApp(
            CustomErrorView(message: 'حصلت مشكلة', onRetry: () => retries++),
            locale: locale,
          ),
        );

        expect(find.text('حصلت مشكلة'), findsOneWidget);
        await tester.tap(
          find.text(locale.languageCode == 'ar' ? 'حاول تاني' : 'Try again'),
        );
        expect(retries, 1);
        await expectMeetsGuidelines(tester);
      });
    });
  }
}

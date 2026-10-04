import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/core/widgets/field_label.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      testWidgets('a required label shows the marker and says so', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            const FieldLabel(label: 'طريقة البيع', isRequired: true),
            locale: locale,
          ),
        );

        expect(find.text('*'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            'طريقة البيع, ${arabic ? 'مطلوب' : 'Required'}',
          ),
          findsOneWidget,
        );
      });

      testWidgets('an optional label shows the chip', (tester) async {
        await tester.pumpWidget(
          testApp(
            const FieldLabel(label: 'لتر سايب', isOptional: true),
            locale: locale,
          ),
        );

        expect(find.text(arabic ? 'اختياري' : 'Optional'), findsOneWidget);
        expect(find.text('*'), findsNothing);
        expect(
          find.bySemanticsLabel('لتر سايب, ${arabic ? 'اختياري' : 'Optional'}'),
          findsOneWidget,
        );
      });
    });
  }

  testWidgets('a text field labels itself with it', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      testApp(CustomTextInput(label: 'اسم العميل', controller: controller)),
    );

    expect(
      find.descendant(
        of: find.byType(CustomTextInput),
        matching: find.byType(FieldLabel),
      ),
      findsOneWidget,
    );
  });
}

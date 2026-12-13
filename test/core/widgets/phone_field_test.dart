import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/contact_phone_button.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/core/widgets/phone_field.dart';

import '../../support/pump_app.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final locale in testLocales) {
    testWidgets('warns while empty and goes quiet once typed, '
        '${locale.languageCode}', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        testApp(
          SizedBox(
            width: 328,
            child: PhoneField(
              controller: controller,
              pick: () async => '01199887766',
              warning: 'تحذير',
            ),
          ),
          locale: locale,
        ),
      );

      expect(find.text('تحذير'), findsOneWidget);
      expect(find.byType(ContactPhoneButton), findsOneWidget);

      await tester.enterText(find.byType(TextField), '0101');
      await tester.pump();

      expect(find.text('تحذير'), findsNothing);

      controller.clear();
      await tester.pump();

      expect(find.text('تحذير'), findsOneWidget);

      await tester.tap(find.byType(ContactPhoneButton));
      await tester.pumpAndSettle();

      expect(controller.text, '01199887766');
      expect(find.text('تحذير'), findsNothing);
      await expectMeetsGuidelines(tester);
    });
  }

  testWidgets('a filled field leaves no gap below it', (tester) async {
    final controller = TextEditingController(text: '01012345678');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: PhoneField(
            controller: controller,
            pick: () async => null,
            warning: 'تحذير',
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(PhoneField)).height,
      tester.getSize(find.byType(CustomTextInput)).height,
    );

    controller.clear();
    await tester.pump();

    expect(
      tester.getSize(find.byType(PhoneField)).height,
      greaterThan(tester.getSize(find.byType(CustomTextInput)).height),
    );
  });

  testWidgets('types left to right on the phone keyboard in ASCII digits', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      testApp(
        PhoneField(
          controller: controller,
          pick: () async => null,
          warning: 'w',
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.textDirection, TextDirection.ltr);
    expect(field.keyboardType, TextInputType.phone);

    await tester.enterText(find.byType(TextField), '٠١٠١٢٣');
    expect(controller.text, '010123');
  });

  testWidgets('takes a label and, with no warning, is just the field', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      testApp(
        PhoneField(
          controller: controller,
          pick: () async => null,
          label: 'التليفون',
        ),
      ),
    );

    expect(find.text('التليفون'), findsOneWidget);
    expect(
      tester.getSize(find.byType(PhoneField)).height,
      tester.getSize(find.byType(CustomTextInput)).height,
    );
  });
}

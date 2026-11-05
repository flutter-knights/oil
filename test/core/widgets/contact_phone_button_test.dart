import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/contact_phone_button.dart';
import 'package:oil/core/widgets/custom_text_input.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      final tooltip = locale.languageCode == 'ar'
          ? 'اختار من جهات الاتصال'
          : 'Pick from contacts';

      Future<TextEditingController> pump(
        WidgetTester tester,
        Future<String?> Function() pick, {
        String typed = '',
      }) async {
        final controller = TextEditingController(text: typed);
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          testApp(
            CustomTextInput(
              label: 'Phone',
              controller: controller,
              suffix: ContactPhoneButton(controller: controller, pick: pick),
            ),
            locale: locale,
          ),
        );
        return controller;
      }

      testWidgets('writes the picked number over what was typed', (
        tester,
      ) async {
        final controller = await pump(
          tester,
          () async => '01112345678',
          typed: '0100',
        );

        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();

        expect(controller.text, '01112345678');
        expect(controller.selection, const TextSelection.collapsed(offset: 11));
      });

      testWidgets('keeps the field when the picker is closed', (tester) async {
        final controller = await pump(tester, () async => null, typed: '0100');

        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();

        expect(controller.text, '0100');
      });

      testWidgets('leaves the field alone once it is off the screen', (
        tester,
      ) async {
        final release = Future<String?>.delayed(
          const Duration(milliseconds: 50),
          () => '01112345678',
        );
        final controller = await pump(tester, () => release, typed: '0100');

        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 100));

        expect(controller.text, '0100');
        expect(tester.takeException(), isNull);
      });

      testWidgets('meets the guidelines', (tester) async {
        await pump(tester, () async => null);

        await expectMeetsGuidelines(tester);
      });
    });
  }
}

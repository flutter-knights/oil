import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/app/theme/typography_styles.dart';
import 'package:oil/core/widgets/custom_icon_button.dart';
import 'package:oil/core/widgets/custom_text_input.dart';

import '../../support/contrast.dart';
import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      late TextEditingController controller;

      setUp(() => controller = TextEditingController());
      tearDown(() => controller.dispose());

      Widget field({
        bool isRequired = false,
        bool isOptional = false,
        String? helper,
        String? errorText,
        ValueChanged<String>? onChanged,
        TextDirection? textDirection,
        bool emphasized = false,
      }) {
        return testApp(
          SizedBox(
            width: 328,
            child: CustomTextInput(
              label: 'اسم العميل',
              controller: controller,
              hint: 'أحمد',
              isRequired: isRequired,
              isOptional: isOptional,
              helper: helper,
              errorText: errorText,
              onChanged: onChanged,
              textDirection: textDirection,
              emphasized: emphasized,
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('shows the label, the required marker and the hint', (
        tester,
      ) async {
        await tester.pumpWidget(field(isRequired: true));

        expect(find.text('اسم العميل'), findsOneWidget);
        expect(find.text('*'), findsOneWidget);
        expect(find.text('أحمد'), findsOneWidget);
      });

      testWidgets('the required marker reads on the grey page', (tester) async {
        await tester.pumpWidget(field(isRequired: true));

        final marker = tester.widget<Text>(find.text('*'));
        expect(
          contrastRatio(marker.style!.color!, lightColorScheme.surface),
          greaterThanOrEqualTo(4.5),
        );
      });

      testWidgets('the label is spoken with the field', (tester) async {
        await tester.pumpWidget(field(isRequired: true));

        expect(
          find.bySemanticsLabel(
            RegExp('اسم العميل, ${arabic ? 'مطلوب' : 'Required'}'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('an optional field shows the chip', (tester) async {
        await tester.pumpWidget(field(isOptional: true));

        expect(find.text(arabic ? 'اختياري' : 'Optional'), findsOneWidget);
      });

      testWidgets('an error replaces the helper', (tester) async {
        await tester.pumpWidget(field(helper: 'افتراضي', errorText: 'مطلوب'));

        expect(find.text('مطلوب'), findsOneWidget);
        expect(find.text('افتراضي'), findsNothing);
      });

      testWidgets('typing reports each change', (tester) async {
        final values = <String>[];
        await tester.pumpWidget(field(onChanged: values.add));

        await tester.enterText(find.byType(TextField), 'أحمد سعيد');
        expect(values, ['أحمد سعيد']);
      });

      testWidgets('a forced direction applies to the field only', (
        tester,
      ) async {
        await tester.pumpWidget(field(textDirection: TextDirection.ltr));

        final editable = tester.widget<EditableText>(find.byType(EditableText));
        expect(editable.textDirection, TextDirection.ltr);
        expect(editable.textAlign, arabic ? TextAlign.right : TextAlign.left);
        expect(
          Directionality.of(tester.element(find.text('اسم العميل'))),
          arabic ? TextDirection.rtl : TextDirection.ltr,
        );
      });

      testWidgets('emphasized draws a large bold value in a taller field', (
        tester,
      ) async {
        await tester.pumpWidget(field());
        final regular = tester.widget<EditableText>(find.byType(EditableText));
        final regularHeight = tester.getSize(find.byType(TextField)).height;
        expect(regular.style.fontSize, TS.medium14.fontSize);
        expect(regular.style.fontWeight, TS.medium14.fontWeight);

        await tester.pumpWidget(field(emphasized: true));

        final emphasized = tester.widget<EditableText>(
          find.byType(EditableText),
        );
        expect(emphasized.style.fontSize, TS.bold22.fontSize);
        expect(emphasized.style.fontWeight, TS.bold22.fontWeight);
        expect(
          tester.getSize(find.byType(TextField)).height,
          greaterThan(regularHeight),
        );
        await expectMeetsGuidelines(tester);
      });

      testWidgets('is accessible', (tester) async {
        await tester.pumpWidget(field(isRequired: true, helper: 'افتراضي'));

        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('an interactive suffix stays its own control', (tester) async {
    final handle = tester.ensureSemantics();
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var clears = 0;
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: CustomTextInput(
            label: 'الصنف',
            controller: controller,
            isRequired: true,
            suffix: CustomIconButton(
              icon: AppIcons.close,
              tooltip: 'مسح',
              style: CustomIconButtonStyle.plain,
              onTap: () => clears++,
            ),
          ),
        ),
      ),
    );

    final button = tester.getSemantics(find.byType(IconButton));
    final field = tester.getSemantics(find.byType(EditableText));
    expect(button.id, isNot(field.id));
    expect(field.label, 'الصنف, مطلوب');
    tester.semantics.tap(
      find.semantics.byPredicate((node) => node.tooltip == 'مسح'),
    );
    await tester.pump();
    expect(clears, 1);
    handle.dispose();
  });
}

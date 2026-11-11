import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/typography_styles.dart';
import 'package:oil/core/widgets/custom_numeric_input.dart';

import '../../support/pump_app.dart';

void main() {
  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Widget field({
    bool allowDecimal = true,
    String? suffix,
    bool emphasized = false,
  }) {
    return testApp(
      SizedBox(
        width: 146,
        child: CustomNumericInput(
          label: 'سعر اللتر',
          controller: controller,
          allowDecimal: allowDecimal,
          suffix: suffix,
          emphasized: emphasized,
        ),
      ),
    );
  }

  testWidgets('normalises Arabic-Indic digits', (tester) async {
    await tester.pumpWidget(field());

    await tester.enterText(find.byType(TextField), '١٢٫٥');
    expect(controller.text, '12.5');
  });

  testWidgets('a trailing decimal point stays after the number in Arabic', (
    tester,
  ) async {
    await tester.pumpWidget(field());

    await tester.enterText(find.byType(TextField), '950.');
    await tester.pump();
    final editable = tester
        .state<EditableTextState>(find.byType(EditableText))
        .renderEditable;
    final digits = editable.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 3),
    );
    final point = editable
        .getBoxesForSelection(
          const TextSelection(baseOffset: 3, extentOffset: 4),
        )
        .single;
    expect(point.left, greaterThanOrEqualTo(digits.last.right - 0.01));
    expect(point.right, greaterThan(editable.size.width - 4));
  });

  testWidgets('an integer field rejects a decimal point', (tester) async {
    await tester.pumpWidget(field(allowDecimal: false));

    await tester.enterText(find.byType(TextField), '1.5');
    expect(controller.text, isEmpty);
  });

  testWidgets('shows its suffix', (tester) async {
    await tester.pumpWidget(field(suffix: 'لتر'));

    expect(find.text('لتر'), findsOneWidget);
    await expectMeetsGuidelines(tester);
  });

  testWidgets('emphasized reaches the text field', (tester) async {
    await tester.pumpWidget(field(suffix: 'ج.م', emphasized: true));

    final style = tester.widget<EditableText>(find.byType(EditableText)).style;
    expect(style.fontSize, TS.bold22.fontSize);
    expect(style.fontWeight, TS.bold22.fontWeight);
    await expectMeetsGuidelines(tester);
  });

  testWidgets('a whole-number field groups thousands as it is typed', (
    tester,
  ) async {
    await tester.pumpWidget(field(allowDecimal: false));

    await tester.enterText(find.byType(TextField), '١٢٥٠٠٠٠');
    expect(controller.text, '1,250,000');
    expect(controller.selection.isCollapsed, isTrue);
    expect(controller.selection.baseOffset, 9);
  });

  testWidgets('a decimal field does not group', (tester) async {
    await tester.pumpWidget(field());

    await tester.enterText(find.byType(TextField), '1250.5');
    expect(controller.text, '1250.5');
  });

  testWidgets(
    'a first tap beside the number in Arabic puts the caret after it',
    (tester) async {
      controller.text = '300';
      await tester.pumpWidget(field());
      final box = tester.getRect(find.byType(TextField));
      final beside = Offset(box.left + 12, box.center.dy);

      await tester.tapAt(beside);
      await tester.pump();
      expect(controller.selection, const TextSelection.collapsed(offset: 3));

      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(beside);
      await tester.pump();
      expect(controller.selection, const TextSelection.collapsed(offset: 0));
    },
  );

  testWidgets('a long-press on an unfocused number keeps the word it selects', (
    tester,
  ) async {
    controller.text = '300';
    await tester.pumpWidget(field());

    await tester.longPress(find.byType(TextField));
    await tester.pumpAndSettle();

    expect(
      controller.selection,
      const TextSelection(baseOffset: 0, extentOffset: 3),
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_numeric_input.dart';

import '../../support/pump_app.dart';

void main() {
  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Widget field({bool allowDecimal = true, String? suffix}) {
    return testApp(
      SizedBox(
        width: 146,
        child: CustomNumericInput(
          label: 'سعر اللتر',
          controller: controller,
          allowDecimal: allowDecimal,
          suffix: suffix,
        ),
      ),
    );
  }

  testWidgets('normalises Arabic-Indic digits', (tester) async {
    await tester.pumpWidget(field());

    await tester.enterText(find.byType(TextField), '١٢٫٥');
    expect(controller.text, '12.5');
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
}

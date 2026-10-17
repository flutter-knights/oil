import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/widgets/app_autocomplete_field.dart';
import 'package:oil/core/widgets/custom_text_input.dart';

import '../../support/pump_app.dart';

const _brands = ['Mobil', 'Mobil 1', 'Castrol', 'وطنية'];

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      late TextEditingController controller;

      setUp(() => controller = TextEditingController());
      tearDown(() => controller.dispose());

      Widget field(
        ValueChanged<String> onSelected, {
        ValueChanged<String>? onSubmitted,
      }) {
        return testApp(
          SizedBox(
            width: 200,
            child: AppAutocompleteField<String>(
              label: 'الماركة',
              controller: controller,
              optionsBuilder: (query) => _brands.where(
                (brand) => AppAutocompleteField.matches(brand, query),
              ),
              displayString: (brand) => brand,
              onSelected: onSelected,
              onSubmitted: onSubmitted,
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('suggests matches and fills the field on selection', (
        tester,
      ) async {
        String? picked;
        await tester.pumpWidget(field((brand) => picked = brand));

        await tester.enterText(find.byType(TextField), 'Mob');
        await tester.pumpAndSettle();
        expect(find.text('Mobil 1'), findsOneWidget);
        expect(find.text('Castrol'), findsNothing);

        await tester.tap(find.text('Mobil 1'));
        await tester.pumpAndSettle();
        expect(picked, 'Mobil 1');
        expect(controller.text, 'Mobil 1');
      });

      testWidgets('matches regardless of letter case', (tester) async {
        await tester.pumpWidget(field((_) {}));

        await tester.enterText(find.byType(TextField), 'mob');
        await tester.pumpAndSettle();
        expect(find.text('Mobil'), findsOneWidget);
        expect(find.text('Mobil 1'), findsOneWidget);
        expect(find.text('Castrol'), findsNothing);
      });

      testWidgets('matches anywhere in the name', (tester) async {
        await tester.pumpWidget(field((_) {}));

        await tester.enterText(find.byType(TextField), 'trol');
        await tester.pumpAndSettle();
        expect(find.text('Castrol'), findsOneWidget);
        expect(find.text('Mobil'), findsNothing);
      });

      testWidgets('matches Arabic spelling variants', (tester) async {
        await tester.pumpWidget(field((_) {}));

        await tester.enterText(find.byType(TextField), 'وطنيه');
        await tester.pumpAndSettle();
        expect(find.text('وطنية'), findsOneWidget);
      });

      testWidgets('Done keeps what was typed', (tester) async {
        String? picked;
        await tester.pumpWidget(field((brand) => picked = brand));

        await tester.enterText(find.byType(TextField), 'Mob');
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(controller.text, 'Mob');
        expect(picked, isNull);
      });

      testWidgets('Done hands the typed text over and picks nothing', (
        tester,
      ) async {
        String? picked;
        String? submitted;
        await tester.pumpWidget(
          field(
            (brand) => picked = brand,
            onSubmitted: (text) => submitted = text,
          ),
        );

        await tester.enterText(find.byType(TextField), 'Mobil');
        await tester.pumpAndSettle();
        expect(find.text('Mobil 1'), findsOneWidget);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(submitted, 'Mobil');
        expect(picked, isNull);
        expect(controller.text, 'Mobil');
        expect(find.text('Mobil 1'), findsNothing);
      });

      testWidgets('Arabic-Indic digits match Latin options', (tester) async {
        await tester.pumpWidget(field((_) {}));

        await tester.enterText(find.byType(TextField), 'Mobil ١');
        await tester.pumpAndSettle();
        expect(controller.text, 'Mobil 1');
        expect(
          find.descendant(
            of: find.byType(InkWell),
            matching: find.text('Mobil 1'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('options open below the field, as wide as it', (
        tester,
      ) async {
        await tester.pumpWidget(field((_) {}));

        await tester.enterText(find.byType(TextField), 'Mob');
        await tester.pumpAndSettle();
        final input = tester.getRect(find.byType(TextField));
        final option = tester.getRect(
          find.ancestor(of: find.text('Mobil'), matching: find.byType(InkWell)),
        );
        expect(option.top, greaterThanOrEqualTo(input.bottom));
        expect(option.height, greaterThanOrEqualTo(48));
        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('passes its adornments and helper to the field', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: AppAutocompleteField<String>(
            label: 'الصنف',
            controller: controller,
            optionsBuilder: (_) => const [],
            displayString: (product) => product,
            onSelected: (_) {},
            prefix: const Icon(AppIcons.search),
            suffix: const Icon(AppIcons.close),
            helper: 'متاح: 12 جركن',
          ),
        ),
      ),
    );

    final input = tester.widget<CustomTextInput>(find.byType(CustomTextInput));
    expect(input.helper, 'متاح: 12 جركن');
    expect(find.byIcon(AppIcons.search), findsOneWidget);
    expect(find.byIcon(AppIcons.close), findsOneWidget);
  });
}

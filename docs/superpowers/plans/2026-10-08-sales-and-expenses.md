# Sales and Expenses Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Record sales and the day's expenses: the sales tab (02), the expense sheet (02b), the new-sale
screen (03), the add-item sheet (03b) and the stock-shortage sheet (03c), on six new tables.

**Architecture:** MVVM per `.claude/rules/architecture.md`: View → Cubit → Repository →
LocalDataSource → `AppDatabase`, as Products does. One `SalesLocalDataSource` and one `SalesRepository`
serve four Cubits (`SalesCubit`, `ExpenseCubit`, `SaleLineCubit`, `NewSaleCubit`). A sale is one Drift
transaction; stock changes go through the pure `stockAfter`.

**Tech Stack:** Flutter 3.44.6, Dart 3.12.2, flutter_bloc 9, dartz, get_it, go_router 18, drift 2.35.1,
drift_flutter 0.3.1, equatable, intl, mocktail 1.0.5.

**Spec:** `docs/superpowers/specs/2026-10-08-sales-and-expenses-design.md`

## Global Constraints

- No comments and no doc comments in any file you write (global CLAUDE.md). Leave existing comments alone.
- No redundant type annotations; annotate fields, return types and parameters only.
- Do not raise any package version and add no package.
- Code generation only for `lib/core/database/**`: `dart run build_runner build --delete-conflicting-outputs`; commit the generated `app_database.g.dart`.
- Money is `Money` (integer piasters); prices are entered in whole pounds; stock and litre quantities in millilitres.
- Kit only in features: no raw Material button, field, segmented button, snackbar or sheet (`.claude/rules/widgets.md`).
- Tokens only: `context.colorScheme`/`AppTone`, `TS`, `AppSpacing`, `AppRadii`, `AppIcons`.
- Every user-facing string is in `lib/l10n/arb/app_ar.arb` (with an `@` description) and `app_en.arb`; run `flutter gen-l10n` after editing; the generated `lib/l10n/gen/` is committed. Counts use ICU plurals with `=0`, `=1`, `=2`, `few`, `many`, `other` in Arabic, as `stockJerrycans` does.
- `if (isClosed) return;` before every `emit` that follows an `await` and first thing in a stream listener.
- Every write emits `inProgress` before its result (data-layer spec D7).
- Sales may import `features/products/` (model, `ProductsRepository`, `ProductText`); products never imports sales.
- Run `dart format` on touched files before each commit. Each commit message ends with
  `Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>`.
- Do not copy the repo or build an APK: the disk is nearly full. `flutter analyze` and `flutter test` are the checks.

## Review Focus

1. A second tap on «حفظ الفاتورة» while saving saves one sale, not two — pinned in Task 15.
2. Selling 3 L of a product at «12 جركن · 2.5 لتر سايب» opens one container (11 sealed, 3.5 L loose) and shows no shortage — pinned in Tasks 5 and 15.
3. A save that fails half way leaves no sale, no lines, no payment and unchanged stock — pinned in Task 7.
4. A sale at 23:59:59 belongs to its day and one at 00:00:00 to the next — pinned in Task 7.
5. Typing a customer's name fills their phone; changing the name to someone else clears it unless it was edited — pinned in Task 15.

---

## File map

| File | Responsibility |
|---|---|
| `lib/core/utils/money.dart` | `operator *(int)` |
| `lib/core/utils/app_format.dart` | `time()` |
| `lib/core/utils/digits_input_formatter.dart` | `wholeNumber()` parse helper; grouping while typing (Task 17) |
| `lib/core/error/field_error.dart`, `lib/core/presentation/utils/enum_localization.dart` | `FieldError.tooLarge` |
| `lib/core/widgets/{custom_text_input,custom_numeric_input,quantity_stepper,metric_tile}.dart` | `emphasized`, `framed`, `inlineMoney` |
| `lib/core/widgets/{form_footer,custom_elevated_button,custom_icon_button,app_scaffold}.dart` | `caption`, text tone, outlined tone |
| `lib/app/gallery/gallery_view.dart` | a gallery entry per kit change |
| `lib/core/database/tables/{customers,sales,sale_lines,payments,payment_allocations,expenses}_table.dart` | the six tables |
| `lib/core/database/app_database.dart` (+ `.g.dart`) | lists the seven tables |
| `lib/features/products/model/product.dart` | `StockLevel` and `Product.stock` |
| `lib/features/products/view/widgets/product_text.dart` | `sizedTitle`, `countsBottles`, `stockLine([stock])` |
| `lib/features/sales/model/*.dart` | `Customer`, `LineUnit`, `SaleLine`, `SaleDraft`, `SaleSummary`, `Expense`, `ExpenseDraft`, `stock.dart` |
| `lib/features/sales/data/sales_local_data_source.dart` | Drift queries and the sale transaction |
| `lib/features/sales/data/sales_repository.dart` | `guard`/`guardStream` wrappers |
| `lib/features/sales/sales_di.dart` | `initSales()` |
| `lib/features/sales/view_model/sales_{state,cubit}.dart` | 02's ViewModel |
| `lib/features/sales/view_model/expense_{state,cubit}.dart` | 02b's ViewModel |
| `lib/features/sales/view_model/sale_line_{state,cubit}.dart` | 03b's ViewModel |
| `lib/features/sales/view_model/new_sale_{state,cubit}.dart` | 03's ViewModel |
| `lib/features/sales/view/widgets/sale_text.dart` | badge choice, invoice subtitle, quantity texts |
| `lib/features/sales/view/widgets/{day_navigator,sale_tile,expense_tile}.dart` | Cubit-free pieces of 02 |
| `lib/features/sales/view/widgets/expense_sheet.dart` | 02b |
| `lib/features/sales/view/widgets/{struck_price,deferred_remainder_field,sale_line_card}.dart` | Cubit-free pieces of 03 |
| `lib/features/sales/view/widgets/stock_shortage_sheet.dart` | 03c |
| `lib/features/sales/view/widgets/sale_line_sheet.dart` | 03b |
| `lib/features/sales/view/sales_view.dart` | 02 |
| `lib/features/sales/view/new_sale_view.dart` | 03 |
| `lib/app/routes/{app_routes,app_router}.dart` | the Sales branch's Cubit, `/new-sale` |
| `test/support/sales.dart` | sample models and `MockSalesRepository` |

---

### Task 1: `Money *`, `AppFormat.time`, `FieldError.tooLarge`, `wholeNumber`

**Files:**
- Modify: `lib/core/utils/money.dart`, `lib/core/utils/app_format.dart`, `lib/core/utils/digits_input_formatter.dart`, `lib/core/error/field_error.dart`, `lib/core/presentation/utils/enum_localization.dart`
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`; the generated `lib/l10n/gen/` is committed)
- Test (all four exist; extend them): `test/core/utils/money_test.dart`, `test/core/utils/app_format_test.dart`, `test/core/utils/digits_input_formatter_test.dart`, `test/core/presentation/utils/enum_localization_test.dart`

**Interfaces:**
- Consumes: nothing new.
- Produces: `Money operator *(int factor)`; `static String AppFormat.time(DateTime value, String languageCode)`
  (pattern `h:mm a`: «3:40 م», «11:10 ص» in Arabic, "3:40 PM" in English, Latin digits);
  `enum FieldError { required, invalidNumber, tooLarge }` with `FieldError.tooLarge.localized(l10n)` →
  `l10n.fieldTooLarge`; `static int? DigitsInputFormatter.wholeNumber(String text)`; l10n key `fieldTooLarge`.

`FieldError` is switched on only in `enum_localization.dart` (`grep -rn "FieldError\." lib` finds no other
`switch`), so the new value needs one new arm there and nowhere else.

- [ ] **Step 1: Write the failing tests**

Append to `test/core/utils/money_test.dart`, inside `main()` after `equal amounts are equal and hash alike`:

```dart
  test('multiplies by a whole count', () {
    expect(const Money.pounds(900) * 2, const Money.pounds(1800));
    expect(const Money(50) * 3, const Money(150));
    expect(const Money(95000) * 0, Money.zero);
    expect(const Money(-50) * 2, const Money(-100));
  });
```

Append to `test/core/utils/app_format_test.dart`, inside `main()` after the `dayMonth` test:

```dart
  group('time', () {
    final afternoon = DateTime(2026, 9, 25, 15, 40);
    final morning = DateTime(2026, 9, 25, 11, 10);

    test('Arabic marks ص and م with Latin digits', () {
      expect(AppFormat.time(afternoon, 'ar'), '3:40 م');
      expect(AppFormat.time(morning, 'ar'), '11:10 ص');
    });

    test('English marks AM and PM', () {
      expect(AppFormat.time(afternoon, 'en'), '3:40 PM');
      expect(AppFormat.time(morning, 'en'), '11:10 AM');
    });

    test('midnight and noon read as 12', () {
      expect(AppFormat.time(DateTime(2026, 9, 25), 'ar'), '12:00 ص');
      expect(AppFormat.time(DateTime(2026, 9, 25, 12, 5), 'en'), '12:05 PM');
    });

    test('an unsupported language code falls back to Arabic', () {
      expect(AppFormat.time(afternoon, 'fr'), AppFormat.time(afternoon, 'ar'));
    });
  });
```

Append to `test/core/utils/digits_input_formatter_test.dart`, inside `main()` after `normalizeDigits keeps
everything but digits as typed`:

```dart
  group('wholeNumber', () {
    test('reads a typed whole number with its separators and digits', () {
      expect(DigitsInputFormatter.wholeNumber('1,000'), 1000);
      expect(DigitsInputFormatter.wholeNumber('١٬٥٠٠'), 1500);
      expect(DigitsInputFormatter.wholeNumber(' 1 500 '), 1500);
      expect(DigitsInputFormatter.wholeNumber('0'), 0);
    });

    test('is null for empty or non-whole text', () {
      expect(DigitsInputFormatter.wholeNumber(''), isNull);
      expect(DigitsInputFormatter.wholeNumber('   '), isNull);
      expect(DigitsInputFormatter.wholeNumber('1.5'), isNull);
      expect(DigitsInputFormatter.wholeNumber('12a'), isNull);
      expect(DigitsInputFormatter.wholeNumber('0x10'), isNull);
    });
  });
```

`'0x10'` pins `radix: 10`: a bare `int.tryParse('0x10')` reads hexadecimal and returns 16.

In `test/core/presentation/utils/enum_localization_test.dart`, replace

```dart
    expect(FieldError.invalidNumber.localized(l10n), 'رقم مش صحيح');
  });
```

with

```dart
    expect(FieldError.invalidNumber.localized(l10n), 'رقم مش صحيح');
    expect(FieldError.tooLarge.localized(l10n), 'لازم يكون أقل من الإجمالي');
  });
```

and replace

```dart
    expect(FieldError.invalidNumber.localized(l10n), 'Enter a valid number');
  });
```

with

```dart
    expect(FieldError.invalidNumber.localized(l10n), 'Enter a valid number');
    expect(FieldError.tooLarge.localized(l10n), 'Must be less than the total');
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/core/utils/money_test.dart test/core/utils/app_format_test.dart test/core/utils/digits_input_formatter_test.dart test/core/presentation/utils/enum_localization_test.dart`

Expected: all four files fail to compile, each with an error naming the missing member: the operator `*` on
`Money`, `time`, `wholeNumber` and `tooLarge`.

- [ ] **Step 3: Implement**

`lib/core/utils/money.dart`: replace

```dart
  Money operator -() => Money(-piasters);
```

with

```dart
  Money operator -() => Money(-piasters);

  Money operator *(int factor) => Money(piasters * factor);
```

`lib/core/utils/app_format.dart`: replace

```dart
  static const _dayMonthPattern = 'd MMMM';
```

with

```dart
  static const _dayMonthPattern = 'd MMMM';
  static const _timePattern = 'h:mm a';
```

and replace

```dart
  static String dayMonth(DateTime value, String languageCode) =>
      DateFormat(_dayMonthPattern, _resolve(languageCode)).format(value);
```

with

```dart
  static String dayMonth(DateTime value, String languageCode) =>
      DateFormat(_dayMonthPattern, _resolve(languageCode)).format(value);

  static String time(DateTime value, String languageCode) =>
      DateFormat(_timePattern, _resolve(languageCode)).format(value);
```

intl 0.20.2's `ar` symbols carry `AMPMS: ['ص', 'م']` and no native zero digit, so the pattern alone gives
«3:40 م» with Latin digits.

`lib/core/utils/digits_input_formatter.dart`: replace

```dart
    return buffer.toString();
  }

  String _normalize(String input) {
```

with

```dart
    return buffer.toString();
  }

  static int? wholeNumber(String text) => int.tryParse(
    normalizeDigits(text).replaceAll(_separators, '').trim(),
    radix: 10,
  );

  String _normalize(String input) {
```

`lib/core/error/field_error.dart` becomes:

```dart
enum FieldError { required, invalidNumber, tooLarge }
```

`lib/core/presentation/utils/enum_localization.dart`: replace

```dart
    FieldError.invalidNumber => l10n.fieldInvalidNumber,
  };
```

with

```dart
    FieldError.invalidNumber => l10n.fieldInvalidNumber,
    FieldError.tooLarge => l10n.fieldTooLarge,
  };
```

`lib/l10n/arb/app_ar.arb`: replace

```json
  "@fieldInvalidNumber": { "description": "Error under a numeric field that does not hold a number" },
```

with

```json
  "@fieldInvalidNumber": { "description": "Error under a numeric field that does not hold a number" },
  "fieldTooLarge": "لازم يكون أقل من الإجمالي",
  "@fieldTooLarge": { "description": "Error under the amount paid now on a deferred sale when it is not below the invoice total" },
```

`lib/l10n/arb/app_en.arb`: replace

```json
  "fieldInvalidNumber": "Enter a valid number",
```

with

```json
  "fieldInvalidNumber": "Enter a valid number",
  "fieldTooLarge": "Must be less than the total",
```

Run: `flutter gen-l10n`
Expected: regenerates `lib/l10n/gen/app_localizations.dart`, `app_localizations_ar.dart` and
`app_localizations_en.dart` with `fieldTooLarge`; no warnings.

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/core/utils/money_test.dart test/core/utils/app_format_test.dart test/core/utils/digits_input_formatter_test.dart test/core/presentation/utils/enum_localization_test.dart`
Expected: `+36: All tests passed!`

- [ ] **Step 5: Analyze**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 6: Format and commit**

```bash
dart format lib/core/utils/money.dart lib/core/utils/app_format.dart lib/core/utils/digits_input_formatter.dart lib/core/error/field_error.dart lib/core/presentation/utils/enum_localization.dart test/core/utils/money_test.dart test/core/utils/app_format_test.dart test/core/utils/digits_input_formatter_test.dart test/core/presentation/utils/enum_localization_test.dart
git add lib/core/utils/money.dart lib/core/utils/app_format.dart lib/core/utils/digits_input_formatter.dart lib/core/error/field_error.dart lib/core/presentation/utils/enum_localization.dart lib/l10n test/core/utils test/core/presentation
git commit -m "Add Money times a count, AppFormat.time, FieldError.tooLarge and wholeNumber" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 2: Kit — `emphasized`, `framed`, `inlineMoney`

**Files:**
- Modify: `lib/core/widgets/custom_text_input.dart`, `lib/core/widgets/custom_numeric_input.dart`, `lib/core/widgets/quantity_stepper.dart`, `lib/core/widgets/metric_tile.dart`
- Modify: `lib/app/gallery/gallery_view.dart`, `.claude/rules/widgets.md`
- Test (extend): `test/core/widgets/custom_text_input_test.dart`, `test/core/widgets/custom_numeric_input_test.dart`, `test/core/widgets/quantity_stepper_test.dart`, `test/core/widgets/metric_tile_test.dart`

**Interfaces:**
- Consumes: nothing new.
- Produces:
  - `CustomTextInput({..., bool emphasized = false})` — the value in `TS.bold22` and the content padding
    `EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s14)`; off, it keeps
    `TS.medium14` and the theme's padding.
  - `CustomNumericInput({..., bool emphasized = false})` — passed to `CustomTextInput`.
  - `QuantityStepper({..., bool framed = false})` — a white track with an `outline` border and
    `AppRadii.field` corners, inset `AppSpacing.s4` top and bottom inside the 48 hit height exactly as
    `CustomSegmentedControl` draws its track, so the two line up in 03b's row; it fills its width, the
    buttons sit at its ends and the value is centred, scaling down when the slot is narrow.
  - `MetricTile({..., bool inlineMoney = false})` — `MoneyText`'s inline form at the value's style
    (`TS.bold15`, or `TS.bold22` when `large`).
  - Gallery: a `_expense` controller (`'50'`) and an emphasized «المبلغ» field, a 03b row (segmented control
    beside a framed stepper), and a row of 02's metrics.
  - Every default keeps its current look; the existing tests run unchanged.

- [ ] **Step 1: Write the failing tests**

`test/core/widgets/custom_text_input_test.dart`. Add the import
`import 'package:oil/app/theme/typography_styles.dart';` after `import 'package:oil/app/theme/color_scheme.dart';`.
In the `field` helper, replace

```dart
        ValueChanged<String>? onChanged,
        TextDirection? textDirection,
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
            ),
```

with

```dart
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
```

Then add this test inside the locale `group`, just before `testWidgets('is accessible', ...)`:

```dart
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
```

`test/core/widgets/custom_numeric_input_test.dart`. Add the import
`import 'package:oil/app/theme/typography_styles.dart';` before `import 'package:oil/core/widgets/custom_numeric_input.dart';`.
Replace the helper

```dart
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
```

with

```dart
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
```

and add this test at the end of `main()`, after `shows its suffix`:

```dart
  testWidgets('emphasized reaches the text field', (tester) async {
    await tester.pumpWidget(field(suffix: 'ج.م', emphasized: true));

    final style = tester.widget<EditableText>(find.byType(EditableText)).style;
    expect(style.fontSize, TS.bold22.fontSize);
    expect(style.fontWeight, TS.bold22.fontWeight);
    await expectMeetsGuidelines(tester);
  });
```

`test/core/widgets/quantity_stepper_test.dart`. Add the imports
`import 'package:oil/app/theme/app_colors.dart';`, `import 'package:oil/app/theme/app_icons.dart';` and
`import 'package:oil/app/theme/app_radii.dart';` before `import 'package:oil/core/widgets/quantity_stepper.dart';`.
The hit areas are measured on `IconButton`, which is 48 square; `find.byTooltip` would measure only the 28-square
tile, because Material 3 puts the tooltip inside the padded tap target. Add a second helper after `stepper`: replace

```dart
          locale: locale,
        );
      }

      testWidgets('plus and minus change the value', (tester) async {
```

with

```dart
          locale: locale,
        );
      }

      Widget sized({bool framed = false}) {
        return testApp(
          SizedBox(
            width: 300,
            child: QuantityStepper(
              semanticLabel: 'Castrol GTX',
              value: 2,
              framed: framed,
              onChanged: (_) {},
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('plus and minus change the value', (tester) async {
```

Then add these tests inside the locale `group`, just before `testWidgets('is accessible', ...)`:

```dart
      testWidgets('framed fills its slot with the buttons at the ends', (
        tester,
      ) async {
        await tester.pumpWidget(sized(framed: true));

        final box = tester.getRect(find.byType(QuantityStepper));
        final track = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(QuantityStepper),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        expect(box.width, 300);
        expect(
          tester.getRect(find.widgetWithIcon(IconButton, AppIcons.remove)).left,
          moreOrLessEquals(box.left),
        );
        expect(
          tester.getRect(find.widgetWithIcon(IconButton, AppIcons.add)).right,
          moreOrLessEquals(box.right),
        );
        expect(
          tester.getCenter(find.text('2')).dx,
          moreOrLessEquals(box.center.dx),
        );
        expect(
          track.decoration,
          BoxDecoration(
            color: AppColors.white,
            border: Border.all(color: AppColors.grey400),
            borderRadius: BorderRadius.circular(AppRadii.field),
          ),
        );
        await expectMeetsGuidelines(tester);
      });

      testWidgets('unframed keeps the buttons beside the value', (
        tester,
      ) async {
        await tester.pumpWidget(sized());

        final box = tester.getRect(find.byType(QuantityStepper));
        expect(
          tester.getRect(find.widgetWithIcon(IconButton, AppIcons.add)).right -
              box.left,
          lessThan(150),
        );
      });
```

and append this test inside `main()`, after the `for` loop:

```dart
  testWidgets('a framed value scales down in a narrow slot at 1.3x text', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 110,
          child: QuantityStepper(
            semanticLabel: 'Castrol GTX',
            value: 1000,
            unit: 'لتر',
            framed: true,
            onChanged: (_) {},
          ),
        ),
        textScale: 1.3,
      ),
    );

    expect(tester.takeException(), isNull);
  });
```

`test/core/widgets/metric_tile_test.dart`. Add the import
`import 'package:oil/app/theme/typography_styles.dart';` after `import 'package:oil/app/theme/app_tone.dart';`.
Replace

```dart
  for (final locale in testLocales) {
    group(locale.languageCode, () {
```

with

```dart
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';
    final symbol = arabic ? 'ج.م' : 'EGP';

    group(locale.languageCode, () {
```

and replace

```dart
        expect(find.byType(MoneyText), findsOneWidget);
      });
```

with

```dart
        expect(find.byType(MoneyText), findsOneWidget);
        expect(find.text('12,400'), findsOneWidget);
        expect(find.text(symbol), findsOneWidget);
      });

      testWidgets('inline money is one line at the value size', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 104,
              child: MetricTile(
                label: 'إجمالي اليوم',
                money: Money.pounds(6675),
                inlineMoney: true,
              ),
            ),
            locale: locale,
          ),
        );

        final amount = tester.widget<Text>(find.text('6,675 $symbol'));
        expect(amount.style!.fontSize, TS.bold15.fontSize);
        expect(amount.style!.fontWeight, TS.bold15.fontWeight);
        expect(
          find.bySemanticsLabel(arabic ? '6,675 جنيه' : '6,675 pounds'),
          findsOneWidget,
        );
        await expectMeetsGuidelines(tester);
      });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/core/widgets/custom_text_input_test.dart test/core/widgets/custom_numeric_input_test.dart test/core/widgets/quantity_stepper_test.dart test/core/widgets/metric_tile_test.dart`
Expected: all four files fail to compile — "No named parameter with the name 'emphasized'" (text and
numeric input), "No named parameter with the name 'framed'" and "No named parameter with the name
'inlineMoney'".

- [ ] **Step 3: Implement**

`lib/core/widgets/custom_text_input.dart`: replace

```dart
  final TextDirection? textDirection;

  const CustomTextInput({
```

with

```dart
  final TextDirection? textDirection;
  final bool emphasized;

  const CustomTextInput({
```

replace

```dart
    this.textDirection,
  });
```

with

```dart
    this.textDirection,
    this.emphasized = false,
  });
```

and replace

```dart
            style: TS.medium14.copyWith(color: scheme.onSurface),
            decoration: InputDecoration(
              hintText: hint,
              helperText: helper,
              errorText: errorText,
```

with

```dart
            style: (emphasized ? TS.bold22 : TS.medium14).copyWith(
              color: scheme.onSurface,
            ),
            decoration: InputDecoration(
              hintText: hint,
              helperText: helper,
              errorText: errorText,
              contentPadding: emphasized
                  ? const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.s12,
                      vertical: AppSpacing.s14,
                    )
                  : null,
```

A null `contentPadding` keeps the theme's `s12`/`s12`, so a plain field is unchanged. 02b's amount and 03b's
price are drawn about a sixth taller than the fields beside them; 22 bold over `s14` gives a 58-high field
against the plain 48.

`lib/core/widgets/custom_numeric_input.dart` becomes (the `inputFormatters` line is untouched; Task 17 edits it):

```dart
import 'package:flutter/material.dart';

import '../utils/digits_input_formatter.dart';
import 'custom_text_input.dart';

class CustomNumericInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool isRequired;
  final bool isOptional;
  final String? hint;
  final String? helper;
  final String? errorText;
  final String? Function(String?)? validator;
  final bool allowDecimal;
  final String? prefix;
  final String? suffix;
  final Widget? suffixIcon;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final bool emphasized;

  const CustomNumericInput({
    super.key,
    required this.label,
    required this.controller,
    this.isRequired = false,
    this.isOptional = false,
    this.hint,
    this.helper,
    this.errorText,
    this.validator,
    this.allowDecimal = true,
    this.prefix,
    this.suffix,
    this.suffixIcon,
    this.enabled = true,
    this.onChanged,
    this.textInputAction,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final start = prefix;
    final end = suffix;
    return CustomTextInput(
      label: label,
      controller: controller,
      isRequired: isRequired,
      isOptional: isOptional,
      hint: hint,
      helper: helper,
      errorText: errorText,
      validator: validator,
      enabled: enabled,
      onChanged: onChanged,
      textInputAction: textInputAction,
      textDirection: TextDirection.ltr,
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      inputFormatters: [DigitsInputFormatter(decimal: allowDecimal)],
      prefix: start == null ? null : Text(start),
      suffix: suffixIcon ?? (end == null ? null : Text(end)),
      emphasized: emphasized,
    );
  }
}
```

`lib/core/widgets/quantity_stepper.dart` becomes:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import '../utils/app_format.dart';
import 'custom_icon_button.dart';

class QuantityStepper extends StatelessWidget {
  final String semanticLabel;
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int? max;
  final String? unit;
  final bool framed;

  const QuantityStepper({
    super.key,
    required this.semanticLabel,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max,
    this.unit,
    this.framed = false,
  });

  String _label(int amount) {
    final number = AppFormat.decimal(amount);
    return unit == null ? number : '$number $unit';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final upper = max;
    final canDecrease = value > min;
    final canIncrease = upper == null || value < upper;
    void decrease() => onChanged(value - 1);
    void increase() => onChanged(value + 1);
    final label = _label(value);
    final text = ExcludeSemantics(
      child: Text(label, style: TS.semi14.copyWith(color: scheme.onSurface)),
    );
    final row = Row(
      mainAxisSize: framed ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: framed
          ? MainAxisAlignment.spaceBetween
          : MainAxisAlignment.start,
      textDirection: TextDirection.ltr,
      children: [
        CustomIconButton(
          icon: AppIcons.remove,
          tooltip: context.l10n.decrease,
          size: 28,
          onTap: canDecrease ? decrease : null,
        ),
        if (framed)
          Flexible(
            child: FittedBox(fit: BoxFit.scaleDown, child: text),
          )
        else
          text,
        CustomIconButton(
          icon: AppIcons.add,
          tooltip: context.l10n.increase,
          size: 28,
          onTap: canIncrease ? increase : null,
        ),
      ],
    );
    return Semantics(
      container: true,
      label: semanticLabel,
      value: label,
      increasedValue: canIncrease ? _label(value + 1) : null,
      decreasedValue: canDecrease ? _label(value - 1) : null,
      onIncrease: canIncrease ? increase : null,
      onDecrease: canDecrease ? decrease : null,
      child: framed
          ? Stack(
              children: [
                PositionedDirectional(
                  top: AppSpacing.s4,
                  bottom: AppSpacing.s4,
                  start: 0,
                  end: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      border: Border.all(color: scheme.outline),
                      borderRadius: BorderRadius.circular(AppRadii.field),
                    ),
                  ),
                ),
                row,
              ],
            )
          : row,
    );
  }
}
```

The unframed stepper builds the same `Row` it did before. `Flexible` is only used when framed: a framed
stepper always sits in a bounded slot, while the unframed one may sit unbounded (a row's trailing slot),
where a flex child would throw.

`lib/core/widgets/metric_tile.dart`: replace

```dart
  final bool large;

  const MetricTile({
```

with

```dart
  final bool large;
  final bool inlineMoney;

  const MetricTile({
```

replace

```dart
    this.large = false,
  }) : assert((value == null) != (money == null)),
```

with

```dart
    this.large = false,
    this.inlineMoney = false,
  }) : assert((value == null) != (money == null)),
```

and replace

```dart
    final amount = money;
    final valueWidget = amount != null
        ? MoneyText(
            amount,
            size: large ? MoneySize.md : MoneySize.sm,
            tone: tone,
          )
        : Text(
            value!,
            style: (large ? TS.bold22 : TS.bold15).copyWith(color: valueColor),
          );
```

with

```dart
    final amount = money;
    final valueStyle = large ? TS.bold22 : TS.bold15;
    final valueWidget = amount != null
        ? MoneyText(
            amount,
            size: large ? MoneySize.md : MoneySize.sm,
            tone: tone,
            inlineStyle: inlineMoney ? valueStyle : null,
          )
        : Text(value!, style: valueStyle.copyWith(color: valueColor));
```

The inline amount keeps `MoneyText`'s colour (the tone's `color`, else `onSurface`), its one spoken label,
and the existing `FittedBox` scale-down.

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/core/widgets/custom_text_input_test.dart test/core/widgets/custom_numeric_input_test.dart test/core/widgets/quantity_stepper_test.dart test/core/widgets/metric_tile_test.dart`
Expected: `+52: All tests passed!`

- [ ] **Step 5: Gallery and catalogue**

`lib/app/gallery/gallery_view.dart`. Replace

```dart
  final _price = TextEditingController(text: '950');
```

with

```dart
  final _price = TextEditingController(text: '950');
  final _expense = TextEditingController(text: '50');
```

replace

```dart
    _price.dispose();
```

with

```dart
    _price.dispose();
    _expense.dispose();
```

In "Metric tiles", replace

```dart
                  Expanded(
                    child: MetricTile(
                      label: 'بعد البيع',
                      value: 'سالب 2 لتر',
                      tone: AppTone.danger,
                      style: MetricTileStyle.tinted,
                    ),
                  ),
                ],
              ),
            ],
          ),
```

with

```dart
                  Expanded(
                    child: MetricTile(
                      label: 'بعد البيع',
                      value: 'سالب 2 لتر',
                      tone: AppTone.danger,
                      style: MetricTileStyle.tinted,
                    ),
                  ),
                ],
              ),
              Row(
                spacing: AppSpacing.s8,
                children: [
                  Expanded(
                    child: MetricTile(
                      label: 'إجمالي اليوم',
                      money: Money.pounds(6675),
                      inlineMoney: true,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'مصروفات',
                      money: Money.pounds(150),
                      tone: AppTone.danger,
                      inlineMoney: true,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'آجل',
                      value: 'فاتورتين',
                      tone: AppTone.warning,
                    ),
                  ),
                ],
              ),
            ],
          ),
```

(the section is a `const _Section`, and every new child is const.) In "Inputs", replace

```dart
                suffix: l10n.currencySymbol,
                helper: 'افتراضي',
              ),
```

with

```dart
                suffix: l10n.currencySymbol,
                helper: 'افتراضي',
              ),
              CustomNumericInput(
                label: 'المبلغ',
                controller: _expense,
                isRequired: true,
                allowDecimal: false,
                emphasized: true,
                suffix: l10n.currencySymbol,
              ),
```

and replace

```dart
                    onChanged: (value) => setState(() => _quantity = value),
                  ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Feedback',
```

with

```dart
                    onChanged: (value) => setState(() => _quantity = value),
                  ),
                ],
              ),
              Row(
                spacing: AppSpacing.s10,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.s4,
                      children: [
                        const FieldLabel(label: 'نوع البيع'),
                        CustomSegmentedControl(
                          selected: _unit,
                          segments: const [('whole', 'جركن'), ('liter', 'لتر')],
                          onSegmentChanged: (value) =>
                              setState(() => _unit = value),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.s4,
                      children: [
                        const FieldLabel(label: 'الكمية'),
                        QuantityStepper(
                          semanticLabel: 'Mobil Super 5W-30',
                          value: _quantity,
                          min: 1,
                          framed: true,
                          onChanged: (value) =>
                              setState(() => _quantity = value),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Feedback',
```

`.claude/rules/widgets.md`. Replace

```markdown
- **CustomTextInput** — a forced `textDirection` still aligns to the page's start (`label, controller, isRequired, isOptional, hint, helper, errorText, validator, keyboardType, prefix, suffix, textDirection, onChanged, onSubmitted, focusNode, textInputAction`)
- **CustomNumericInput** — normalises Arabic-Indic digits; a comma groups thousands, never a decimal point; the number lays out left-to-right, aligned to the start (`label, controller, allowDecimal, prefix, suffix, suffixIcon, …`)
```

with

```markdown
- **CustomTextInput** — a forced `textDirection` still aligns to the page's start; `emphasized` draws the value large and bold in a taller field (`label, controller, isRequired, isOptional, hint, helper, errorText, validator, keyboardType, prefix, suffix, textDirection, onChanged, onSubmitted, focusNode, textInputAction, emphasized`)
- **CustomNumericInput** — normalises Arabic-Indic digits; a comma groups thousands, never a decimal point; the number lays out left-to-right, aligned to the start (`label, controller, allowDecimal, prefix, suffix, suffixIcon, emphasized, …`)
```

replace

```markdown
- **QuantityStepper** — buttons always left-to-right, the value in the page direction; `semanticLabel` names the line it changes (`semanticLabel, value, onChanged, min, max, unit`)
```

with

```markdown
- **QuantityStepper** — buttons always left-to-right, the value in the page direction; `semanticLabel` names the line it changes; `framed` draws a field-shaped track as tall as `CustomSegmentedControl`'s that fills its slot, the buttons at its ends (`semanticLabel, value, onChanged, min, max, unit, framed`)
```

and replace

```markdown
- **MetricTile** (`label, value | money, icon, caption, tone, style: bordered|filled|tinted, large`)
```

with

```markdown
- **MetricTile** — `inlineMoney` draws the amount and its symbol as one line at the value's size (`label, value | money, icon, caption, tone, style: bordered|filled|tinted, large, inlineMoney`)
```

- [ ] **Step 6: Verify**

Run: `flutter analyze && flutter test test/core/widgets test/app/gallery`
Expected: `No issues found!`; all tests pass, the gallery at 320 wide and 1.3× text in both languages included.

- [ ] **Step 7: Format and commit**

```bash
dart format lib/core/widgets/custom_text_input.dart lib/core/widgets/custom_numeric_input.dart lib/core/widgets/quantity_stepper.dart lib/core/widgets/metric_tile.dart lib/app/gallery/gallery_view.dart test/core/widgets/custom_text_input_test.dart test/core/widgets/custom_numeric_input_test.dart test/core/widgets/quantity_stepper_test.dart test/core/widgets/metric_tile_test.dart
git add lib/core/widgets lib/app/gallery .claude/rules/widgets.md test/core/widgets
git commit -m "Add emphasized fields, a framed stepper and inline metric money" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 3: Kit — `FormFooter.caption`, text-button tone, outlined icon tone

**Files:**
- Modify: `lib/core/widgets/form_footer.dart`, `lib/core/widgets/custom_elevated_button.dart`, `lib/core/widgets/custom_icon_button.dart`
- Modify: `lib/app/gallery/gallery_view.dart` (on top of Task 2), `.claude/rules/widgets.md`
- Unchanged: `lib/core/widgets/app_scaffold.dart` — see below
- Test (extend): `test/core/widgets/form_footer_test.dart`, `test/core/widgets/custom_elevated_button_test.dart`, `test/core/widgets/custom_icon_button_test.dart`, `test/core/widgets/app_scaffold_test.dart`

**Interfaces:**
- Consumes: Task 2's gallery.
- Produces:
  - `FormFooter({..., Widget? caption})` — the caption sits `AppSpacing.s4` above the primary button,
    aligned with the button's end edge (03 draws «وفّر 100 ج.م» flush with the button's outer edge), and
    shares the button's 65% cap beside a `leading` summary. The caller styles the caption. With a
    secondary, the pair's row aligns to the bottom so both buttons stay level.
  - `CustomElevatedButton`: `ButtonVariant.text` with a `tone` draws its label and icon in
    `tone.colors.color`; without one it keeps the theme's `blue700`. `ghost` still ignores `tone`.
  - `CustomIconButton({..., AppTone? tone})` — defaults to null. soft and filled use `tone ?? AppTone.info`,
    exactly as before; neutral and plain never read it; outlined draws its icon in
    `tone?.colors.color ?? scheme.onSurface`, its border and fill unchanged.

No caller passes `tone:` to `CustomIconButton` today (`grep -rn "CustomIconButton(" lib`: `quantity_stepper.dart` ×2
soft, `app_bottom_sheet.dart` plain, `app_scaffold.dart` outlined, and `gallery_view.dart`, none with a tone), so every
one of them renders as before. `app_scaffold.dart`'s back button is outlined with no tone, so it keeps
`onSurface` and needs no edit; Step 1 pins its look.

- [ ] **Step 1: Write the failing tests**

`test/core/widgets/form_footer_test.dart`. Add the import `import 'package:oil/core/widgets/custom_elevated_button.dart';`
before `import 'package:oil/core/widgets/form_footer.dart';`. Add this test inside the locale `group`, after
`a leading summary sits at the start`:

```dart
      testWidgets('a caption sits above the primary, aligned with its end', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 390,
              child: FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ الفاتورة',
                leading: const Text('3,090'),
                caption: const Text('وفّر 100'),
              ),
            ),
            locale: locale,
          ),
        );

        final caption = tester.getRect(find.text('وفّر 100'));
        final button = tester.getRect(find.byType(CustomElevatedButton));
        expect(caption.bottom, lessThanOrEqualTo(button.top));
        expect(
          arabic ? caption.left : caption.right,
          moreOrLessEquals(arabic ? button.left : button.right),
        );
        await expectMeetsGuidelines(tester);
      });
```

In `a wide summary scales down at 320 wide and 1.3x text`, replace

```dart
            primaryLabel: 'حفظ وإصدار الفاتورة',
            leading: const MoneyText(Money.pounds(1234567), size: MoneySize.lg),
          ),
```

with

```dart
            primaryLabel: 'حفظ وإصدار الفاتورة',
            leading: const MoneyText(Money.pounds(1234567), size: MoneySize.lg),
            caption: const Text('وفّر 100 ج.م'),
          ),
```

`test/core/widgets/custom_elevated_button_test.dart`. Append inside `main()`, after `a success tone recolours a
tonal button`:

```dart
  testWidgets('a tone recolours a text button and leaves ghost alone', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        Column(
          children: [
            CustomElevatedButton(
              variant: ButtonVariant.text,
              tone: AppTone.neutral,
              icon: AppIcons.close,
              onPressed: () {},
              child: const Text('إلغاء'),
            ),
            CustomElevatedButton(
              variant: ButtonVariant.text,
              onPressed: () {},
              child: const Text('إضافة صنف'),
            ),
            CustomElevatedButton(
              variant: ButtonVariant.ghost,
              tone: AppTone.danger,
              onPressed: () {},
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    Color? colorOf(Finder finder) => tester
        .widget<RichText>(
          find.descendant(of: finder, matching: find.byType(RichText)),
        )
        .text
        .style!
        .color;
    expect(colorOf(find.text('إلغاء')), AppColors.grey500);
    expect(colorOf(find.byIcon(AppIcons.close)), AppColors.grey500);
    expect(colorOf(find.text('إضافة صنف')), AppColors.blue700);
    expect(colorOf(find.text('حذف')), AppColors.grey950);
  });
```

`test/core/widgets/custom_icon_button_test.dart`. Add the import `import 'package:oil/app/theme/app_tone.dart';` after
`import 'package:oil/app/theme/app_icons.dart';`. Add a helper after `_surface`:

```dart
Color? _glyphColor(WidgetTester tester) => tester
    .widget<RichText>(
      find.descendant(of: find.byType(Icon), matching: find.byType(RichText)),
    )
    .text
    .style!
    .color;
```

In the disabled-tile loop, replace

```dart
        final glyph = tester.widget<RichText>(
          find.descendant(
            of: find.byType(Icon),
            matching: find.byType(RichText),
          ),
        );
        expect(glyph.text.style!.color, AppColors.grey400);
```

with

```dart
        expect(_glyphColor(tester), AppColors.grey400);
```

and append inside `main()`, after the loop:

```dart
  testWidgets('an outlined tone colours the icon and keeps the white tile', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        CustomIconButton(
          icon: AppIcons.edit,
          tooltip: 'تعديل',
          style: CustomIconButtonStyle.outlined,
          tone: AppTone.info,
          onTap: () {},
        ),
      ),
    );

    expect(_glyphColor(tester), AppColors.blue700);
    expect(tester.widget<Material>(_surface()).color, AppColors.white);
  });

  testWidgets('an untoned outlined icon stays dark', (tester) async {
    await tester.pumpWidget(
      testApp(
        CustomIconButton(
          icon: AppIcons.edit,
          tooltip: 'تعديل',
          style: CustomIconButtonStyle.outlined,
          onTap: () {},
        ),
      ),
    );

    expect(_glyphColor(tester), AppColors.grey950);
  });
```

`test/core/widgets/app_scaffold_test.dart`. Add the imports `import 'package:oil/app/theme/app_colors.dart';` and
`import 'package:oil/app/theme/app_icons.dart';` before `import 'package:oil/core/widgets/app_scaffold.dart';`, and
append inside `main()`, after the `for` loop:

```dart
  testWidgets('the back button keeps its dark arrow on a white outlined tile', (
    tester,
  ) async {
    await tester.pumpWidget(
      launcherApp(
        (context) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                const AppScaffold(title: 'بيع جديد', body: SizedBox()),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    final tile = tester.widget<Material>(
      find
          .descendant(
            of: find.widgetWithIcon(IconButton, AppIcons.back),
            matching: find.byType(Material),
          )
          .first,
    );
    final glyph = tester.widget<RichText>(
      find.descendant(
        of: find.byIcon(AppIcons.back),
        matching: find.byType(RichText),
      ),
    );
    expect(glyph.text.style!.color, AppColors.grey950);
    expect(tile.color, AppColors.white);
    expect((tile.shape! as OutlinedBorder).side.color, AppColors.grey400);
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/core/widgets/form_footer_test.dart test/core/widgets/custom_elevated_button_test.dart test/core/widgets/custom_icon_button_test.dart test/core/widgets/app_scaffold_test.dart`

Expected:
- `form_footer_test.dart` fails to compile: "No named parameter with the name 'caption'".
- `a tone recolours a text button and leaves ghost alone` fails on its first expectation: the toned text
  button is still `blue700`, not `grey500`.
- `an outlined tone colours the icon and keeps the white tile` fails: the glyph is `grey950`, not `blue700`.
- `an untoned outlined icon stays dark` and `the back button keeps its dark arrow on a white outlined tile`
  already pass; they pin today's look through the change.

- [ ] **Step 3: Implement**

`lib/core/widgets/form_footer.dart` becomes (the leading `Align` is unchanged; Task 16 adds `heightFactor: 1` to it):

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import 'custom_elevated_button.dart';

class FormFooter extends StatelessWidget {
  final VoidCallback? onPrimary;
  final String primaryLabel;
  final IconData? primaryIcon;
  final VoidCallback? onSecondary;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final Widget? leading;
  final Widget? caption;
  final bool isLoading;
  final bool decorated;

  const FormFooter({
    super.key,
    required this.onPrimary,
    required this.primaryLabel,
    this.primaryIcon,
    this.onSecondary,
    this.secondaryLabel,
    this.secondaryIcon,
    this.leading,
    this.caption,
    this.isLoading = false,
    this.decorated = true,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = secondaryLabel;
    final note = caption;
    final button = CustomElevatedButton(
      onPressed: onPrimary,
      icon: primaryIcon,
      size: ButtonSize.xl,
      isLoading: isLoading,
      width: leading == null ? double.infinity : null,
      child: Text(primaryLabel),
    );
    final primary = note == null
        ? button
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: AppSpacing.s4,
            children: [note, button],
          );
    final Widget content;
    if (leading != null) {
      content = LayoutBuilder(
        builder: (context, constraints) => Row(
          spacing: AppSpacing.s10,
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(fit: BoxFit.scaleDown, child: leading),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.65,
              ),
              child: primary,
            ),
          ],
        ),
      );
    } else if (secondary != null) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSpacing.s10,
        children: [
          Expanded(child: primary),
          Expanded(
            child: CustomElevatedButton(
              variant: ButtonVariant.ghost,
              size: ButtonSize.xl,
              icon: secondaryIcon,
              width: double.infinity,
              onPressed: isLoading ? null : onSecondary,
              child: Text(secondary),
            ),
          ),
        ],
      );
    } else {
      content = primary;
    }
    if (!decorated) return content;
    final scheme = context.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          child: content,
        ),
      ),
    );
  }
}
```

Without a caption, `primary` is the same button as before. The pair's `CrossAxisAlignment.end` changes nothing
while both children are 48-high buttons; it only keeps them level when a caption sits over the primary.

`lib/core/widgets/custom_elevated_button.dart`: replace

```dart
      ButtonVariant.ghost || ButtonVariant.text => base,
```

with

```dart
      ButtonVariant.ghost => base,
      ButtonVariant.text => base.merge(
        TextButton.styleFrom(foregroundColor: colors.color),
      ),
```

`ButtonStyleButton` takes the icon colour from the widget's `foregroundColor` before the theme's, so the icon
follows the label. A disabled toned text button falls through to the theme's disabled colour, as filled and
tonal do.

`lib/core/widgets/custom_icon_button.dart` becomes:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';

enum CustomIconButtonStyle { soft, filled, neutral, outlined, plain }

class CustomIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final CustomIconButtonStyle style;
  final AppTone? tone;
  final double size;

  const CustomIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.style = CustomIconButtonStyle.soft,
    this.tone,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = (tone ?? AppTone.info).colors;
    final background = switch (style) {
      CustomIconButtonStyle.soft => colors.container,
      CustomIconButtonStyle.filled => colors.solid,
      CustomIconButtonStyle.neutral => scheme.surface,
      CustomIconButtonStyle.outlined => scheme.surfaceContainer,
      CustomIconButtonStyle.plain => Colors.transparent,
    };
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        padding: EdgeInsets.zero,
        iconSize: size < 32
            ? 16
            : style == CustomIconButtonStyle.outlined
            ? 20
            : 18,
        backgroundColor: background,
        disabledBackgroundColor: style == CustomIconButtonStyle.filled
            ? scheme.surface
            : background,
        foregroundColor: switch (style) {
          CustomIconButtonStyle.soft => colors.onContainer,
          CustomIconButtonStyle.filled => colors.onSolid,
          CustomIconButtonStyle.neutral => scheme.onSurface,
          CustomIconButtonStyle.outlined =>
            tone?.colors.color ?? scheme.onSurface,
          CustomIconButtonStyle.plain => scheme.onSurfaceVariant,
        },
        disabledForegroundColor: scheme.outline,
        side: style == CustomIconButtonStyle.outlined
            ? BorderSide(color: scheme.outline)
            : null,
      ),
    );
  }
}
```

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/core/widgets/form_footer_test.dart test/core/widgets/custom_elevated_button_test.dart test/core/widgets/custom_icon_button_test.dart test/core/widgets/app_scaffold_test.dart`
Expected: `+41: All tests passed!`

- [ ] **Step 5: Gallery and catalogue**

`lib/app/gallery/gallery_view.dart`, on top of Task 2. In "Buttons", replace

```dart
                    child: const Text('loading'),
                  ),
```

with

```dart
                    child: const Text('loading'),
                  ),
                  CustomElevatedButton(
                    variant: ButtonVariant.text,
                    tone: AppTone.neutral,
                    onPressed: () {},
                    child: const Text('إلغاء'),
                  ),
```

In "Icon buttons", replace

```dart
                    tooltip: 'disabled',
                    style: CustomIconButtonStyle.neutral,
                    onTap: null,
                  ),
```

with

```dart
                    tooltip: 'disabled',
                    style: CustomIconButtonStyle.neutral,
                    onTap: null,
                  ),
                  CustomIconButton(
                    icon: AppIcons.edit,
                    tooltip: 'تعديل',
                    style: CustomIconButtonStyle.outlined,
                    tone: AppTone.info,
                    onTap: () {},
                  ),
```

In "Footer", replace

```dart
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ المنتج',
                isLoading: true,
              ),
```

with

```dart
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ الفاتورة',
                primaryIcon: AppIcons.sales,
                leading: const MoneyText(
                  Money.pounds(3090),
                  size: MoneySize.lg,
                ),
                caption: Text(
                  'وفّر 100 ج.م',
                  style: TS.semi12.copyWith(color: AppTone.success.colors.color),
                ),
              ),
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ المنتج',
                isLoading: true,
              ),
```

`.claude/rules/widgets.md`. Replace

```markdown
- **FormFooter** — sticky bottom bar, primary first; beside a `leading` summary the primary is capped at 65% of the width (`onPrimary, primaryLabel, primaryIcon, onSecondary, secondaryLabel, secondaryIcon, leading, isLoading, decorated`)
```

with

```markdown
- **FormFooter** — sticky bottom bar, primary first; beside a `leading` summary the primary is capped at 65% of the width; a `caption` the caller styles sits just above the primary, aligned with its end (`onPrimary, primaryLabel, primaryIcon, onSecondary, secondaryLabel, secondaryIcon, leading, caption, isLoading, decorated`)
```

and replace

```markdown
- **CustomElevatedButton** — every text button (`onPressed, child, icon, variant: filled|tonal|ghost|text, size: compact 36|regular 40|xl 48, tone, width, isLoading`)
- **CustomIconButton** — every icon-only button, tooltip required (`icon, onTap, tooltip, style: soft|filled|neutral|outlined|plain, tone, size`)
```

with

```markdown
- **CustomElevatedButton** — every text button; `tone` recolours filled, tonal and text, never ghost (`onPressed, child, icon, variant: filled|tonal|ghost|text, size: compact 36|regular 40|xl 48, tone, width, isLoading`)
- **CustomIconButton** — every icon-only button, tooltip required; `tone` colours soft and filled (info when unset), and outlined draws its icon in the tone's colour only when one is given, so the app bar's back button stays dark (`icon, onTap, tooltip, style: soft|filled|neutral|outlined|plain, tone, size`)
```

- [ ] **Step 6: Verify**

Run: `flutter analyze && flutter test test/core test/app`
Expected: `No issues found!`; all tests pass, the gallery at 320 wide and 1.3× text in both languages included.

- [ ] **Step 7: Format and commit**

```bash
dart format lib/core/widgets/form_footer.dart lib/core/widgets/custom_elevated_button.dart lib/core/widgets/custom_icon_button.dart lib/app/gallery/gallery_view.dart test/core/widgets/form_footer_test.dart test/core/widgets/custom_elevated_button_test.dart test/core/widgets/custom_icon_button_test.dart test/core/widgets/app_scaffold_test.dart
git add lib/core/widgets lib/app/gallery .claude/rules/widgets.md test/core/widgets
git commit -m "Add a footer caption, toned text buttons and toned outlined icons" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 4: The six tables

**Files:**
- Create: `lib/core/database/tables/customers_table.dart`, `sales_table.dart`, `sale_lines_table.dart`, `payments_table.dart`, `payment_allocations_table.dart`, `expenses_table.dart`
- Modify: `lib/core/database/app_database.dart`
- Generate and commit: `lib/core/database/app_database.g.dart`
- Test: `test/core/database/app_database_test.dart`

**Interfaces:**
- Consumes: `Products` (`lib/core/database/tables/products_table.dart`); `AppDatabase([QueryExecutor? executor])`,
  whose `beforeOpen` turns on `PRAGMA foreign_keys`.
- Produces:
  - getters `db.customers`, `db.sales`, `db.saleLines`, `db.payments`, `db.paymentAllocations`, `db.expenses`;
  - rows `CustomerRow(id, name, phone?)`, `SaleRow(id, customerId, createdAt, total, isDebt, plate?)`,
    `SaleLineRow(id, saleId, productId, unit, qty, listPrice, unitPrice, costSnapshot)`,
    `PaymentRow(id, customerId, amount, createdAt, source)`, `PaymentAllocationRow(id, paymentId, saleId, amount)`,
    `ExpenseRow(id, spentAt, amount, title?)`;
  - `CustomersCompanion.insert({required String name, Value<String?> phone})`,
    `SalesCompanion.insert({required int customerId, required DateTime createdAt, required int total, required bool isDebt, Value<String?> plate})`,
    `SaleLinesCompanion.insert({required int saleId, required int productId, required String unit, required int qty, required int listPrice, required int unitPrice, required int costSnapshot})`,
    `PaymentsCompanion.insert({required int customerId, required int amount, required DateTime createdAt, required String source})`,
    `PaymentAllocationsCompanion.insert({required int paymentId, required int saleId, required int amount})`,
    `ExpensesCompanion.insert({required DateTime spentAt, required int amount, Value<String?> title})`;
    each also takes `Value<int> id`, and each companion has the usual all-`Value` constructor for updates;
  - `total`, `listPrice`, `unitPrice`, `costSnapshot` and `amount` hold piasters; `qty` is a count or millilitres;
    `unit` is `LineUnit.name` (`'whole'`, `'liter'`) and `source` is `'sale'` or `'collection'`; `createdAt` and
    `spentAt` use Drift's default `DateTime` storage, whole Unix seconds.

How the constraints are written (checked in `drift-2.35.1` and `drift_dev-2.35.1`):

- A column CHECK is `customConstraint('NOT NULL CHECK (...)')`, as `products_table.dart` does. A custom
  constraint replaces every constraint Drift would write for the column, `NOT NULL` included, so each string
  starts with it. No CHECKed column also needs `references()`, and that matters: drift_dev warns that a column
  with both drift-defined constraints and a `customConstraint()` keeps only the custom one
  (`lib/src/analysis/resolver/dart/column.dart`), which would drop the foreign key.
- `check()` is not used. Its condition names the column being declared (`get qty => integer().check(qty…)`),
  which trips `recursive_getters` from `flutter_lints`; Drift's own tests silence that with an `// ignore:`
  comment (`drift-2.35.1/test/generated/todos.dart`), and this repo writes no comments.
- The plate rule spans two columns, so it is a table constraint: `customConstraints` returning a list literal
  of string literals with `=>`, which drift_dev requires (`lib/src/analysis/resolver/dart/table.dart`).
  `is_debt` is Drift's `boolean()`, stored as `0`/`1`, so `is_debt = 0` reads as "cash".
- Foreign keys are `references(Table, #id)`.

- [ ] **Step 1: Write the failing tests** — `test/core/database/app_database_test.dart` becomes

```dart
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';

final _rejected = throwsA(isA<SqliteException>());

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> customer() => db
      .into(db.customers)
      .insert(CustomersCompanion.insert(name: 'محمد فتحي'));

  Future<int> product() => db
      .into(db.products)
      .insert(
        ProductsCompanion.insert(
          brand: 'Mobil',
          grade: '5W-30',
          sizeMl: 4000,
          saleMode: 'both',
          cost: 82000,
          sealedQty: 12,
          looseMl: 2500,
          minSealed: 3,
        ),
      );

  Future<int> sale(int customerId, {bool isDebt = false, String? plate}) => db
      .into(db.sales)
      .insert(
        SalesCompanion.insert(
          customerId: customerId,
          createdAt: DateTime(2026, 9, 25, 15, 40),
          total: 309000,
          isDebt: isDebt,
          plate: Value(plate),
        ),
      );

  Future<int> line(
    int saleId,
    int productId, {
    String unit = 'whole',
    int qty = 2,
    int unitPrice = 90000,
  }) => db
      .into(db.saleLines)
      .insert(
        SaleLinesCompanion.insert(
          saleId: saleId,
          productId: productId,
          unit: unit,
          qty: qty,
          listPrice: 95000,
          unitPrice: unitPrice,
          costSnapshot: 82000,
        ),
      );

  Future<int> payment(
    int customerId, {
    int amount = 100000,
    String source = 'sale',
  }) => db
      .into(db.payments)
      .insert(
        PaymentsCompanion.insert(
          customerId: customerId,
          amount: amount,
          createdAt: DateTime(2026, 9, 25, 15, 40),
          source: source,
        ),
      );

  Future<int> allocation(int paymentId, int saleId, {int amount = 100000}) => db
      .into(db.paymentAllocations)
      .insert(
        PaymentAllocationsCompanion.insert(
          paymentId: paymentId,
          saleId: saleId,
          amount: amount,
        ),
      );

  Future<int> expense({int amount = 5000}) => db
      .into(db.expenses)
      .insert(
        ExpensesCompanion.insert(
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: amount,
        ),
      );

  test('foreign keys are enforced', () async {
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();

    expect(row.read<int>('foreign_keys'), 1);
  });

  test('a sale mode outside whole, liter and both is rejected', () async {
    await expectLater(
      db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              brand: 'Mobil',
              grade: '5W-30',
              sizeMl: 4000,
              saleMode: 'crate',
              cost: 82000,
              sealedQty: 10,
              looseMl: 0,
              minSealed: 3,
            ),
          ),
      _rejected,
    );
  });

  test('every new table takes a valid row', () async {
    final customerId = await customer();
    final productId = await product();
    final cashId = await sale(customerId);
    final debtId = await sale(customerId, isDebt: true, plate: 'ن ص ق 7310');
    await line(cashId, productId);
    await line(debtId, productId, unit: 'liter', qty: 6000, unitPrice: 21500);
    final paymentId = await payment(customerId);
    await payment(customerId, source: 'collection');
    await allocation(paymentId, debtId);
    await expense();

    expect([
      for (final row in await db.select(db.sales).get())
        (row.isDebt, row.plate),
    ], unorderedEquals([(false, null), (true, 'ن ص ق 7310')]));
    expect(await db.select(db.saleLines).get(), hasLength(2));
    expect(await db.select(db.payments).get(), hasLength(2));
    expect(await db.select(db.paymentAllocations).get(), hasLength(1));
    expect((await db.select(db.expenses).getSingle()).title, isNull);
  });

  test('a sale for an unknown customer is rejected', () async {
    await expectLater(sale(99), _rejected);
  });

  test('a line for an unknown product is rejected', () async {
    final saleId = await sale(await customer());

    await expectLater(line(saleId, 99), _rejected);
  });

  test('a debt sale without a plate is rejected', () async {
    await expectLater(sale(await customer(), isDebt: true), _rejected);
  });

  test('a line needs a known unit, a quantity and a unit price', () async {
    final productId = await product();
    final saleId = await sale(await customer());

    await expectLater(line(saleId, productId, unit: 'crate'), _rejected);
    await expectLater(line(saleId, productId, qty: 0), _rejected);
    await expectLater(line(saleId, productId, unitPrice: 0), _rejected);
  });

  test('payments, allocations and expenses need a positive amount', () async {
    final customerId = await customer();
    final saleId = await sale(customerId, isDebt: true, plate: 'ن ص ق 7310');
    final paymentId = await payment(customerId);

    await expectLater(payment(customerId, amount: 0), _rejected);
    await expectLater(allocation(paymentId, saleId, amount: 0), _rejected);
    await expectLater(expense(amount: 0), _rejected);
  });

  test('a payment source outside sale and collection is rejected', () async {
    await expectLater(payment(await customer(), source: 'gift'), _rejected);
  });
}
```

The two existing tests are unchanged except that the sale-mode test now uses `_rejected`.

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/core/database/app_database_test.dart`
Expected: compilation errors — the getters `customers`, `sales`, `saleLines`, `payments`,
`paymentAllocations` and `expenses` aren't defined for `AppDatabase`, and `CustomersCompanion`,
`SalesCompanion`, `SaleLinesCompanion`, `PaymentsCompanion`, `PaymentAllocationsCompanion` and
`ExpensesCompanion` are undefined.

- [ ] **Step 3: Write the tables**

`lib/core/database/tables/customers_table.dart`:

```dart
import 'package:drift/drift.dart';

@DataClassName('CustomerRow')
class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
}
```

`lib/core/database/tables/sales_table.dart`:

```dart
import 'package:drift/drift.dart';

import 'customers_table.dart';

@DataClassName('SaleRow')
class Sales extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get customerId => integer().references(Customers, #id)();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get total => integer()();
  BoolColumn get isDebt => boolean()();
  TextColumn get plate => text().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (is_debt = 0 OR plate IS NOT NULL)',
  ];
}
```

`lib/core/database/tables/sale_lines_table.dart`:

```dart
import 'package:drift/drift.dart';

import 'products_table.dart';
import 'sales_table.dart';

@DataClassName('SaleLineRow')
class SaleLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get unit =>
      text().customConstraint("NOT NULL CHECK (unit IN ('whole', 'liter'))")();
  IntColumn get qty => integer().customConstraint('NOT NULL CHECK (qty > 0)')();
  IntColumn get listPrice => integer()();
  IntColumn get unitPrice =>
      integer().customConstraint('NOT NULL CHECK (unit_price > 0)')();
  IntColumn get costSnapshot => integer()();
}
```

`lib/core/database/tables/payments_table.dart`:

```dart
import 'package:drift/drift.dart';

import 'customers_table.dart';

@DataClassName('PaymentRow')
class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get customerId => integer().references(Customers, #id)();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK (amount > 0)')();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get source => text().customConstraint(
    "NOT NULL CHECK (source IN ('sale', 'collection'))",
  )();
}
```

`lib/core/database/tables/payment_allocations_table.dart`:

```dart
import 'package:drift/drift.dart';

import 'payments_table.dart';
import 'sales_table.dart';

@DataClassName('PaymentAllocationRow')
class PaymentAllocations extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get paymentId => integer().references(Payments, #id)();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK (amount > 0)')();
}
```

`lib/core/database/tables/expenses_table.dart`:

```dart
import 'package:drift/drift.dart';

@DataClassName('ExpenseRow')
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get spentAt => dateTime()();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK (amount > 0)')();
  TextColumn get title => text().nullable()();
}
```

- [ ] **Step 4: List them in the database** — `lib/core/database/app_database.dart` becomes

```dart
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/customers_table.dart';
import 'tables/expenses_table.dart';
import 'tables/payment_allocations_table.dart';
import 'tables/payments_table.dart';
import 'tables/products_table.dart';
import 'tables/sale_lines_table.dart';
import 'tables/sales_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Products,
    Customers,
    Sales,
    SaleLines,
    Payments,
    PaymentAllocations,
    Expenses,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'oil'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
```

`schemaVersion` stays 1 (spec D11): a phone that ran #6 needs its app data cleared once.

- [ ] **Step 5: Generate**

Run: `dart run build_runner build --delete-conflicting-outputs`
Expected: rewrites `lib/core/database/app_database.g.dart` (now with `$CustomersTable` … `$ExpensesTable`,
their rows, companions and table managers) and writes nothing else, since `build.yaml` limits Drift to
`lib/core/database/**`. No Drift warnings. A warning that a column "is using both drift-defined constraints
… and a customConstraint()" means a `references()` landed on a column with a `customConstraint`; move the
CHECK, never the foreign key.

- [ ] **Step 6: Run the tests to see them pass**

Run: `flutter test test/core/database/app_database_test.dart`
Expected: 9 passed.

- [ ] **Step 7: Verify the whole suite**

Run: `flutter analyze && flutter test`
Expected: no issues; all tests pass. The app tests open an in-memory database, which now creates seven tables.

- [ ] **Step 8: Format and commit**

```bash
dart format lib/core/database/app_database.dart lib/core/database/tables test/core/database
git add lib/core/database test/core/database
git commit -m "Add the customers, sales, payments and expenses tables" -m "Six tables with foreign keys and CHECKs: a debt sale needs a plate, quantities, unit prices and amounts are above zero, and a line's unit and a payment's source come from fixed lists. The schema stays at version 1." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 5: Sales models and `stock.dart`

**Files:**
- Modify: `lib/features/products/model/product.dart`
- Create: `lib/features/sales/model/customer.dart`, `line_unit.dart`, `sale_line.dart`, `sale_draft.dart`, `sale_summary.dart`, `expense.dart`, `expense_draft.dart`, `stock.dart`
- Create: `test/support/sales.dart`
- Test: `test/features/sales/model/sale_line_test.dart`, `stock_test.dart`, `sale_draft_test.dart`, `sale_summary_test.dart`

**Interfaces:**
- Consumes: `Money` and its `operator *(int factor)` (Task 1); `Product`, `SaleMode`, and `sampleProduct()` in
  `test/support/products.dart` (#6). `sampleProduct()` is Mobil 5W-30, 4 L, sold both ways, cost 820,
  950 a container, 260 a litre, 12 sealed and 2,500 ml loose.
- Produces:
  - `typedef StockLevel = ({int sealedQty, int looseMl});` (top level in `product.dart`) and
    `StockLevel get stock` on `Product`;
  - `Customer({required int id, required String name, String? phone})`;
  - `enum LineUnit { whole, liter }`;
  - `SaleLine({required Product product, required LineUnit unit, required int qty, required Money listPrice, required Money unitPrice})`
    with `int get count`, `Money get total`, `Money get listTotal`, `Money get discount` (per unit) and
    `Money get unitCost` (per container or per litre);
  - `SaleDraft({int? customerId, required String customerName, String? phone, required bool isDebt, String? plate, required Money paidNow, required List<SaleLine> lines})`
    with `Money get total`;
  - `SaleSummary({required int id, required String customerName, required DateTime createdAt, required Money total, required bool isDebt, String? plate, required Money paid, required int lineCount})`
    with `Money get remaining`;
  - `Expense({required int id, required DateTime spentAt, required Money amount, String? title})`;
    `ExpenseDraft({required DateTime spentAt, required Money amount, String? title})`;
  - `StockLevel stockAfter(StockLevel stock, {required int sizeMl, required LineUnit unit, required int qty})`;
  - `Shortage({required SaleLine line, required int requested, required int available, required int after})`
    (Equatable; containers for a container line, millilitres for a litre line);
  - `Shortage? shortageFor(SaleLine line, Iterable<SaleLine> earlierLines)` — an `Iterable`, so
    `shortageFor(lines[index], lines.take(index))` and a `List` both pass;
  - in `test/support/sales.dart`: `Customer sampleCustomer({int id = 1, String name = 'محمد فتحي', String? phone})`;
    `SaleLine sampleLine({Product? product, LineUnit unit = LineUnit.whole, int qty = 2, Money? listPrice, Money? unitPrice})`
    (product `sampleProduct()`, list price the product's price for the unit, unit price the list price; a litre
    line's `qty` is millilitres, so pass it); `SaleDraft sampleSaleDraft({int? customerId, String customerName = 'محمد فتحي', String? phone, bool isDebt = false, String? plate, Money paidNow = Money.zero, List<SaleLine>? lines})`
    (one `sampleLine()` by default); `SaleSummary sampleSummary({int id = 1065, String customerName = 'محمد فتحي', DateTime? createdAt, Money total = const Money.pounds(3090), bool isDebt = false, String? plate, Money paid = Money.zero, int lineCount = 2})`
    (created 25 September 2026 at 15:40); `Expense sampleExpense({int id = 1, DateTime? spentAt, Money amount = const Money.pounds(50), String? title = 'شاي وقهوة'})`
    (spent 25 September 2026 at 11:20). Task 8 adds `MockSalesRepository` to this file.

- [ ] **Step 1: Write the fixtures** — `test/support/sales.dart`

```dart
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/sales/model/customer.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_draft.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/model/sale_summary.dart';

import 'products.dart';

Customer sampleCustomer({
  int id = 1,
  String name = 'محمد فتحي',
  String? phone,
}) => Customer(id: id, name: name, phone: phone);

SaleLine sampleLine({
  Product? product,
  LineUnit unit = LineUnit.whole,
  int qty = 2,
  Money? listPrice,
  Money? unitPrice,
}) {
  final item = product ?? sampleProduct();
  final price = unit == LineUnit.whole ? item.wholePrice : item.literPrice;
  final list = listPrice ?? price!;
  return SaleLine(
    product: item,
    unit: unit,
    qty: qty,
    listPrice: list,
    unitPrice: unitPrice ?? list,
  );
}

SaleDraft sampleSaleDraft({
  int? customerId,
  String customerName = 'محمد فتحي',
  String? phone,
  bool isDebt = false,
  String? plate,
  Money paidNow = Money.zero,
  List<SaleLine>? lines,
}) => SaleDraft(
  customerId: customerId,
  customerName: customerName,
  phone: phone,
  isDebt: isDebt,
  plate: plate,
  paidNow: paidNow,
  lines: lines ?? [sampleLine()],
);

SaleSummary sampleSummary({
  int id = 1065,
  String customerName = 'محمد فتحي',
  DateTime? createdAt,
  Money total = const Money.pounds(3090),
  bool isDebt = false,
  String? plate,
  Money paid = Money.zero,
  int lineCount = 2,
}) => SaleSummary(
  id: id,
  customerName: customerName,
  createdAt: createdAt ?? DateTime(2026, 9, 25, 15, 40),
  total: total,
  isDebt: isDebt,
  plate: plate,
  paid: paid,
  lineCount: lineCount,
);

Expense sampleExpense({
  int id = 1,
  DateTime? spentAt,
  Money amount = const Money.pounds(50),
  String? title = 'شاي وقهوة',
}) => Expense(
  id: id,
  spentAt: spentAt ?? DateTime(2026, 9, 25, 11, 20),
  amount: amount,
  title: title,
);
```

- [ ] **Step 2: Write the failing tests**

`test/features/sales/model/sale_line_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/line_unit.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  test('a container line counts containers at the container price', () {
    final line = sampleLine(qty: 2, unitPrice: const Money.pounds(900));

    expect(line.count, 2);
    expect(line.total, const Money.pounds(1800));
    expect(line.listTotal, const Money.pounds(1900));
    expect(line.discount, const Money.pounds(50));
    expect(line.unitCost, const Money.pounds(820));
  });

  test('a litre line keeps millilitres and prices by the litre', () {
    final line = sampleLine(
      unit: LineUnit.liter,
      qty: 6000,
      listPrice: const Money.pounds(215),
    );

    expect(line.count, 6);
    expect(line.total, const Money.pounds(1290));
    expect(line.listTotal, const Money.pounds(1290));
    expect(line.discount, Money.zero);
    expect(line.unitCost, const Money.pounds(205));
  });

  test('a litre costs the container over its litres, to the piaster', () {
    Money litreCost(int sizeMl) => sampleLine(
      product: sampleProduct(sizeMl: sizeMl),
      unit: LineUnit.liter,
      qty: 1000,
    ).unitCost;

    expect(litreCost(3000), const Money(27333));
    expect(litreCost(6000), const Money(13667));
  });
}
```

`test/features/sales/model/sale_draft_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/line_unit.dart';

import '../../../support/sales.dart';

void main() {
  test('a draft totals its lines', () {
    final draft = sampleSaleDraft(
      lines: [
        sampleLine(qty: 2, unitPrice: const Money.pounds(900)),
        sampleLine(
          unit: LineUnit.liter,
          qty: 6000,
          listPrice: const Money.pounds(215),
        ),
      ],
    );

    expect(draft.total, const Money.pounds(3090));
    expect(sampleSaleDraft(lines: []).total, Money.zero);
  });
}
```

`test/features/sales/model/sale_summary_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';

import '../../../support/sales.dart';

void main() {
  test('only a debt sale has something remaining', () {
    final partial = sampleSummary(
      isDebt: true,
      plate: 'ن ص ق 7310',
      paid: const Money.pounds(1000),
    );

    expect(partial.remaining, const Money.pounds(2090));
    expect(sampleSummary().remaining, Money.zero);
  });
}
```

`test/features/sales/model/stock_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/stock.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

StockLevel _after(
  StockLevel stock,
  LineUnit unit,
  int qty, {
  int sizeMl = 4000,
}) => stockAfter(stock, sizeMl: sizeMl, unit: unit, qty: qty);

final _castrol = sampleProduct(
  id: 2,
  brand: 'Castrol',
  grade: 'GTX 20W-50',
  sealedQty: 0,
  looseMl: 4000,
);

void main() {
  group('stockAfter', () {
    test('a container line takes sealed containers only', () {
      expect(_after((sealedQty: 12, looseMl: 2500), LineUnit.whole, 2), (
        sealedQty: 10,
        looseMl: 2500,
      ));
    });

    test('a litre line the loose oil covers opens nothing', () {
      expect(_after((sealedQty: 12, looseMl: 2500), LineUnit.liter, 2000), (
        sealedQty: 12,
        looseMl: 500,
      ));
      expect(_after((sealedQty: 12, looseMl: 2500), LineUnit.liter, 2500), (
        sealedQty: 12,
        looseMl: 0,
      ));
    });

    test('3 L from 12 jerrycans and 2.5 L loose opens one container', () {
      expect(_after((sealedQty: 12, looseMl: 2500), LineUnit.liter, 3000), (
        sealedQty: 11,
        looseMl: 3500,
      ));
    });

    test('a litre line opens as many containers as it needs', () {
      expect(_after((sealedQty: 5, looseMl: 1000), LineUnit.liter, 10000), (
        sealedQty: 2,
        looseMl: 3000,
      ));
      expect(
        _after((sealedQty: 18, looseMl: 0), LineUnit.liter, 2000, sizeMl: 1000),
        (sealedQty: 16, looseMl: 0),
      );
    });

    test('once every container is open, loose oil goes negative', () {
      expect(_after((sealedQty: 1, looseMl: 500), LineUnit.liter, 6000), (
        sealedQty: 0,
        looseMl: -1500,
      ));
    });

    test('with nothing sealed, loose oil goes negative', () {
      expect(_after((sealedQty: 0, looseMl: 4000), LineUnit.liter, 6000), (
        sealedQty: 0,
        looseMl: -2000,
      ));
      expect(_after((sealedQty: -2, looseMl: 0), LineUnit.liter, 1000), (
        sealedQty: -2,
        looseMl: -1000,
      ));
    });

    test('a container line can take sealed stock below zero', () {
      expect(_after((sealedQty: 1, looseMl: 0), LineUnit.whole, 3), (
        sealedQty: -2,
        looseMl: 0,
      ));
    });
  });

  group('shortageFor', () {
    test('a line the stock covers has none', () {
      expect(shortageFor(sampleLine(qty: 12), []), isNull);
      expect(
        shortageFor(sampleLine(unit: LineUnit.liter, qty: 3000), []),
        isNull,
      );
    });

    test('6 L of Castrol from 4 L loose is 2 L short', () {
      final line = sampleLine(
        product: _castrol,
        unit: LineUnit.liter,
        qty: 6000,
      );

      expect(
        shortageFor(line, []),
        Shortage(line: line, requested: 6000, available: 4000, after: -2000),
      );
    });

    test('a container line is short in containers', () {
      final line = sampleLine(product: sampleProduct(sealedQty: 1), qty: 3);

      expect(
        shortageFor(line, []),
        Shortage(line: line, requested: 3, available: 1, after: -2),
      );
    });

    test('earlier lines of the same product are taken first', () {
      final line = sampleLine(qty: 3);

      expect(
        shortageFor(line, [sampleLine(qty: 10)]),
        Shortage(line: line, requested: 3, available: 2, after: -1),
      );
    });

    test('an earlier litre line opens containers a later line wanted', () {
      final mobil = sampleProduct(sealedQty: 2, looseMl: 0);
      final line = sampleLine(product: mobil, qty: 2);

      expect(
        shortageFor(line, [
          sampleLine(product: mobil, unit: LineUnit.liter, qty: 1000),
        ]),
        Shortage(line: line, requested: 2, available: 1, after: -1),
      );
    });

    test('earlier lines apply in their order', () {
      final mobil = sampleProduct(sealedQty: 1, looseMl: 0);
      final litre = sampleLine(product: mobil, unit: LineUnit.liter, qty: 1000);
      final container = sampleLine(product: mobil, qty: 1);
      final line = sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000);

      expect(shortageFor(line, [litre, container]), isNull);
      expect(
        shortageFor(line, [container, litre]),
        Shortage(line: line, requested: 3000, available: -1000, after: -4000),
      );
    });

    test('lines of other products are ignored', () {
      expect(
        shortageFor(sampleLine(qty: 12), [
          sampleLine(product: _castrol, qty: 12),
        ]),
        isNull,
      );
    });

    test('a stock already negative reads as a negative available', () {
      final line = sampleLine(
        product: sampleProduct(sealedQty: 0, looseMl: -2000),
        unit: LineUnit.liter,
        qty: 1000,
      );

      expect(
        shortageFor(line, []),
        Shortage(line: line, requested: 1000, available: -2000, after: -3000),
      );
    });
  });
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/sales/model/`
Expected: compilation errors — the `package:oil/features/sales/model/…` files don't exist and `StockLevel`
isn't a type.

- [ ] **Step 4: Give `Product` its stock** — `lib/features/products/model/product.dart`

Replace

```dart
import 'sale_mode.dart';

class Product extends Equatable {
```

with

```dart
import 'sale_mode.dart';

typedef StockLevel = ({int sealedQty, int looseMl});

class Product extends Equatable {
```

and replace

```dart
  bool get isNegative => sealedQty < 0 || looseMl < 0;
```

with

```dart
  bool get isNegative => sealedQty < 0 || looseMl < 0;

  StockLevel get stock => (sealedQty: sealedQty, looseMl: looseMl);
```

- [ ] **Step 5: Write the models**

`lib/features/sales/model/customer.dart`:

```dart
import 'package:equatable/equatable.dart';

class Customer extends Equatable {
  final int id;
  final String name;
  final String? phone;

  const Customer({required this.id, required this.name, this.phone});

  @override
  List<Object?> get props => [id, name, phone];
}
```

`lib/features/sales/model/line_unit.dart`:

```dart
enum LineUnit { whole, liter }
```

`lib/features/sales/model/sale_line.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../products/model/product.dart';
import 'line_unit.dart';

class SaleLine extends Equatable {
  final Product product;
  final LineUnit unit;
  final int qty;
  final Money listPrice;
  final Money unitPrice;

  const SaleLine({
    required this.product,
    required this.unit,
    required this.qty,
    required this.listPrice,
    required this.unitPrice,
  });

  int get count => switch (unit) {
    LineUnit.whole => qty,
    LineUnit.liter => qty ~/ 1000,
  };

  Money get total => _times(unitPrice);

  Money get listTotal => _times(listPrice);

  Money get discount => listPrice - unitPrice;

  Money get unitCost => switch (unit) {
    LineUnit.whole => product.cost,
    LineUnit.liter => Money(
      (product.cost.piasters * 1000 / product.sizeMl).round(),
    ),
  };

  Money _times(Money price) => switch (unit) {
    LineUnit.whole => price * qty,
    LineUnit.liter => Money(price.piasters * qty ~/ 1000),
  };

  @override
  List<Object?> get props => [product, unit, qty, listPrice, unitPrice];
}
```

`lib/features/sales/model/sale_draft.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'sale_line.dart';

class SaleDraft extends Equatable {
  final int? customerId;
  final String customerName;
  final String? phone;
  final bool isDebt;
  final String? plate;
  final Money paidNow;
  final List<SaleLine> lines;

  const SaleDraft({
    this.customerId,
    required this.customerName,
    this.phone,
    required this.isDebt,
    this.plate,
    required this.paidNow,
    required this.lines,
  });

  Money get total => lines.fold(Money.zero, (sum, line) => sum + line.total);

  @override
  List<Object?> get props => [
    customerId,
    customerName,
    phone,
    isDebt,
    plate,
    paidNow,
    lines,
  ];
}
```

`lib/features/sales/model/sale_summary.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class SaleSummary extends Equatable {
  final int id;
  final String customerName;
  final DateTime createdAt;
  final Money total;
  final bool isDebt;
  final String? plate;
  final Money paid;
  final int lineCount;

  const SaleSummary({
    required this.id,
    required this.customerName,
    required this.createdAt,
    required this.total,
    required this.isDebt,
    this.plate,
    required this.paid,
    required this.lineCount,
  });

  Money get remaining => isDebt ? total - paid : Money.zero;

  @override
  List<Object?> get props => [
    id,
    customerName,
    createdAt,
    total,
    isDebt,
    plate,
    paid,
    lineCount,
  ];
}
```

`lib/features/sales/model/expense.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class Expense extends Equatable {
  final int id;
  final DateTime spentAt;
  final Money amount;
  final String? title;

  const Expense({
    required this.id,
    required this.spentAt,
    required this.amount,
    this.title,
  });

  @override
  List<Object?> get props => [id, spentAt, amount, title];
}
```

`lib/features/sales/model/expense_draft.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class ExpenseDraft extends Equatable {
  final DateTime spentAt;
  final Money amount;
  final String? title;

  const ExpenseDraft({required this.spentAt, required this.amount, this.title});

  @override
  List<Object?> get props => [spentAt, amount, title];
}
```

- [ ] **Step 6: Write `stockAfter` and `shortageFor`** — `lib/features/sales/model/stock.dart`

```dart
import 'dart:math';

import 'package:equatable/equatable.dart';

import '../../products/model/product.dart';
import 'line_unit.dart';
import 'sale_line.dart';

StockLevel stockAfter(
  StockLevel stock, {
  required int sizeMl,
  required LineUnit unit,
  required int qty,
}) {
  final (:sealedQty, :looseMl) = stock;
  switch (unit) {
    case LineUnit.whole:
      return (sealedQty: sealedQty - qty, looseMl: looseMl);
    case LineUnit.liter:
      final missing = qty - looseMl;
      final opened = missing > 0 && sealedQty > 0
          ? min((missing / sizeMl).ceil(), sealedQty)
          : 0;
      return (
        sealedQty: sealedQty - opened,
        looseMl: looseMl + opened * sizeMl - qty,
      );
  }
}

class Shortage extends Equatable {
  final SaleLine line;
  final int requested;
  final int available;
  final int after;

  const Shortage({
    required this.line,
    required this.requested,
    required this.available,
    required this.after,
  });

  @override
  List<Object?> get props => [line, requested, available, after];
}

Shortage? shortageFor(SaleLine line, Iterable<SaleLine> earlierLines) {
  final product = line.product;
  var stock = product.stock;
  for (final next in [
    ...earlierLines.where((earlier) => earlier.product.id == product.id),
    line,
  ]) {
    stock = stockAfter(
      stock,
      sizeMl: product.sizeMl,
      unit: next.unit,
      qty: next.qty,
    );
  }
  final after = switch (line.unit) {
    LineUnit.whole => stock.sealedQty,
    LineUnit.liter => stock.looseMl,
  };
  if (after >= 0) return null;
  return Shortage(
    line: line,
    requested: line.qty,
    available: line.qty + after,
    after: after,
  );
}
```

A litre line takes loose oil first; when that is short and sealed containers exist, it opens just enough of
them (`ceil(missing / sizeMl)`, at most the sealed count), and whatever is still missing takes loose oil
below zero (spec D5). `shortageFor` starts from the line's own product, replays the earlier lines of the same
product id in their order, then the line, and reads the line's unit; `available = requested + after`, so a
litre line counts the sealed litres it may open and a stock already negative reads as a negative «المتاح».

- [ ] **Step 7: Run the tests to see them pass**

Run: `flutter test test/features/sales/model/`
Expected: 20 passed.

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 8: Format and commit**

```bash
dart format lib/features/products/model/product.dart lib/features/sales/model test/support/sales.dart test/features/sales/model
git add lib/features/products/model/product.dart lib/features/sales/model test/support/sales.dart test/features/sales/model
git commit -m "Add the sales models and stockAfter" -m "A litre line opens just enough sealed containers before it takes loose oil, and whatever is still missing goes below zero. shortageFor replays the invoice's earlier lines of the same product, so the screen and the saved stock agree." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 6: `ProductText` additions

**Files:**
- Modify: `lib/features/products/view/widgets/product_text.dart`
- Test: `test/features/products/view/widgets/product_text_test.dart`

**Interfaces:**
- Consumes: `StockLevel` and `Product.stock` (Task 5); the existing strings `productAutoName`, `stockJerrycans`,
  `stockBottles`, `stockLoose`, `stockNegative`, `stockNegativeLitres`, `stockRecount`. No new strings.
- Produces, on `extension ProductText on Product`: `String sizedTitle(AppLocalizations l10n)` («Mobil Super
  5W-30 — 4 لتر» for a named product, the same as `title` for an unnamed one); `bool get countsBottles`
  (was `_countsBottles`); `String stockLine(AppLocalizations l10n, [StockLevel? stock])` (the product's own
  stock when `stock` is null). `ProductTile`'s `stockLine(l10n)` call is unchanged.

- [ ] **Step 1: Write the failing tests**

Append inside `main()` of `test/features/products/view/widgets/product_text_test.dart`, after the last test
(its imports already cover these):

```dart
  test('a sized title always ends with the size', () {
    final named = sampleProduct(name: 'Mobil Super 5W-30');

    expect(named.sizedTitle(ar), '\u2068Mobil Super 5W-30\u2069 — 4 لتر');
    expect(named.sizedTitle(en), '\u2068Mobil Super 5W-30\u2069 — 4 L');
    expect(sampleProduct().sizedTitle(ar), sampleProduct().title(ar));
  });

  test('a product of 1 L or less counts bottles', () {
    expect(sampleProduct(sizeMl: 1000).countsBottles, isTrue);
    expect(sampleProduct(sizeMl: 4000).countsBottles, isFalse);
  });

  test('the stock line can show a given stock', () {
    final mobil = sampleProduct();
    final bottles = sampleProduct(
      sizeMl: 1000,
      saleMode: SaleMode.whole,
      sealedQty: 18,
      looseMl: 0,
    );

    expect(
      mobil.stockLine(ar, (sealedQty: 11, looseMl: 3500)),
      '11 جركن · 3.5 لتر سايب',
    );
    expect(
      mobil.stockLine(en, (sealedQty: 11, looseMl: 3500)),
      '11 jerrycans · 3.5 L loose',
    );
    expect(bottles.stockLine(ar, (sealedQty: 16, looseMl: 0)), '16 عبوة');
  });

  test('a given stock decides the recount, not the product', () {
    expect(
      sampleProduct().stockLine(ar, (sealedQty: 0, looseMl: -2000)),
      '0 جركن · سالب 2 لتر · راجع العدّ',
    );
    expect(
      sampleProduct(sealedQty: -1).stockLine(ar, (sealedQty: 2, looseMl: 0)),
      'جركنين · 0 لتر سايب',
    );
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/products/view/widgets/product_text_test.dart`
Expected: compilation errors — `sizedTitle` and `countsBottles` aren't defined for `Product`, and
`stockLine` gets too many positional arguments.

- [ ] **Step 3: Implement** — `lib/features/products/view/widgets/product_text.dart` becomes

```dart
import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/product.dart';
import '../../model/sale_mode.dart';

String autoName(
  AppLocalizations l10n,
  String brand,
  String grade,
  int sizeMl,
) => l10n.productAutoName(
  AppFormat.isolate('$brand $grade'),
  AppFormat.decimal(sizeMl / 1000),
);

extension ProductText on Product {
  bool get countsBottles => sizeMl <= 1000;

  String _litres(int ml) => AppFormat.decimal(ml / 1000);

  String title(AppLocalizations l10n) =>
      name ?? autoName(l10n, brand, grade, sizeMl);

  String sizedTitle(AppLocalizations l10n) => l10n.productAutoName(
    AppFormat.isolate(name ?? '$brand $grade'),
    _litres(sizeMl),
  );

  String identity(AppLocalizations l10n) => l10n.productIdentity(
    AppFormat.isolate(brand),
    AppFormat.isolate(grade),
    _litres(sizeMl),
  );

  String saleModeBadge(AppLocalizations l10n) => switch (saleMode) {
    SaleMode.whole => l10n.saleModeWhole,
    SaleMode.liter => l10n.saleModeLiter,
    SaleMode.both => l10n.saleModeBothBadge,
  };

  String stockLine(AppLocalizations l10n, [StockLevel? stock]) {
    final (:sealedQty, :looseMl) = stock ?? this.stock;
    String count(int n) =>
        countsBottles ? l10n.stockBottles(n) : l10n.stockJerrycans(n);
    return [
      if (sealedQty < 0)
        l10n.stockNegative(count(-sealedQty))
      else
        count(sealedQty),
      if (looseMl < 0)
        l10n.stockNegativeLitres(_litres(-looseMl))
      else if (saleMode != SaleMode.whole || looseMl > 0)
        l10n.stockLoose(_litres(looseMl)),
      if (sealedQty < 0 || looseMl < 0) l10n.stockRecount,
    ].join(' · ');
  }

  String priceLine(AppLocalizations l10n) {
    final whole = wholePrice;
    final liter = literPrice;
    return [
      if (whole != null)
        countsBottles
            ? l10n.priceBottle(AppFormat.money(whole))
            : l10n.priceJerrycan(AppFormat.money(whole)),
      if (liter != null) l10n.priceLitre(AppFormat.money(liter)),
    ].join(' · ');
  }
}
```

`_countsBottles` is now `countsBottles` in all three places (its definition, `stockLine` and `priceLine`). In
`stockLine` every negative branch and «راجع العدّ» read the given stock, not `isNegative`, which reads the
product's own fields.

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/features/products/`
Expected: all pass, the product row's tests included.

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 5: Format and commit**

```bash
dart format lib/features/products/view/widgets/product_text.dart test/features/products/view/widgets/product_text_test.dart
git add lib/features/products/view/widgets/product_text.dart test/features/products/view/widgets/product_text_test.dart
git commit -m "Give ProductText a sized title and a stock line for any stock" -m "Sales labels every line with the size, decides جركن or عبوة with countsBottles, and prints the stock left after the invoice's earlier lines." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 7: `SalesLocalDataSource`

**Files:**
- Create: `lib/features/sales/data/sales_local_data_source.dart`
- Test: `test/features/sales/data/sales_local_data_source_test.dart`

**Interfaces:**
- Consumes: from Task 4, the `AppDatabase` getters `db.customers`, `db.sales`, `db.saleLines`, `db.payments`,
  `db.paymentAllocations`, `db.expenses` (and the existing `db.products`); the rows `SaleRow`, `CustomerRow`,
  `ExpenseRow`, `ProductRow`; `CustomersCompanion.insert({required String name, Value<String?> phone})`,
  `SalesCompanion.insert({required int customerId, required DateTime createdAt, required int total, required bool isDebt, Value<String?> plate})`,
  `SaleLinesCompanion.insert({required int saleId, required int productId, required String unit, required int qty, required int listPrice, required int unitPrice, required int costSnapshot})`,
  `PaymentsCompanion.insert({required int customerId, required int amount, required DateTime createdAt, required String source})`,
  `PaymentAllocationsCompanion.insert({required int paymentId, required int saleId, required int amount})`,
  `ExpensesCompanion.insert({required DateTime spentAt, required int amount, Value<String?> title})`, and the
  plain `CustomersCompanion`, `ExpensesCompanion`, `ProductsCompanion`. From Task 5, `Customer`, `LineUnit`,
  `SaleLine` (`unitCost`), `SaleDraft` (`total`), `SaleSummary` (`remaining`), `Expense`, `ExpenseDraft`,
  `stockAfter`, `StockLevel`, `Product.stock`, and `sampleLine` in `test/support/sales.dart`. From Products,
  `ProductsLocalDataSource`, `sampleDraft` and `sampleProduct`.
- Produces: `SalesLocalDataSource({required AppDatabase db})` with `final AppDatabase db;` and
  `Stream<List<SaleSummary>> watchDay(DateTime day)`, `Stream<List<Expense>> watchExpenses(DateTime day)`,
  `Future<List<Customer>> getCustomers()`, `Future<List<String>> recentExpenseTitles()`,
  `Future<int> add(SaleDraft draft)`, `Future<int> addExpense(ExpenseDraft draft)`,
  `Future<void> updateExpense(int id, ExpenseDraft draft)`, `Future<void> deleteExpense(int id)`.

Drift 2.35.1 facts this task relies on (read in `~/.pub-cache/hosted/pub.dev/drift-2.35.1/lib/src/runtime`):

- `build.yaml` sets no `store_date_time_values_as_text`, so a `DateTime` is written as whole Unix seconds
  (`types/mapping.dart:77`) and read back as a local `DateTime` (`mapping.dart:182`). A day's bounds
  `[DateTime(y, m, d), DateTime(y, m, d + 1))` compare exactly to the second through `isBiggerOrEqualValue`
  and `isSmallerThanValue` (`query_builder/expressions/comparable.dart`).
- `subqueryExpression` writes its `selectOnly` into the outer query's `GenerationContext`
  (`expressions/expression.dart:632`). A `selectOnly` sets `hasMultipleTables`, so every column is written
  with its table name and `"sale_lines"."sale_id" = "sales"."id"` correlates with the outer row. Each `FROM`
  table is added to `watchedTables` (`query_builder/helpers.dart:29`), so the joined `watch()` reads from
  `sales`, `customers`, `sale_lines` and `payment_allocations`, the four tables the contract's `readsFrom`
  names, with no hand-written set. drift's own `select_integration_test.dart` uses the same
  `countAll()`/`equalsExp` subquery shape, and the live-day test below pins an allocation insert.
- In timestamp mode `DateTimeAggregate.max()` is a bare `MAX("expenses"."spent_at")`
  (`expressions/datetimes.dart:147`), so the titles query orders by the latest `spent_at` per title.
- When the action throws, `transaction` rolls back and rethrows the original exception
  (`api/connection_user.dart:488`). Foreign keys are immediate (`PRAGMA foreign_keys = ON` in
  `beforeOpen`), so a line naming a missing product fails on its own insert with
  `SqliteException(787, FOREIGN KEY constraint failed)`.

The query shapes were also run against sqlite3 3.5.2 with the SQL drift writes for them: the day query
returns paid 1000 and 2 lines for a sale with two lines and two allocations, newest first with `id DESC` on
a tie; the titles query returns «مية», «غدا», «شاي», «إيجار» for the test's rows.

- [ ] **Step 1: Write the failing test** — `test/features/sales/data/sales_local_data_source_test.dart`

```dart
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_draft.dart';
import 'package:oil/features/sales/model/sale_line.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  late AppDatabase db;
  late ProductsLocalDataSource products;
  late SalesLocalDataSource source;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    products = ProductsLocalDataSource(db: db);
    source = SalesLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  Future<Product> addProduct({
    String brand = 'Mobil',
    SaleMode saleMode = SaleMode.both,
    int sealedQty = 12,
    int looseMl = 2500,
  }) async {
    final id = await products.add(
      sampleDraft(
        brand: brand,
        saleMode: saleMode,
        sealedQty: sealedQty,
        looseMl: looseMl,
      ),
    );
    return (await products.getAll()).singleWhere((product) => product.id == id);
  }

  Future<StockLevel> stockOf(Product product) async => (await products.getAll())
      .singleWhere((row) => row.id == product.id)
      .stock;

  SaleDraft cash(List<SaleLine> lines, {int? customerId, String? phone}) {
    return SaleDraft(
      customerId: customerId,
      customerName: 'محمود حسن',
      phone: phone,
      isDebt: false,
      paidNow: Money.zero,
      lines: lines,
    );
  }

  SaleDraft debt(
    List<SaleLine> lines, {
    int? customerId,
    String? phone,
    Money paidNow = Money.zero,
  }) {
    return SaleDraft(
      customerId: customerId,
      customerName: 'محمود حسن',
      phone: phone,
      isDebt: true,
      plate: 'ق ط ر 1234',
      paidNow: paidNow,
      lines: lines,
    );
  }

  Future<int> addCustomer(String name, {String? phone}) {
    return db
        .into(db.customers)
        .insert(CustomersCompanion.insert(name: name, phone: Value(phone)));
  }

  Future<int> addSaleAt(
    DateTime createdAt,
    int customerId, {
    Money total = const Money.pounds(950),
    bool isDebt = false,
  }) {
    return db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            customerId: customerId,
            createdAt: createdAt,
            total: total.piasters,
            isDebt: isDebt,
            plate: Value(isDebt ? 'ق ط ر 1234' : null),
          ),
        );
  }

  Future<void> addLineTo(int saleId, Product product) {
    return db
        .into(db.saleLines)
        .insert(
          SaleLinesCompanion.insert(
            saleId: saleId,
            productId: product.id,
            unit: 'whole',
            qty: 1,
            listPrice: 95000,
            unitPrice: 95000,
            costSnapshot: 82000,
          ),
        );
  }

  Future<void> allocate(int customerId, int saleId, Money amount) async {
    final paymentId = await db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            customerId: customerId,
            amount: amount.piasters,
            createdAt: DateTime(2026, 10, 9),
            source: 'collection',
          ),
        );
    await db
        .into(db.paymentAllocations)
        .insert(
          PaymentAllocationsCompanion.insert(
            paymentId: paymentId,
            saleId: saleId,
            amount: amount.piasters,
          ),
        );
  }

  ExpenseDraft spending(DateTime spentAt, {String? title, int pounds = 50}) {
    return ExpenseDraft(
      spentAt: spentAt,
      amount: Money.pounds(pounds),
      title: title,
    );
  }

  test(
    'a part-paid debt sale writes every table and takes the stock',
    () async {
      final mobil = await addProduct();
      final shell = await addProduct(
        brand: 'Shell',
        saleMode: SaleMode.liter,
        sealedQty: 6,
        looseMl: 1000,
      );

      final id = await source.add(
        debt(
          [
            sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
            sampleLine(
              product: shell,
              unit: LineUnit.liter,
              qty: 3000,
              unitPrice: const Money.pounds(215),
            ),
          ],
          phone: '01012345678',
          paidNow: const Money.pounds(1000),
        ),
      );

      final customer = await db.select(db.customers).getSingle();
      expect((customer.name, customer.phone), ('محمود حسن', '01012345678'));

      final sale = await db.select(db.sales).getSingle();
      expect(
        (sale.id, sale.customerId, sale.total, sale.isDebt, sale.plate),
        (id, customer.id, 244500, true, 'ق ط ر 1234'),
      );
      expect(
        DateTime.now().difference(sale.createdAt),
        lessThan(const Duration(minutes: 1)),
      );

      final lines = await db.select(db.saleLines).get();
      expect(
        [
          for (final line in lines)
            (
              line.saleId,
              line.productId,
              line.unit,
              line.qty,
              line.listPrice,
              line.unitPrice,
              line.costSnapshot,
            ),
        ],
        [
          (id, mobil.id, 'whole', 2, 95000, 90000, 82000),
          (id, shell.id, 'liter', 3000, 26000, 21500, 20500),
        ],
      );

      expect(await stockOf(mobil), (sealedQty: 10, looseMl: 2500));
      expect(await stockOf(shell), (sealedQty: 5, looseMl: 2000));

      final payment = await db.select(db.payments).getSingle();
      expect(
        (payment.customerId, payment.amount, payment.source, payment.createdAt),
        (customer.id, 100000, 'sale', sale.createdAt),
      );
      final allocation = await db.select(db.paymentAllocations).getSingle();
      expect(
        (allocation.paymentId, allocation.saleId, allocation.amount),
        (payment.id, id, 100000),
      );
    },
  );

  test(
    'selling 3 L from 12 jerrycans and 2.5 L loose opens one jerrycan',
    () async {
      final mobil = await addProduct();

      await source.add(
        cash([sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000)]),
      );

      expect(await stockOf(mobil), (sealedQty: 11, looseMl: 3500));
    },
  );

  test('lines of one product take the stock in order', () async {
    final mobil = await addProduct();

    await source.add(
      cash([
        sampleLine(product: mobil),
        sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000),
      ]),
    );

    expect(await stockOf(mobil), (sealedQty: 9, looseMl: 3500));
  });

  test('a sale without a customer id adds the customer', () async {
    final mobil = await addProduct();

    await source.add(cash([sampleLine(product: mobil)]));

    final customer = await db.select(db.customers).getSingle();
    expect((customer.name, customer.phone), ('محمود حسن', null));
    expect((await db.select(db.sales).getSingle()).customerId, customer.id);
  });

  test('a debt sale reuses its customer and saves the phone', () async {
    final mobil = await addProduct();
    final known = await addCustomer('محمود حسن');

    await source.add(
      debt(
        [sampleLine(product: mobil)],
        customerId: known,
        phone: '01012345678',
      ),
    );

    final customer = await db.select(db.customers).getSingle();
    expect((customer.id, customer.phone), (known, '01012345678'));
    expect((await db.select(db.sales).getSingle()).customerId, known);
  });

  test('a cash sale or an empty phone keeps the saved phone', () async {
    final mobil = await addProduct();
    final known = await addCustomer('محمود حسن', phone: '01012345678');

    await source.add(
      cash(
        [sampleLine(product: mobil)],
        customerId: known,
        phone: '01198765432',
      ),
    );
    await source.add(
      debt(
        [sampleLine(product: mobil)],
        customerId: known,
        phone: '',
      ),
    );

    expect((await db.select(db.customers).getSingle()).phone, '01012345678');
  });

  test('only a part-paid debt sale writes payment rows', () async {
    final mobil = await addProduct();

    await source.add(cash([sampleLine(product: mobil)]));
    await source.add(debt([sampleLine(product: mobil)]));

    expect(await db.select(db.payments).get(), isEmpty);
    expect(await db.select(db.paymentAllocations).get(), isEmpty);
  });

  test('a failed save leaves nothing behind and the stock as it was', () async {
    final mobil = await addProduct();
    final draft = debt([
      sampleLine(product: mobil),
      sampleLine(product: sampleProduct(id: 999)),
    ], paidNow: const Money.pounds(500));

    await expectLater(source.add(draft), throwsA(isA<SqliteException>()));

    expect(await db.select(db.customers).get(), isEmpty);
    expect(await db.select(db.sales).get(), isEmpty);
    expect(await db.select(db.saleLines).get(), isEmpty);
    expect(await db.select(db.payments).get(), isEmpty);
    expect(await db.select(db.paymentAllocations).get(), isEmpty);
    expect(await stockOf(mobil), (sealedQty: 12, looseMl: 2500));
  });

  test('a day runs from its midnight to the second before the next', () async {
    final customer = await addCustomer('محمود حسن');
    final eve = await addSaleAt(DateTime(2026, 10, 7, 23, 59, 59), customer);
    final first = await addSaleAt(DateTime(2026, 10, 8), customer);
    final last = await addSaleAt(DateTime(2026, 10, 8, 23, 59, 59), customer);
    final next = await addSaleAt(DateTime(2026, 10, 9), customer);

    Future<List<int>> idsOn(DateTime day) async => [
      for (final sale in await source.watchDay(day).first) sale.id,
    ];

    expect(await idsOn(DateTime(2026, 10, 7, 12)), [eve]);
    expect(await idsOn(DateTime(2026, 10, 8, 12)), [last, first]);
    expect(await idsOn(DateTime(2026, 10, 9)), [next]);
  });

  test(
    'a day lists the newest sale first with its customer, paid and line count',
    () async {
      final mobil = await addProduct();
      final mahmoud = await addCustomer('محمود حسن');
      final karim = await addCustomer('كريم');
      final morning = await addSaleAt(DateTime(2026, 10, 8, 9), karim);
      final partial = await addSaleAt(
        DateTime(2026, 10, 8, 15, 40),
        mahmoud,
        total: const Money.pounds(3090),
        isDebt: true,
      );
      final sameSecond = await addSaleAt(DateTime(2026, 10, 8, 15, 40), karim);
      await addLineTo(morning, mobil);
      await addLineTo(partial, mobil);
      await addLineTo(partial, mobil);
      await addLineTo(sameSecond, mobil);
      await allocate(mahmoud, partial, const Money.pounds(600));
      await allocate(mahmoud, partial, const Money.pounds(400));

      final sales = await source.watchDay(DateTime(2026, 10, 8)).first;

      expect(
        [
          for (final sale in sales)
            (
              sale.id,
              sale.customerName,
              sale.paid,
              sale.remaining,
              sale.lineCount,
            ),
        ],
        [
          (sameSecond, 'كريم', Money.zero, Money.zero, 1),
          (
            partial,
            'محمود حسن',
            const Money.pounds(1000),
            const Money.pounds(2090),
            2,
          ),
          (morning, 'كريم', Money.zero, Money.zero, 1),
        ],
      );
      final debtSale = sales[1];
      expect(
        (debtSale.createdAt, debtSale.total, debtSale.isDebt, debtSale.plate),
        (
          DateTime(2026, 10, 8, 15, 40),
          const Money.pounds(3090),
          true,
          'ق ط ر 1234',
        ),
      );
    },
  );

  test('the day follows new sales and later payments', () async {
    final mobil = await addProduct();
    final sales = StreamIterator(source.watchDay(DateTime.now()));
    addTearDown(sales.cancel);

    expect(await sales.moveNext(), isTrue);
    expect(sales.current, isEmpty);

    final id = await source.add(
      debt([
        sampleLine(product: mobil),
        sampleLine(product: mobil, unit: LineUnit.liter, qty: 1000),
      ], paidNow: const Money.pounds(500)),
    );

    expect(await sales.moveNext(), isTrue);
    final sale = sales.current.single;
    expect(
      (sale.id, sale.paid, sale.remaining, sale.lineCount),
      (id, const Money.pounds(500), const Money.pounds(1660), 2),
    );

    final customer = await db.select(db.customers).getSingle();
    await allocate(customer.id, id, const Money.pounds(160));

    expect(await sales.moveNext(), isTrue);
    expect(sales.current.single.remaining, const Money.pounds(1500));
  });

  test('expenses list oldest first and keep to their day', () async {
    await source.addExpense(
      spending(DateTime(2026, 10, 7, 23, 59, 59), title: 'شاي'),
    );
    final power = await source.addExpense(
      spending(DateTime(2026, 10, 8, 15), title: 'كهربا', pounds: 200),
    );
    final tea = await source.addExpense(
      spending(DateTime(2026, 10, 8), title: 'شاي'),
    );
    final untitled = await source.addExpense(spending(DateTime(2026, 10, 8)));
    await source.addExpense(spending(DateTime(2026, 10, 9), title: 'غدا'));

    final expenses = await source
        .watchExpenses(DateTime(2026, 10, 8, 12))
        .first;

    expect(
      [
        for (final expense in expenses)
          (expense.id, expense.spentAt, expense.amount, expense.title),
      ],
      [
        (tea, DateTime(2026, 10, 8), const Money.pounds(50), 'شاي'),
        (untitled, DateTime(2026, 10, 8), const Money.pounds(50), null),
        (power, DateTime(2026, 10, 8, 15), const Money.pounds(200), 'كهربا'),
      ],
    );
  });

  test('an expense is updated and deleted', () async {
    final day = DateTime(2026, 10, 8);
    final id = await source.addExpense(
      spending(DateTime(2026, 10, 8, 9, 30), title: 'شاي'),
    );

    await source.updateExpense(
      id,
      spending(DateTime(2026, 10, 8, 9, 30), pounds: 75),
    );
    final expense = (await source.watchExpenses(day).first).single;
    expect(
      (expense.id, expense.spentAt, expense.amount, expense.title),
      (id, DateTime(2026, 10, 8, 9, 30), const Money.pounds(75), null),
    );

    await source.deleteExpense(id);
    expect(await source.watchExpenses(day).first, isEmpty);
  });

  test('recent titles are the four latest distinct non-empty ones', () async {
    final written = [
      (DateTime(2026, 10, 5), 'شاي'),
      (DateTime(2026, 10, 2), 'كهربا'),
      (DateTime(2026, 10, 9), ''),
      (DateTime(2026, 10, 9), null),
      (DateTime(2026, 10, 1), 'شاي'),
      (DateTime(2026, 10, 6), 'غدا'),
      (DateTime(2026, 10, 7), 'مية'),
      (DateTime(2026, 10, 3), 'إيجار'),
    ];
    for (final (spentAt, title) in written) {
      await source.addExpense(spending(spentAt, title: title));
    }

    expect(await source.recentExpenseTitles(), ['مية', 'غدا', 'شاي', 'إيجار']);
  });

  test('customers are listed by name', () async {
    await addCustomer('محمود حسن', phone: '01012345678');
    await addCustomer('أحمد');
    await addCustomer('كريم');

    final customers = await source.getCustomers();

    expect(
      [for (final customer in customers) customer.name],
      ['أحمد', 'كريم', 'محمود حسن'],
    );
    expect(customers.last.phone, '01012345678');
  });
}
```

Where the numbers come from (`sampleDraft()` is a 4 L Mobil at cost 820, 950 a jerrycan, 260 a litre):
- Test 1: Mobil sells 2 jerrycans at 900, giving 1,800 and stock (10, 2500). Shell (litre only, 6 sealed,
  1 L loose) sells 3 L at 215, giving 645; the loose oil is 2 L short, so one jerrycan opens and the stock is
  (5, 1000 + 4000 − 3000). The litre cost is `82000 × 1000 / 4000 = 20500`. The total is 2,445.
- Test 2 is Review Focus 2: 3 L is 500 ml more than the 2.5 L loose, so one jerrycan opens: (11, 2500 +
  4000 − 3000) = (11, 3500).
- Test 3: 2 jerrycans leave (10, 2500); then 3 L opens one: (9, 3500). Had the second line read a stale row,
  the result would be (11, 3500).
- Test 8 is Review Focus 3: the customer, the sale, the first line and its stock write all happen before the
  second line's insert fails its foreign key.
- Test 9 is Review Focus 4: 23:59:59 stays on its day, 00:00:00 starts the next.
- Test 10: the part-paid sale has two lines and two allocations. A join across both would report a paid of
  2,000 and 4 lines.
- Test 11: the sale totals 1,900 + 260 = 2,160, so 500 paid leaves 1,660, and a later 160 leaves 1,500.
- Test 14: «شاي» was written for Oct 5 and Oct 1, so it ranks by Oct 5. «إيجار» was written last but for
  Oct 3, so the order follows `spent_at`, not the id. «كهربا» (Oct 2) is fifth and drops.

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/sales/data/sales_local_data_source_test.dart`
Expected: a compilation error, because `lib/features/sales/data/sales_local_data_source.dart` does not exist.

- [ ] **Step 3: Implement** — `lib/features/sales/data/sales_local_data_source.dart`

```dart
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../model/customer.dart';
import '../model/expense.dart';
import '../model/expense_draft.dart';
import '../model/sale_draft.dart';
import '../model/sale_line.dart';
import '../model/sale_summary.dart';
import '../model/stock.dart';

class SalesLocalDataSource {
  final AppDatabase db;

  const SalesLocalDataSource({required this.db});

  Stream<List<SaleSummary>> watchDay(DateTime day) {
    final sales = db.sales;
    final customers = db.customers;
    final lines = db.saleLines;
    final allocations = db.paymentAllocations;
    final paid = subqueryExpression<int>(
      db.selectOnly(allocations)
        ..addColumns([allocations.amount.sum()])
        ..where(allocations.saleId.equalsExp(sales.id)),
    );
    final lineCount = subqueryExpression<int>(
      db.selectOnly(lines)
        ..addColumns([countAll()])
        ..where(lines.saleId.equalsExp(sales.id)),
    );
    final query =
        db.select(sales).join([
            innerJoin(customers, customers.id.equalsExp(sales.customerId)),
          ])
          ..addColumns([paid, lineCount])
          ..where(_onDay(sales.createdAt, day))
          ..orderBy([
            OrderingTerm.desc(sales.createdAt),
            OrderingTerm.desc(sales.id),
          ]);
    return query.map((row) {
      final sale = row.readTable(sales);
      return SaleSummary(
        id: sale.id,
        customerName: row.readTable(customers).name,
        createdAt: sale.createdAt,
        total: Money(sale.total),
        isDebt: sale.isDebt,
        plate: sale.plate,
        paid: Money(row.read(paid) ?? 0),
        lineCount: row.read(lineCount) ?? 0,
      );
    }).watch();
  }

  Stream<List<Expense>> watchExpenses(DateTime day) {
    final query = db.select(db.expenses)
      ..where((row) => _onDay(row.spentAt, day))
      ..orderBy([
        (row) => OrderingTerm.asc(row.spentAt),
        (row) => OrderingTerm.asc(row.id),
      ]);
    return query
        .map(
          (row) => Expense(
            id: row.id,
            spentAt: row.spentAt,
            amount: Money(row.amount),
            title: row.title,
          ),
        )
        .watch();
  }

  Future<List<Customer>> getCustomers() {
    final query = db.select(db.customers)
      ..orderBy([(row) => OrderingTerm.asc(row.name)]);
    return query
        .map((row) => Customer(id: row.id, name: row.name, phone: row.phone))
        .get();
  }

  Future<List<String>> recentExpenseTitles() {
    final expenses = db.expenses;
    final title = expenses.title;
    final query = db.selectOnly(expenses)
      ..addColumns([title])
      ..where(title.isNotNull() & title.isNotValue(''))
      ..groupBy([title])
      ..orderBy([
        OrderingTerm.desc(expenses.spentAt.max()),
        OrderingTerm.desc(expenses.id.max()),
      ])
      ..limit(4);
    return query.map((row) => row.read(title)!).get();
  }

  Future<int> add(SaleDraft draft) {
    return db.transaction(() async {
      final now = DateTime.now();
      final customerId = await _customerId(draft);
      final saleId = await db
          .into(db.sales)
          .insert(
            SalesCompanion.insert(
              customerId: customerId,
              createdAt: now,
              total: draft.total.piasters,
              isDebt: draft.isDebt,
              plate: Value(draft.plate),
            ),
          );
      for (final line in draft.lines) {
        await db
            .into(db.saleLines)
            .insert(
              SaleLinesCompanion.insert(
                saleId: saleId,
                productId: line.product.id,
                unit: line.unit.name,
                qty: line.qty,
                listPrice: line.listPrice.piasters,
                unitPrice: line.unitPrice.piasters,
                costSnapshot: line.unitCost.piasters,
              ),
            );
        await _takeStock(line);
      }
      final paid = draft.paidNow.piasters;
      if (draft.isDebt && paid > 0) {
        final paymentId = await db
            .into(db.payments)
            .insert(
              PaymentsCompanion.insert(
                customerId: customerId,
                amount: paid,
                createdAt: now,
                source: 'sale',
              ),
            );
        await db
            .into(db.paymentAllocations)
            .insert(
              PaymentAllocationsCompanion.insert(
                paymentId: paymentId,
                saleId: saleId,
                amount: paid,
              ),
            );
      }
      return saleId;
    });
  }

  Future<int> addExpense(ExpenseDraft draft) {
    return db
        .into(db.expenses)
        .insert(
          ExpensesCompanion.insert(
            spentAt: draft.spentAt,
            amount: draft.amount.piasters,
            title: Value(draft.title),
          ),
        );
  }

  Future<void> updateExpense(int id, ExpenseDraft draft) {
    return (db.update(db.expenses)..where((row) => row.id.equals(id))).write(
      ExpensesCompanion(
        spentAt: Value(draft.spentAt),
        amount: Value(draft.amount.piasters),
        title: Value(draft.title),
      ),
    );
  }

  Future<void> deleteExpense(int id) {
    return (db.delete(db.expenses)..where((row) => row.id.equals(id))).go();
  }

  Future<int> _customerId(SaleDraft draft) async {
    final phone = draft.phone;
    final savedPhone = draft.isDebt && phone != null && phone.isNotEmpty
        ? phone
        : null;
    final id = draft.customerId;
    if (id == null) {
      return db
          .into(db.customers)
          .insert(
            CustomersCompanion.insert(
              name: draft.customerName,
              phone: Value(savedPhone),
            ),
          );
    }
    if (savedPhone != null) {
      await (db.update(db.customers)..where((row) => row.id.equals(id))).write(
        CustomersCompanion(phone: Value(savedPhone)),
      );
    }
    return id;
  }

  Future<void> _takeStock(SaleLine line) async {
    final id = line.product.id;
    final product = await (db.select(
      db.products,
    )..where((row) => row.id.equals(id))).getSingle();
    final stock = stockAfter(
      (sealedQty: product.sealedQty, looseMl: product.looseMl),
      sizeMl: product.sizeMl,
      unit: line.unit,
      qty: line.qty,
    );
    await (db.update(db.products)..where((row) => row.id.equals(id))).write(
      ProductsCompanion(
        sealedQty: Value(stock.sealedQty),
        looseMl: Value(stock.looseMl),
      ),
    );
  }

  Expression<bool> _onDay(Expression<DateTime> column, DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    return column.isBiggerOrEqualValue(start) & column.isSmallerThanValue(end);
  }
}
```

Notes for the reviewer:
- Each line is inserted, then its product row is read and its stock written, before the next line starts,
  so two lines of one product compound in order, as `shortageFor` replays them on screen (test 3).
- The stock comes from the product row read inside the transaction, never from `line.product.stock`, and its
  `sizeMl`; `stockAfter` (Task 5) does the arithmetic. `costSnapshot` is `line.unitCost`, per jerrycan or per
  litre (spec D4).
- `SUM` over no rows is `NULL`, so `paid` falls back to 0 in Dart.
- A phone is saved only on a آجل sale and only when non-empty (D6), whether the customer is inserted or
  reused, so a cash sale never writes one and an empty field never erases one.
- The sale and its payment share one `now`; `createdAt` is always the current time, even when 02 shows an
  earlier day (D10).

- [ ] **Step 4: Run the test to see it pass**

Run: `flutter test test/features/sales/data/sales_local_data_source_test.dart`
Expected: `+15: All tests passed!`

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 5: Format and commit**

```bash
dart format lib/features/sales/data/sales_local_data_source.dart test/features/sales/data/sales_local_data_source_test.dart
git add lib/features/sales/data/sales_local_data_source.dart test/features/sales/data/sales_local_data_source_test.dart
git commit -m "Add the sales data source and the sale transaction" -m "A sale, its lines, the stock it takes and a part payment are written in one transaction, so a failure leaves nothing behind. The day's invoices are one query with correlated subqueries for the paid amount and the line count." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 8: `SalesRepository`, `initSales()`, DI wiring

**Files:**
- Create: `lib/features/sales/data/sales_repository.dart`, `lib/features/sales/sales_di.dart`
- Modify: `lib/core/di/dependency_injection.dart`, `test/support/sales.dart` (Task 5's file)
- Test: `test/features/sales/data/sales_repository_test.dart`, `test/features/sales/sales_di_test.dart`

**Interfaces:**
- Consumes: `SalesLocalDataSource` (Task 7); `guard`, `guardStream` (`lib/core/utils/guard.dart`); `Failure`,
  `DatabaseFailure`; `Customer`, `Expense`, `ExpenseDraft`, `SaleDraft`, `SaleSummary` (Task 5);
  `sampleSaleDraft`, `sampleSummary`, `sampleExpense`, `sampleCustomer` in `test/support/sales.dart` (Task 5);
  `initTestDependencies()` in `test/support/dependencies.dart`.
- Produces: `SalesRepository({required SalesLocalDataSource local})` with `final SalesLocalDataSource local;`
  and `Stream<Either<Failure, List<SaleSummary>>> watchDay(DateTime day)`,
  `Stream<Either<Failure, List<Expense>>> watchExpenses(DateTime day)`,
  `Future<Either<Failure, List<Customer>>> getCustomers()`,
  `Future<Either<Failure, List<String>>> recentExpenseTitles()`,
  `Future<Either<Failure, int>> add(SaleDraft draft)`, `Future<Either<Failure, int>> addExpense(ExpenseDraft draft)`,
  `Future<Either<Failure, Unit>> updateExpense(int id, ExpenseDraft draft)`,
  `Future<Either<Failure, Unit>> deleteExpense(int id)`; `void initSales()`, called by `initializeDependencies`
  after `initProducts()`; `class MockSalesRepository extends Mock implements SalesRepository {}` in
  `test/support/sales.dart`. `initSales()` ends with the repository line and `sales_di_test.dart` holds one
  test, so Tasks 10, 11, 14 and 15 each add one `registerFactory` line and one DI test after them.

- [ ] **Step 1: Write the failing tests**

`test/features/sales/data/sales_repository_test.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/customer.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/model/sale_summary.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/sales.dart';

class _MockSource extends Mock implements SalesLocalDataSource {}

final _day = DateTime(2026, 10, 8);

final _saleDraft = sampleSaleDraft();

final _expenseDraft = ExpenseDraft(
  spentAt: DateTime(2026, 10, 8, 9, 30),
  amount: const Money.pounds(50),
  title: 'شاي',
);

final _sqlite = SqliteException(
  extendedResultCode: 787,
  message: 'FOREIGN KEY constraint failed',
);

Matcher _failed<T>() => isA<Left<Failure, T>>().having(
  (left) => left.fold((failure) => failure, (_) => null),
  'failure',
  isA<DatabaseFailure>(),
);

void main() {
  late _MockSource source;
  late SalesRepository repository;

  setUp(() {
    source = _MockSource();
    repository = SalesRepository(local: source);
  });

  test('watchDay passes sales and turns errors into Lefts', () {
    final summaries = [
      sampleSummary(isDebt: true, paid: const Money.pounds(1000)),
    ];
    final sales = StreamController<List<SaleSummary>>();
    when(() => source.watchDay(_day)).thenAnswer((_) => sales.stream);
    final guarded = repository.watchDay(_day);
    sales
      ..add(summaries)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        Right<Failure, List<SaleSummary>>(summaries),
        _failed<List<SaleSummary>>(),
        emitsDone,
      ]),
    );
  });

  test('watchExpenses passes expenses and turns errors into Lefts', () {
    final list = [sampleExpense()];
    final expenses = StreamController<List<Expense>>();
    when(() => source.watchExpenses(_day)).thenAnswer((_) => expenses.stream);
    final guarded = repository.watchExpenses(_day);
    expenses
      ..add(list)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        Right<Failure, List<Expense>>(list),
        _failed<List<Expense>>(),
        emitsDone,
      ]),
    );
  });

  test('getCustomers returns the customers or a failure', () async {
    final customers = [sampleCustomer(phone: '01012345678')];
    when(() => source.getCustomers()).thenAnswer((_) async => customers);

    expect(
      await repository.getCustomers(),
      Right<Failure, List<Customer>>(customers),
    );

    when(() => source.getCustomers()).thenThrow(_sqlite);

    expect(await repository.getCustomers(), _failed<List<Customer>>());
  });

  test('recentExpenseTitles returns the titles or a failure', () async {
    final titles = ['شاي', 'كهربا'];
    when(() => source.recentExpenseTitles()).thenAnswer((_) async => titles);

    expect(
      await repository.recentExpenseTitles(),
      Right<Failure, List<String>>(titles),
    );

    when(() => source.recentExpenseTitles()).thenThrow(_sqlite);

    expect(await repository.recentExpenseTitles(), _failed<List<String>>());
  });

  test('add returns the sale id or a failure', () async {
    when(() => source.add(_saleDraft)).thenAnswer((_) async => 1065);

    expect(await repository.add(_saleDraft), const Right<Failure, int>(1065));

    when(() => source.add(_saleDraft)).thenThrow(_sqlite);

    expect(await repository.add(_saleDraft), _failed<int>());
  });

  test('addExpense returns the expense id or a failure', () async {
    when(() => source.addExpense(_expenseDraft)).thenAnswer((_) async => 4);

    expect(
      await repository.addExpense(_expenseDraft),
      const Right<Failure, int>(4),
    );

    when(() => source.addExpense(_expenseDraft)).thenThrow(_sqlite);

    expect(await repository.addExpense(_expenseDraft), _failed<int>());
  });

  test('updateExpense and deleteExpense return unit or a failure', () async {
    when(() => source.updateExpense(4, _expenseDraft)).thenAnswer((_) async {});
    when(() => source.deleteExpense(4)).thenAnswer((_) async {});

    expect(
      await repository.updateExpense(4, _expenseDraft),
      const Right<Failure, Unit>(unit),
    );
    expect(await repository.deleteExpense(4), const Right<Failure, Unit>(unit));

    when(() => source.updateExpense(4, _expenseDraft)).thenThrow(_sqlite);
    when(() => source.deleteExpense(4)).thenThrow(_sqlite);

    expect(await repository.updateExpense(4, _expenseDraft), _failed<Unit>());
    expect(await repository.deleteExpense(4), _failed<Unit>());
  });
}
```

`test/features/sales/sales_di_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one sales repository and data source share the app database', () {
    expect(sl<SalesRepository>(), same(sl<SalesRepository>()));
    expect(sl<SalesRepository>().local, same(sl<SalesLocalDataSource>()));
    expect(sl<SalesLocalDataSource>().db, same(sl<AppDatabase>()));
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/sales/data/sales_repository_test.dart test/features/sales/sales_di_test.dart`
Expected: a compilation error, because `lib/features/sales/data/sales_repository.dart` does not exist.

- [ ] **Step 3: Implement**

`lib/features/sales/data/sales_repository.dart`:

```dart
import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../model/customer.dart';
import '../model/expense.dart';
import '../model/expense_draft.dart';
import '../model/sale_draft.dart';
import '../model/sale_summary.dart';
import 'sales_local_data_source.dart';

class SalesRepository {
  final SalesLocalDataSource local;

  const SalesRepository({required this.local});

  Stream<Either<Failure, List<SaleSummary>>> watchDay(DateTime day) =>
      guardStream(() => local.watchDay(day));

  Stream<Either<Failure, List<Expense>>> watchExpenses(DateTime day) =>
      guardStream(() => local.watchExpenses(day));

  Future<Either<Failure, List<Customer>>> getCustomers() =>
      guard(local.getCustomers);

  Future<Either<Failure, List<String>>> recentExpenseTitles() =>
      guard(local.recentExpenseTitles);

  Future<Either<Failure, int>> add(SaleDraft draft) =>
      guard(() => local.add(draft));

  Future<Either<Failure, int>> addExpense(ExpenseDraft draft) =>
      guard(() => local.addExpense(draft));

  Future<Either<Failure, Unit>> updateExpense(int id, ExpenseDraft draft) =>
      guard(() => local.updateExpense(id, draft).then((_) => unit));

  Future<Either<Failure, Unit>> deleteExpense(int id) =>
      guard(() => local.deleteExpense(id).then((_) => unit));
}
```

`lib/features/sales/sales_di.dart`:

```dart
import '../../core/di/dependency_injection.dart';
import 'data/sales_local_data_source.dart';
import 'data/sales_repository.dart';

void initSales() {
  sl.registerLazySingleton(() => SalesLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => SalesRepository(local: sl()));
}
```

`lib/core/di/dependency_injection.dart`, two edits. Replace

```dart
import '../../features/products/products_di.dart';
```

with

```dart
import '../../features/products/products_di.dart';
import '../../features/sales/sales_di.dart';
```

and replace

```dart
  initProducts();
}
```

with

```dart
  initProducts();
  initSales();
}
```

`test/support/sales.dart` (Task 5's file), two edits. Replace the first three imports

```dart
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/sales/model/customer.dart';
```

with

```dart
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/customer.dart';
```

and append at the end of the file, as `test/support/products.dart` ends with `MockProductsRepository`:

```dart

class MockSalesRepository extends Mock implements SalesRepository {}
```

- [ ] **Step 4: Run the tests and the analyzer**

Run: `flutter test test/features/sales/ test/features/products/products_di_test.dart`
Expected: all pass; the repository test adds 7 and the DI test 1.

Run: `flutter analyze`
Expected: `No issues found!` This also compiles `MockSalesRepository` before Tasks 10 to 15 use it.

- [ ] **Step 5: Format and commit**

```bash
dart format lib/features/sales/data/sales_repository.dart lib/features/sales/sales_di.dart lib/core/di/dependency_injection.dart test/features/sales/data/sales_repository_test.dart test/features/sales/sales_di_test.dart test/support/sales.dart
git add lib/features/sales/data/sales_repository.dart lib/features/sales/sales_di.dart lib/core/di/dependency_injection.dart test/features/sales/data/sales_repository_test.dart test/features/sales/sales_di_test.dart test/support/sales.dart
git commit -m "Add the sales repository and register sales in DI" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 9: 02's pieces — `sale_text.dart`, `DayNavigator`, `SaleTile`, `ExpenseTile`

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`)
- Create: `lib/features/sales/view/widgets/sale_text.dart`, `day_navigator.dart`, `sale_tile.dart`, `expense_tile.dart`
- Test: `test/features/sales/view/widgets/sale_text_test.dart`, `day_navigator_test.dart`, `sale_tile_test.dart`, `expense_tile_test.dart`

**Interfaces:**
- Consumes: `SaleSummary` (`id`, `customerName`, `createdAt`, `total`, `isDebt`, `paid`, `remaining`, `lineCount`) and
  `Expense` (`spentAt`, `amount`, `title`) from Task 5; `sampleSummary`, `sampleExpense` in `test/support/sales.dart`
  (Task 5: `sampleSummary()` is invoice 1065, محمد فتحي, 3,090, 15:40 on 25 Sep 2026, two lines, cash;
  `sampleExpense()` is شاي وقهوة, 50, 11:20); `AppFormat.time` (Task 1); `AppFormat.date`, `AppFormat.dayMonth`,
  `AppFormat.money`; `AppListTile`, `CustomBadge`, `MoneyText(inlineStyle:)`, `SectionCard`,
  `CustomIconButton(style: CustomIconButtonStyle.neutral)`.
- Produces:
  - `enum SaleBadge { cash, debt, partial }`;
  - `extension SaleSummaryText on SaleSummary` with `SaleBadge get badge`, `String badgeLabel(AppLocalizations l10n)`,
    `String subtitle(AppLocalizations l10n, String languageCode)` («فاتورة 1065 · 3:40 م»),
    `String? paidLine(AppLocalizations l10n)` («مدفوع 1,000 · باقي 2,090», only when `badge == SaleBadge.partial`),
    `String linesLabel(AppLocalizations l10n)` («صنف واحد», «صنفين», «3 أصناف»). Task 13 adds `SaleLineText`,
    `shortageNote` and `shortageAmount` to this file;
  - `DayNavigator({required DateTime day, required DateTime today, required VoidCallback onPrevious, required VoidCallback onNext})`;
  - `SaleTile({required SaleSummary sale})` — no tap, no chevron;
  - `ExpenseTile({required Expense expense, required VoidCallback onTap})` — with the chevron;
  - l10n keys `saleBadgeCash`, `saleBadgeDebt`, `saleBadgePartial`, `saleSubtitle(int number, String time)`,
    `salePaidLine(String paid, String remaining)`, `saleLines(int count)`, `dayToday`, `dayYesterday`, `previousDay`,
    `nextDay`, `expenseUntitled`.

The badge follows D10: كاش (info) for a cash sale, آجل (warning) with nothing paid, آجل جزئي (warning) once
something is paid. The tone is the tile's choice, so `sale_text.dart` stays text only, like `product_text.dart`.
`DayNavigator` takes `today` instead of the spec's `isToday` so it can also say «امبارح».

- [ ] **Step 1: Add the strings**

`lib/l10n/arb/app_ar.arb`: Task 1 leaves `notThisOne` the last entry. Replace

```json
  "@notThisOne": { "description": "Dismisses the match banner" }
}
```

with

```json
  "@notThisOne": { "description": "Dismisses the match banner" },
  "saleBadgeCash": "كاش",
  "@saleBadgeCash": { "description": "Badge on an invoice paid in cash" },
  "saleBadgeDebt": "آجل",
  "@saleBadgeDebt": { "description": "Badge on a deferred invoice with nothing paid yet" },
  "saleBadgePartial": "آجل جزئي",
  "@saleBadgePartial": { "description": "Badge on a deferred invoice that is partly paid" },
  "saleSubtitle": "فاتورة {number} · {time}",
  "@saleSubtitle": {
    "description": "Invoice number and time under the customer's name on the sales tab",
    "placeholders": { "number": { "type": "int" }, "time": { "type": "String", "example": "3:40 م" } }
  },
  "salePaidLine": "مدفوع {paid} · باقي {remaining}",
  "@salePaidLine": {
    "description": "What a partly paid invoice has paid and still owes",
    "placeholders": { "paid": { "type": "String", "example": "1,000" }, "remaining": { "type": "String", "example": "2,090" } }
  },
  "saleLines": "{count, plural, =0{0 صنف} =1{صنف واحد} =2{صنفين} few{{count} أصناف} many{{count} صنف} other{{count} صنف}}",
  "@saleLines": {
    "description": "How many lines an invoice has",
    "placeholders": { "count": { "type": "int" } }
  },
  "dayToday": "النهارده",
  "@dayToday": { "description": "Day navigator title for today" },
  "dayYesterday": "امبارح",
  "@dayYesterday": { "description": "Day navigator title for yesterday" },
  "previousDay": "اليوم اللي قبله",
  "@previousDay": { "description": "Tooltip of the day navigator's previous-day button" },
  "nextDay": "اليوم اللي بعده",
  "@nextDay": { "description": "Tooltip of the day navigator's next-day button" },
  "expenseUntitled": "مصروف",
  "@expenseUntitled": { "description": "Name of an expense saved without a description" }
}
```

`lib/l10n/arb/app_en.arb`: replace

```json
  "notThisOne": "No, a new product"
}
```

with

```json
  "notThisOne": "No, a new product",
  "saleBadgeCash": "Cash",
  "saleBadgeDebt": "Deferred",
  "saleBadgePartial": "Part paid",
  "saleSubtitle": "Invoice {number} · {time}",
  "salePaidLine": "Paid {paid} · {remaining} left",
  "saleLines": "{count, plural, =1{1 item} other{{count} items}}",
  "dayToday": "Today",
  "dayYesterday": "Yesterday",
  "previousDay": "Previous day",
  "nextDay": "Next day",
  "expenseUntitled": "Expense"
}
```

An `int` placeholder without a `format` is interpolated with `toString()` (gen-l10n formats a number only when
`format` is set), so the invoice number prints `1065`, never `1,065`.

Run: `flutter gen-l10n`

- [ ] **Step 2: Write the failing tests**

`test/features/sales/view/widgets/sale_text_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/view/widgets/sale_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/sales.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  setUpAll(() async {
    await initializeDateFormatting();
  });

  final cash = sampleSummary(
    id: 1064,
    total: const Money.pounds(950),
    lineCount: 1,
  );
  final debt = sampleSummary(id: 1062, isDebt: true, plate: 'ن ص ق 7310');
  final partial = sampleSummary(
    isDebt: true,
    plate: 'ن ص ق 7310',
    paid: const Money.pounds(1000),
  );

  test('the badge follows how the invoice was paid', () {
    expect(
      [cash.badge, debt.badge, partial.badge],
      [SaleBadge.cash, SaleBadge.debt, SaleBadge.partial],
    );
    expect(
      [cash.badgeLabel(ar), debt.badgeLabel(ar), partial.badgeLabel(ar)],
      ['كاش', 'آجل', 'آجل جزئي'],
    );
    expect(
      [cash.badgeLabel(en), debt.badgeLabel(en), partial.badgeLabel(en)],
      ['Cash', 'Deferred', 'Part paid'],
    );
  });

  test('the subtitle carries the invoice number without # and the time', () {
    expect(partial.subtitle(ar, 'ar'), 'فاتورة 1065 · 3:40 م');
    expect(partial.subtitle(en, 'en'), 'Invoice 1065 · 3:40 PM');
    expect(
      sampleSummary(
        createdAt: DateTime(2026, 9, 25, 11, 10),
      ).subtitle(ar, 'ar'),
      'فاتورة 1065 · 11:10 ص',
    );
  });

  test('only a part-paid invoice has a paid line', () {
    expect(partial.paidLine(ar), 'مدفوع 1,000 · باقي 2,090');
    expect(partial.paidLine(en), 'Paid 1,000 · 2,090 left');
    expect(cash.paidLine(ar), isNull);
    expect(debt.paidLine(ar), isNull);
  });

  test('the line count takes the Arabic plural forms', () {
    String lines(int count) => sampleSummary(lineCount: count).linesLabel(ar);

    expect(lines(1), 'صنف واحد');
    expect(lines(2), 'صنفين');
    expect(lines(3), '3 أصناف');
    expect(lines(11), '11 صنف');
    expect(sampleSummary(lineCount: 1).linesLabel(en), '1 item');
    expect(sampleSummary().linesLabel(en), '2 items');
  });
}
```

`test/features/sales/view/widgets/day_navigator_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/sales/view/widgets/day_navigator.dart';

import '../../../../support/pump_app.dart';

final _today = DateTime(2026, 9, 25);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Future<List<String>> pump(
    WidgetTester tester,
    DateTime day, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final taps = <String>[];
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 288,
          child: DayNavigator(
            day: day,
            today: _today,
            onPrevious: () => taps.add('previous'),
            onNext: () => taps.add('next'),
          ),
        ),
        locale: locale,
        textScale: textScale,
      ),
    );
    return taps;
  }

  IconButton arrow(WidgetTester tester, IconData icon) =>
      tester.widget(find.widgetWithIcon(IconButton, icon));

  testWidgets('today reads «النهارده» over the full date and stops there', (
    tester,
  ) async {
    final taps = await pump(tester, _today);

    expect(find.text('النهارده'), findsOneWidget);
    expect(find.text('الجمعة 25 سبتمبر 2026'), findsOneWidget);
    expect(arrow(tester, AppIcons.forward).onPressed, isNull);

    await tester.tap(find.byTooltip('اليوم اللي قبله'));
    expect(taps, ['previous']);
    await expectMeetsGuidelines(tester);
  });

  testWidgets('yesterday reads «امبارح» and goes both ways', (tester) async {
    final taps = await pump(tester, DateTime(2026, 9, 24));

    expect(find.text('امبارح'), findsOneWidget);
    expect(find.text('الخميس 24 سبتمبر 2026'), findsOneWidget);

    await tester.tap(find.byTooltip('اليوم اللي قبله'));
    await tester.tap(find.byTooltip('اليوم اللي بعده'));
    expect(taps, ['previous', 'next']);
  });

  testWidgets('an earlier day reads its day and month', (tester) async {
    await pump(tester, DateTime(2026, 9, 23));

    expect(find.text('23 سبتمبر'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets(
      'holds at 320 wide and 1.3x text, previous at the start, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(
          tester,
          DateTime(2026, 9, 24),
          locale: locale,
          textScale: 1.3,
        );

        final previous = tester.getCenter(find.byIcon(AppIcons.back)).dx;
        final next = tester.getCenter(find.byIcon(AppIcons.forward)).dx;
        expect(
          locale.languageCode == 'ar' ? previous > next : previous < next,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
```

`test/features/sales/view/widgets/sale_tile_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/sale_summary.dart';
import 'package:oil/features/sales/view/widgets/sale_tile.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

final _partial = sampleSummary(
  isDebt: true,
  plate: 'ن ص ق 7310',
  paid: const Money.pounds(1000),
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Widget tile(
    SaleSummary sale, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(width: 288, child: SaleTile(sale: sale)),
    locale: locale,
    textScale: textScale,
  );

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  testWidgets(
    'a part-paid invoice shows its badge, the paid line, the items and the total',
    (tester) async {
      await tester.pumpWidget(tile(_partial));

      expect(find.text('محمد فتحي'), findsOneWidget);
      expect(colorOf(tester, 'آجل جزئي'), AppColors.amber700);
      expect(find.text('فاتورة 1065 · 3:40 م'), findsOneWidget);
      expect(colorOf(tester, 'مدفوع 1,000 · باقي 2,090'), AppColors.amber700);
      expect(find.text('صنفين'), findsOneWidget);
      expect(find.text('3,090 ج.م'), findsOneWidget);
      expect(find.byIcon(AppIcons.forward), findsNothing);
      await expectMeetsGuidelines(tester);
    },
  );

  testWidgets('a cash invoice has a blue badge and no paid line', (
    tester,
  ) async {
    await tester.pumpWidget(
      tile(
        sampleSummary(
          id: 1064,
          customerName: 'محمود عبد الله',
          createdAt: DateTime(2026, 9, 25, 14, 15),
          total: const Money.pounds(950),
          lineCount: 1,
        ),
      ),
    );

    expect(colorOf(tester, 'كاش'), AppColors.blue700);
    expect(find.text('فاتورة 1064 · 2:15 م'), findsOneWidget);
    expect(find.textContaining('مدفوع'), findsNothing);
    expect(find.text('صنف واحد'), findsOneWidget);
    expect(find.text('950 ج.م'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        tile(
          sampleSummary(
            customerName: 'شركة النيل للنقل والتوريدات العامة',
            total: const Money.pounds(123450),
            isDebt: true,
            plate: 'ن ص ق 7310',
            paid: const Money.pounds(45000),
          ),
          locale: locale,
          textScale: 1.3,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}
```

`test/features/sales/view/widgets/expense_tile_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/view/widgets/expense_tile.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Widget tile(
    Expense expense, {
    VoidCallback? onTap,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(
      width: 288,
      child: ExpenseTile(expense: expense, onTap: onTap ?? () {}),
    ),
    locale: locale,
    textScale: textScale,
  );

  testWidgets(
    'shows the title, the time and a red amount, and opens on a tap',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(tile(sampleExpense(), onTap: () => taps++));

      expect(find.text('شاي وقهوة'), findsOneWidget);
      expect(find.text('11:20 ص'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('50 ج.م')).style!.color,
        AppColors.red700,
      );
      expect(find.byIcon(AppIcons.forward), findsOneWidget);

      await tester.tap(find.text('شاي وقهوة'));
      expect(taps, 1);
      await expectMeetsGuidelines(tester);
    },
  );

  testWidgets('an untitled expense reads «مصروف», and "Expense" in English', (
    tester,
  ) async {
    await tester.pumpWidget(tile(sampleExpense(title: null)));
    expect(find.text('مصروف'), findsOneWidget);

    await tester.pumpWidget(
      tile(sampleExpense(title: null), locale: AppLocales.english),
    );
    expect(find.text('Expense'), findsOneWidget);
    expect(find.text('11:20 AM'), findsOneWidget);
    expect(find.text('50 EGP'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        tile(
          sampleExpense(title: 'مواصلات بضاعة من المخزن الرئيسي للمحل'),
          locale: locale,
          textScale: 1.3,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/sales/view/widgets/`
Expected: compilation errors — `sale_text.dart`, `day_navigator.dart`, `sale_tile.dart` and `expense_tile.dart` do
not exist.

- [ ] **Step 4: Implement**

`lib/features/sales/view/widgets/sale_text.dart`:

```dart
import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/sale_summary.dart';

enum SaleBadge { cash, debt, partial }

extension SaleSummaryText on SaleSummary {
  SaleBadge get badge {
    if (!isDebt) return SaleBadge.cash;
    return paid.isZero ? SaleBadge.debt : SaleBadge.partial;
  }

  String badgeLabel(AppLocalizations l10n) => switch (badge) {
    SaleBadge.cash => l10n.saleBadgeCash,
    SaleBadge.debt => l10n.saleBadgeDebt,
    SaleBadge.partial => l10n.saleBadgePartial,
  };

  String subtitle(AppLocalizations l10n, String languageCode) =>
      l10n.saleSubtitle(id, AppFormat.time(createdAt, languageCode));

  String? paidLine(AppLocalizations l10n) => badge == SaleBadge.partial
      ? l10n.salePaidLine(AppFormat.money(paid), AppFormat.money(remaining))
      : null;

  String linesLabel(AppLocalizations l10n) => l10n.saleLines(lineCount);
}
```

`lib/features/sales/view/widgets/day_navigator.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/custom_icon_button.dart';
import '../../../../core/widgets/section_card.dart';

class DayNavigator extends StatelessWidget {
  final DateTime day;
  final DateTime today;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const DayNavigator({
    super.key,
    required this.day,
    required this.today,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final isToday = DateUtils.isSameDay(day, today);
    final title = isToday
        ? l10n.dayToday
        : DateUtils.isSameDay(day, DateUtils.addDaysToDate(today, -1))
        ? l10n.dayYesterday
        : AppFormat.dayMonth(day, context.locale);
    return SectionCard(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      child: Row(
        children: [
          CustomIconButton(
            icon: AppIcons.back,
            tooltip: l10n.previousDay,
            style: CustomIconButtonStyle.neutral,
            onTap: onPrevious,
          ),
          Expanded(
            child: MergeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TS.bold15.copyWith(color: scheme.onSurface),
                  ),
                  Text(
                    AppFormat.date(day, context.locale),
                    textAlign: TextAlign.center,
                    style: TS.regular12.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          CustomIconButton(
            icon: AppIcons.forward,
            tooltip: l10n.nextDay,
            style: CustomIconButtonStyle.neutral,
            onTap: isToday ? null : onNext,
          ),
        ],
      ),
    );
  }
}
```

`AppIcons.back` and `AppIcons.forward` carry `matchTextDirection`, so the previous arrow points to the start in
both languages; the `Row` lists them in logical order.

`lib/features/sales/view/widgets/sale_tile.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/money_text.dart';
import '../../model/sale_summary.dart';
import 'sale_text.dart';

class SaleTile extends StatelessWidget {
  final SaleSummary sale;

  const SaleTile({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final paid = sale.paidLine(l10n);
    return AppListTile(
      title: sale.customerName,
      badge: CustomBadge(
        text: sale.badgeLabel(l10n),
        tone: sale.badge == SaleBadge.cash ? AppTone.info : AppTone.warning,
      ),
      subtitle: sale.subtitle(l10n, context.locale),
      meta: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.s2,
        children: [
          if (paid != null)
            Text(
              paid,
              style: TS.medium12.copyWith(color: AppTone.warning.colors.color),
            ),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s2,
              children: [
                Text(
                  sale.linesLabel(l10n),
                  style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
                ),
                MoneyText(sale.total, inlineStyle: TS.bold14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

`lib/features/sales/view/widgets/expense_tile.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/money_text.dart';
import '../../model/expense.dart';

class ExpenseTile extends StatelessWidget {
  final Expense expense;
  final VoidCallback onTap;

  const ExpenseTile({super.key, required this.expense, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppListTile(
      title: expense.title ?? context.l10n.expenseUntitled,
      subtitle: AppFormat.time(expense.spentAt, context.locale),
      trailing: MoneyText(
        expense.amount,
        tone: AppTone.danger,
        inlineStyle: TS.bold14,
      ),
      onTap: onTap,
    );
  }
}
```

`ExpenseCubit` (Task 11) saves an empty description as `null`, so `title ?? expenseUntitled` covers every row.

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/sales/view/widgets/`
Expected: `+17: All tests passed!` (4 in `sale_text_test.dart`, 5 in `day_navigator_test.dart`, 4 each in the two
tile tests).

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/sales/view/widgets test/features/sales/view/widgets
git add lib/l10n lib/features/sales/view/widgets test/features/sales/view/widgets
git commit -m "Add the sales tab's invoice and expense rows and the day navigator" -m "The badge reads كاش, آجل or آجل جزئي from the allocations, and a part-paid invoice adds its paid and remaining line. The navigator says النهارده and امبارح and stops at today." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 10: `SalesCubit`

**Files:**
- Create: `lib/features/sales/view_model/sales_state.dart`, `sales_cubit.dart`
- Modify: `lib/features/sales/sales_di.dart` (Task 8), `test/features/sales/sales_di_test.dart` (Task 8)
- Test: `test/features/sales/view_model/sales_cubit_test.dart`

**Interfaces:**
- Consumes: `SalesRepository.watchDay(DateTime day)` → `Stream<Either<Failure, List<SaleSummary>>>` and
  `SalesRepository.watchExpenses(DateTime day)` → `Stream<Either<Failure, List<Expense>>>` (Task 8);
  `MockSalesRepository`, `sampleSummary`, `sampleExpense` in `test/support/sales.dart` (Tasks 5 and 8);
  `SearchText.fold`; `Money`.
- Produces:
  - `sealed class SalesState extends Equatable` with `final DateTime day; final DateTime today;`;
    `SalesLoading({required DateTime day, required DateTime today})`;
    `SalesLoaded({required DateTime day, required DateTime today, required List<SaleSummary> sales, required List<SaleSummary> matches, required List<Expense> expenses, String query = ''})`
    with `Money get total`, `Money get expensesTotal`, `int get debtCount`, all over `sales`;
    `SalesError({required DateTime day, required DateTime today, required Failure failure})`;
  - `SalesCubit({required SalesRepository repository, DateTime Function() now = DateTime.now})` with
    `final SalesRepository repository; final DateTime Function() now;`, `void watch()`, `void previousDay()`,
    `void nextDay()`, `void search(String query)`, `Future<void> close()`; the initial state is
    `SalesLoading(day: today, today: today)` with `today` the date part of `now()` at construction;
  - `sl.registerFactory(() => SalesCubit(repository: sl()))` in `initSales()`.

How it behaves:
- `today` is the date part of `now()`, taken when the Cubit is created: the first state, `SalesLoading`, already
  carries the day, so the search bar and `DayNavigator` render before any data. `day` starts at `today`. The
  contract says "on first `watch()`"; the constructor is the only place that works, because the initial state
  needs the day before `watch()` runs. `today` is then fixed for the Cubit's life (a phone left open past
  midnight keeps the earlier day as «النهارده»); refreshing it is out of this task.
- `watch()` subscribes to both streams for `state.day`. A day change does the same for the new day after emitting
  `SalesLoading` for it. The new subscriptions are made before the old ones are cancelled, all in one synchronous
  call, as `ProductsCubit.watch()` does.
- `SalesLoaded` is emitted only once both streams have delivered for the current day. A `Left` from either stream
  emits `SalesError` and forgets both lists, so the error stays until `watch()` retries.
- The query survives day changes, because `AppSearchBar` keeps its text. A match is the folded query found in the
  folded customer name, the invoice number or the plate, each checked on its own. Folding drops spaces, so one
  joined string could match across two fields.
- The metrics are getters over `sales`, the whole day, whatever the search.

- [ ] **Step 1: Write the failing test** — `test/features/sales/view_model/sales_cubit_test.dart`

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/sale_summary.dart';
import 'package:oil/features/sales/view_model/sales_cubit.dart';
import 'package:oil/features/sales/view_model/sales_state.dart';

import '../../../support/sales.dart';

final _today = DateTime(2026, 9, 25);
final _yesterday = DateTime(2026, 9, 24);

final _partial = sampleSummary(
  isDebt: true,
  plate: 'ن ص ق 7310',
  paid: const Money.pounds(1000),
);
final _cash = sampleSummary(
  id: 1064,
  customerName: 'محمود عبد الله',
  total: const Money.pounds(950),
  lineCount: 1,
);
final _nile = sampleSummary(
  id: 1062,
  customerName: 'شركة النيل للنقل',
  total: const Money.pounds(1900),
  isDebt: true,
  plate: 'ق ط ر 1234',
  lineCount: 1,
);
final _tea = sampleExpense();
final _freight = sampleExpense(
  id: 2,
  amount: const Money.pounds(100),
  title: 'مواصلات بضاعة',
);

void main() {
  late MockSalesRepository repository;
  late Map<DateTime, StreamController<Either<Failure, List<SaleSummary>>>>
  sales;
  late Map<DateTime, StreamController<Either<Failure, List<Expense>>>> expenses;
  late List<StreamController<Object>> opened;
  late SalesCubit cubit;
  late List<SalesState> states;

  setUp(() {
    repository = MockSalesRepository();
    sales = {};
    expenses = {};
    opened = [];
    when(() => repository.watchDay(any())).thenAnswer((invocation) {
      final controller = StreamController<Either<Failure, List<SaleSummary>>>();
      sales[invocation.positionalArguments.single as DateTime] = controller;
      opened.add(controller);
      return controller.stream;
    });
    when(() => repository.watchExpenses(any())).thenAnswer((invocation) {
      final controller = StreamController<Either<Failure, List<Expense>>>();
      expenses[invocation.positionalArguments.single as DateTime] = controller;
      opened.add(controller);
      return controller.stream;
    });
    cubit = SalesCubit(
      repository: repository,
      now: () => DateTime(2026, 9, 25, 15, 40),
    );
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await cubit.close();
    for (final controller in opened) {
      await controller.close();
    }
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> deliver(
    DateTime day,
    List<SaleSummary> daySales,
    List<Expense> dayExpenses,
  ) async {
    sales[day]!.add(Right(daySales));
    expenses[day]!.add(Right(dayExpenses));
    await settle();
  }

  SalesLoaded loaded() => cubit.state as SalesLoaded;

  test(
    'starts loading today from the clock, and loads once both streams deliver',
    () async {
      expect(cubit.state, SalesLoading(day: _today, today: _today));

      cubit.watch();
      verify(() => repository.watchDay(_today)).called(1);
      verify(() => repository.watchExpenses(_today)).called(1);

      sales[_today]!.add(Right([_partial]));
      await settle();
      expect(states, isEmpty);

      expenses[_today]!.add(Right([_tea]));
      await settle();
      expect(states, [
        SalesLoaded(
          day: _today,
          today: _today,
          sales: [_partial],
          matches: [_partial],
          expenses: [_tea],
        ),
      ]);
    },
  );

  test('a new sale on the stream refreshes the day', () async {
    cubit.watch();
    await deliver(_today, [_cash], const []);

    sales[_today]!.add(Right([_partial, _cash]));
    await settle();

    expect(loaded().sales, [_partial, _cash]);
  });

  test('a failing stream shows the error until watch retries', () async {
    cubit.watch();
    expenses[_today]!.add(Right([_tea]));
    sales[_today]!.add(const Left(DatabaseFailure('x')));
    await settle();

    expect(
      cubit.state,
      isA<SalesError>()
          .having((state) => state.day, 'day', _today)
          .having((state) => state.failure, 'failure', isA<DatabaseFailure>()),
    );

    expenses[_today]!.add(Right([_tea, _freight]));
    await settle();
    expect(cubit.state, isA<SalesError>());

    final failed = sales[_today]!;
    cubit.watch();

    expect(cubit.state, SalesLoading(day: _today, today: _today));
    expect(failed.hasListener, isFalse);
    await deliver(_today, [_cash], const []);
    expect(loaded().sales, [_cash]);
  });

  test(
    'the previous day swaps both streams and cancels the old ones',
    () async {
      cubit.watch();
      await deliver(_today, [_partial], [_tea]);
      final todaySales = sales[_today]!;
      final todayExpenses = expenses[_today]!;

      cubit.previousDay();

      expect(cubit.state, SalesLoading(day: _yesterday, today: _today));
      expect(todaySales.hasListener, isFalse);
      expect(todayExpenses.hasListener, isFalse);

      await deliver(_yesterday, [_cash], const []);
      expect(
        cubit.state,
        SalesLoaded(
          day: _yesterday,
          today: _today,
          sales: [_cash],
          matches: [_cash],
          expenses: const [],
        ),
      );
    },
  );

  test(
    'the next day does nothing on today and steps forward from an earlier day',
    () async {
      cubit.watch();
      cubit.nextDay();

      expect(cubit.state.day, _today);
      verify(() => repository.watchDay(any())).called(1);

      cubit.previousDay();
      cubit.nextDay();

      expect(cubit.state, SalesLoading(day: _today, today: _today));
      verify(() => repository.watchDay(_yesterday)).called(1);
      verify(() => repository.watchDay(_today)).called(1);
    },
  );

  test(
    'search folds the name and matches the invoice number and the plate',
    () async {
      cubit.watch();
      await deliver(_today, [_partial, _cash, _nile], [_tea, _freight]);

      List<SaleSummary> matches(String query) {
        cubit.search(query);
        return loaded().matches;
      }

      expect(matches('شركه  النيل'), [_nile]);
      expect(matches('محمد'), [_partial]);
      expect(matches('1064'), [_cash]);
      expect(matches('7310'), [_partial]);
      expect(matches('ق ط ر'), [_nile]);
      expect(matches(''), [_partial, _cash, _nile]);
    },
  );

  test('the metrics cover the whole day whatever the search', () async {
    cubit.watch();
    await deliver(_today, [_partial, _cash, _nile], [_tea, _freight]);

    cubit.search('1064');

    final state = loaded();
    expect(state.matches, [_cash]);
    expect(state.query, '1064');
    expect(state.total, const Money.pounds(5940));
    expect(state.debtCount, 2);
    expect(state.expensesTotal, const Money.pounds(150));
  });

  test('a search typed while loading holds across a day change', () async {
    cubit.watch();
    cubit.search('النيل');
    expect(cubit.state, isA<SalesLoading>());

    cubit.previousDay();
    await deliver(_yesterday, [_partial, _nile], const []);

    expect(loaded().matches, [_nile]);
    expect(loaded().query, 'النيل');
  });

  test('close cancels both subscriptions', () async {
    cubit.watch();
    await cubit.close();

    expect(sales[_today]!.hasListener, isFalse);
    expect(expenses[_today]!.hasListener, isFalse);
  });
}
```

Each call to `watchDay` or `watchExpenses` gets a new single-subscription controller, kept under its day, so a
cancelled subscription shows as `hasListener == false` and a retry gets a stream it can listen to. By teardown
every controller has lost its listener, so `close()` completes. mocktail already has a `DateTime` fallback for
`any()`. The `verify` calls count only unverified calls, so the last two calls in the next-day test are the
`previousDay` and `nextDay` subscriptions.

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/sales/view_model/sales_cubit_test.dart`
Expected: compilation error — `sales_cubit.dart` and `sales_state.dart` do not exist.

- [ ] **Step 3: Implement**

`lib/features/sales/view_model/sales_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/money.dart';
import '../model/expense.dart';
import '../model/sale_summary.dart';

sealed class SalesState extends Equatable {
  final DateTime day;
  final DateTime today;

  const SalesState({required this.day, required this.today});

  @override
  List<Object?> get props => [day, today];
}

final class SalesLoading extends SalesState {
  const SalesLoading({required super.day, required super.today});
}

final class SalesLoaded extends SalesState {
  final List<SaleSummary> sales;
  final List<SaleSummary> matches;
  final List<Expense> expenses;
  final String query;

  const SalesLoaded({
    required super.day,
    required super.today,
    required this.sales,
    required this.matches,
    required this.expenses,
    this.query = '',
  });

  Money get total => sales.fold(Money.zero, (sum, sale) => sum + sale.total);

  Money get expensesTotal =>
      expenses.fold(Money.zero, (sum, expense) => sum + expense.amount);

  int get debtCount => sales.where((sale) => sale.isDebt).length;

  @override
  List<Object?> get props => [...super.props, sales, matches, expenses, query];
}

final class SalesError extends SalesState {
  final Failure failure;

  const SalesError({
    required super.day,
    required super.today,
    required this.failure,
  });

  @override
  List<Object?> get props => [...super.props, failure];
}
```

`lib/features/sales/view_model/sales_cubit.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/search_text.dart';
import '../data/sales_repository.dart';
import '../model/expense.dart';
import '../model/sale_summary.dart';
import 'sales_state.dart';

class SalesCubit extends Cubit<SalesState> {
  final SalesRepository repository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, List<SaleSummary>>>? _salesSubscription;
  StreamSubscription<Either<Failure, List<Expense>>>? _expensesSubscription;
  List<SaleSummary>? _sales;
  List<Expense>? _expenses;
  String _query = '';

  SalesCubit({required this.repository, this.now = DateTime.now})
    : super(_firstState(now()));

  static SalesLoading _firstState(DateTime clock) {
    final today = DateTime(clock.year, clock.month, clock.day);
    return SalesLoading(day: today, today: today);
  }

  void watch() => _show(state.day);

  void previousDay() => _show(_shift(state.day, -1));

  void nextDay() {
    if (!state.day.isBefore(state.today)) return;
    _show(_shift(state.day, 1));
  }

  void search(String query) {
    _query = query;
    if (state is SalesLoaded) _emitLoaded();
  }

  void _show(DateTime day) {
    _sales = null;
    _expenses = null;
    final loading = SalesLoading(day: day, today: state.today);
    if (state != loading) emit(loading);
    final previousSales = _salesSubscription;
    final previousExpenses = _expensesSubscription;
    _salesSubscription = repository.watchDay(day).listen((result) {
      if (isClosed) return;
      result.fold(_fail, (sales) {
        _sales = sales;
        _emitLoaded();
      });
    });
    _expensesSubscription = repository.watchExpenses(day).listen((result) {
      if (isClosed) return;
      result.fold(_fail, (expenses) {
        _expenses = expenses;
        _emitLoaded();
      });
    });
    previousSales?.cancel();
    previousExpenses?.cancel();
  }

  void _fail(Failure failure) {
    _sales = null;
    _expenses = null;
    emit(SalesError(day: state.day, today: state.today, failure: failure));
  }

  void _emitLoaded() {
    final sales = _sales;
    final expenses = _expenses;
    if (sales == null || expenses == null) return;
    final query = SearchText.fold(_query);
    emit(
      SalesLoaded(
        day: state.day,
        today: state.today,
        sales: sales,
        matches: query.isEmpty
            ? sales
            : [
                for (final sale in sales)
                  if (_matches(sale, query)) sale,
              ],
        expenses: expenses,
        query: _query,
      ),
    );
  }

  bool _matches(SaleSummary sale, String query) => [
    sale.customerName,
    '${sale.id}',
    ?sale.plate,
  ].any((field) => SearchText.fold(field).contains(query));

  DateTime _shift(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  @override
  Future<void> close() async {
    await _salesSubscription?.cancel();
    await _expensesSubscription?.cancel();
    return super.close();
  }
}
```

`now` is an initializing formal, so the initializer list can call it; `_firstState` is static because the
initializer list has no `this`. `if (state != loading) emit(loading)` keeps the first `watch()` from emitting a
second `SalesLoading` equal to the initial state (a Cubit's first `emit` is not filtered for equality). A day is
moved with `DateTime(y, m, d ± 1)`, never `± 24 h`. The first statement of each listener is
`if (isClosed) return;`.

- [ ] **Step 4: Register the factory**

`lib/features/sales/sales_di.dart` (Task 8): replace

```dart
import 'data/sales_repository.dart';
```

with

```dart
import 'data/sales_repository.dart';
import 'view_model/sales_cubit.dart';
```

and replace

```dart
  sl.registerLazySingleton(() => SalesRepository(local: sl()));
}
```

with

```dart
  sl.registerLazySingleton(() => SalesRepository(local: sl()));
  sl.registerFactory(() => SalesCubit(repository: sl()));
}
```

`test/features/sales/sales_di_test.dart` (Task 8): replace

```dart
import 'package:oil/features/sales/data/sales_repository.dart';
```

with

```dart
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/view_model/sales_cubit.dart';
```

and append inside `main()`, after the existing test:

```dart
  test('every sales tab gets its own SalesCubit on the shared repository', () {
    final first = sl<SalesCubit>();
    final second = sl<SalesCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
    expect(first.repository, same(sl<SalesRepository>()));
  });
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/sales/view_model/sales_cubit_test.dart test/features/sales/sales_di_test.dart`
Expected: `+11: All tests passed!` (9 Cubit tests, 2 DI tests).

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/sales/view_model lib/features/sales/sales_di.dart test/features/sales/view_model test/features/sales/sales_di_test.dart
git add lib/features/sales/view_model lib/features/sales/sales_di.dart test/features/sales/view_model/sales_cubit_test.dart test/features/sales/sales_di_test.dart
git commit -m "Add SalesCubit: a day's invoices and expenses, live, with search" -m "Both streams are swapped together on a day change, the day loads once both have delivered, and the metrics cover the whole day whatever the search. Every state carries the shown day and today." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 11: `ExpenseCubit` and the expense sheet (02b)

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`)
- Create: `lib/features/sales/view_model/expense_state.dart`, `expense_cubit.dart`, `lib/features/sales/view/widgets/expense_sheet.dart`
- Modify: `lib/features/sales/sales_di.dart`, `test/features/sales/sales_di_test.dart`
- Test: `test/features/sales/view_model/expense_cubit_test.dart`, `test/features/sales/view/widgets/expense_sheet_test.dart`

**Interfaces:**
- Consumes: `SalesRepository.recentExpenseTitles()` → `Future<Either<Failure, List<String>>>`,
  `addExpense(ExpenseDraft)` → `Future<Either<Failure, int>>`, `updateExpense(int id, ExpenseDraft)` and
  `deleteExpense(int id)` → `Future<Either<Failure, Unit>>` (Task 8); `Expense`, `ExpenseDraft` (Task 5);
  `MockSalesRepository`, `sampleExpense` (Tasks 5 and 8); `DigitsInputFormatter.wholeNumber` (Task 1);
  `CustomNumericInput(emphasized:)` (Task 2); `CustomTextInput`, `ChoiceChips`, `FormFooter`, `AppBottomSheet`,
  `showAppBottomSheet`, `CustomSnackBar`, `FieldError`, `Failure.localized`, `AppFormat.date`, `sl`.
- Produces:
  - `enum ExpenseField { amount }`; `enum ExpenseStatus { editing, inProgress, saved, deleted, failed }`;
  - `ExpenseState({required DateTime day, Expense? expense, String amount = '', String title = '', List<String> titles = const [], Map<ExpenseField, FieldError> errors = const {}, ExpenseStatus status = ExpenseStatus.editing, Failure? failure})`
    with `bool get isEditing`, `bool get isBusy`, `ExpenseState copyWith({String? amount, String? title, List<String>? titles, Map<ExpenseField, FieldError>? errors, ExpenseStatus? status, Failure? Function()? failure})`;
  - `ExpenseCubit({required SalesRepository repository, DateTime Function() now = DateTime.now})` with
    `final SalesRepository repository; final DateTime Function() now;`,
    `Future<void> start(DateTime day, [Expense? expense])`, `void amountChanged(String text)`,
    `void titleChanged(String text)`, `Future<void> submit()`, `Future<void> delete()`;
  - `enum ExpenseOutcome { saved, deleted }` and
    `Future<ExpenseOutcome?> showExpenseSheet(BuildContext context, {required DateTime day, Expense? expense})`,
    both in `expense_sheet.dart`;
  - `sl.registerFactory(() => ExpenseCubit(repository: sl()))` in `initSales()`;
  - l10n keys `newExpense`, `editExpense`, `expenseSheetDay(String date)`, `expenseAmount`, `expenseTitle`,
    `expenseUsedBefore`, `expenseUntitledHint`, `saveExpense`, and two generic keys for any sheet opened to
    edit something: **`saveEdit`** («حفظ التعديل» / "Save changes") and **`delete`** («حذف» / "Delete"), which
    Task 14's add-item sheet reuses in edit mode.

How it behaves:
- `start(day, [expense])` emits the seeded state before its first `await`, so the sheet's controllers, created in
  `initState`, read the expense's amount (whole pounds) and title. It then loads the recent titles; a failed read
  leaves `titles` empty and the chips out, with no failure shown.
- The amount is required, whole pounds, above 0: empty → `FieldError.required`; anything
  `DigitsInputFormatter.wholeNumber` cannot read, or 0 → `FieldError.invalidNumber`. Typing clears the error.
- A new expense is spent on the shown day at the current clock time; an edit keeps its `spentAt`. A blank
  description is saved as `null`, and 02 shows «مصروف».
- Every write emits `inProgress` first; `submit()` and `delete()` do nothing while busy, and `delete()` nothing
  for a new expense. The setters ignore an unchanged value, so a chip writing the controller does not echo.
- The sheet's `BlocListener` pops with `saved` or `deleted`, or shows the localized failure and stays. The Cubit's
  initial `day` is `now()`; `start` replaces it before the sheet builds.

- [ ] **Step 1: Add the strings**

`lib/l10n/arb/app_ar.arb`: Task 9 leaves `expenseUntitled` the last entry. Replace

```json
  "@expenseUntitled": { "description": "Name of an expense saved without a description" }
}
```

with

```json
  "@expenseUntitled": { "description": "Name of an expense saved without a description" },
  "newExpense": "مصروف جديد",
  "@newExpense": { "description": "Title of the expense sheet when adding one" },
  "editExpense": "تعديل المصروف",
  "@editExpense": { "description": "Title of the expense sheet when editing one" },
  "expenseSheetDay": "{date} · بيتسجل على اليوم المعروض",
  "@expenseSheetDay": {
    "description": "Subtitle of the expense sheet: the day shown on the sales tab, which the expense is recorded on",
    "placeholders": { "date": { "type": "String", "example": "الجمعة 25 سبتمبر 2026" } }
  },
  "expenseAmount": "المبلغ",
  "@expenseAmount": { "description": "Amount field of an expense" },
  "expenseTitle": "الوصف",
  "@expenseTitle": { "description": "Optional description field of an expense" },
  "expenseUsedBefore": "اتكتب قبل كده",
  "@expenseUsedBefore": { "description": "Label over the chips of recent expense descriptions" },
  "expenseUntitledHint": "لو الوصف فاضي هيتسجل «مصروف»",
  "@expenseUntitledHint": { "description": "Note under the description: an empty one is saved as «مصروف»" },
  "saveExpense": "حفظ المصروف",
  "@saveExpense": { "description": "Saves a new expense" },
  "saveEdit": "حفظ التعديل",
  "@saveEdit": { "description": "Saves the changes in a sheet opened to edit something" },
  "delete": "حذف",
  "@delete": { "description": "Deletes the thing a sheet was opened to edit" }
}
```

`lib/l10n/arb/app_en.arb`: replace

```json
  "expenseUntitled": "Expense"
}
```

with

```json
  "expenseUntitled": "Expense",
  "newExpense": "New expense",
  "editExpense": "Edit expense",
  "expenseSheetDay": "{date} · recorded on the day shown",
  "expenseAmount": "Amount",
  "expenseTitle": "Description",
  "expenseUsedBefore": "Used before",
  "expenseUntitledHint": "Left empty, it is saved as “Expense”",
  "saveExpense": "Save expense",
  "saveEdit": "Save changes",
  "delete": "Delete"
}
```

Run: `flutter gen-l10n`

- [ ] **Step 2: Write the failing tests**

`test/features/sales/view_model/expense_cubit_test.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/view_model/expense_cubit.dart';
import 'package:oil/features/sales/view_model/expense_state.dart';

import '../../../support/sales.dart';

final _day = DateTime(2026, 9, 25);

void main() {
  late MockSalesRepository repository;
  late ExpenseCubit cubit;
  late List<ExpenseStatus> statuses;

  setUpAll(
    () =>
        registerFallbackValue(ExpenseDraft(spentAt: _day, amount: Money.zero)),
  );

  setUp(() {
    repository = MockSalesRepository();
    when(
      () => repository.recentExpenseTitles(),
    ).thenAnswer((_) async => const Right(['شاي وقهوة', 'مواصلات بضاعة']));
    cubit = ExpenseCubit(
      repository: repository,
      now: () => DateTime(2026, 10, 8, 15, 40, 12),
    );
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a new expense starts empty and loads the recent titles', () async {
    await cubit.start(_day);

    expect(
      cubit.state,
      ExpenseState(day: _day, titles: const ['شاي وقهوة', 'مواصلات بضاعة']),
    );
    expect(cubit.state.isEditing, isFalse);
  });

  test(
    'a failed title read leaves the chips out and the form usable',
    () async {
      when(
        () => repository.recentExpenseTitles(),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));

      await cubit.start(_day);

      expect(cubit.state, ExpenseState(day: _day));
    },
  );

  test('editing seeds the amount in whole pounds and the title', () async {
    await cubit.start(_day, sampleExpense());

    expect(cubit.state.isEditing, isTrue);
    expect((cubit.state.amount, cubit.state.title), ('50', 'شاي وقهوة'));
  });

  test('the amount is required, a whole number and above zero', () async {
    await cubit.start(_day);

    await cubit.submit();
    expect(cubit.state.errors, {ExpenseField.amount: FieldError.required});

    for (final text in ['0', '12a', '1.5']) {
      cubit.amountChanged(text);
      await cubit.submit();
      expect(cubit.state.errors, {
        ExpenseField.amount: FieldError.invalidNumber,
      }, reason: text);
    }
    verifyNever(() => repository.addExpense(any()));
  });

  test('typing clears the amount error', () async {
    await cubit.start(_day);
    await cubit.submit();

    cubit.amountChanged('5');

    expect(cubit.state.errors, isEmpty);
  });

  test(
    'a new expense saves on the shown day at the current time, trimmed',
    () async {
      when(
        () => repository.addExpense(any()),
      ).thenAnswer((_) async => const Right(3));
      await cubit.start(_day);
      cubit.amountChanged('1,500');
      cubit.titleChanged('  كهربا ');

      await cubit.submit();
      await settle();

      verify(
        () => repository.addExpense(
          ExpenseDraft(
            spentAt: DateTime(2026, 9, 25, 15, 40, 12),
            amount: const Money.pounds(1500),
            title: 'كهربا',
          ),
        ),
      ).called(1);
      expect(
        statuses,
        containsAllInOrder([ExpenseStatus.inProgress, ExpenseStatus.saved]),
      );
    },
  );

  test('a blank description is saved as none', () async {
    when(
      () => repository.addExpense(any()),
    ).thenAnswer((_) async => const Right(3));
    await cubit.start(_day);
    cubit.amountChanged('50');
    cubit.titleChanged('   ');

    await cubit.submit();

    verify(
      () => repository.addExpense(
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 15, 40, 12),
          amount: const Money.pounds(50),
        ),
      ),
    ).called(1);
  });

  test('an edit keeps the expense time', () async {
    when(
      () => repository.updateExpense(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    await cubit.start(_day, sampleExpense());
    cubit.amountChanged('75');

    await cubit.submit();

    verify(
      () => repository.updateExpense(
        1,
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money.pounds(75),
          title: 'شاي وقهوة',
        ),
      ),
    ).called(1);
    verifyNever(() => repository.addExpense(any()));
    expect(cubit.state.status, ExpenseStatus.saved);
  });

  test('delete removes the expense being edited', () async {
    when(
      () => repository.deleteExpense(1),
    ).thenAnswer((_) async => const Right(unit));
    await cubit.start(_day, sampleExpense());

    await cubit.delete();
    await settle();

    verify(() => repository.deleteExpense(1)).called(1);
    expect(
      statuses,
      containsAllInOrder([ExpenseStatus.inProgress, ExpenseStatus.deleted]),
    );
  });

  test('delete does nothing for a new expense', () async {
    await cubit.start(_day);

    await cubit.delete();

    verifyNever(() => repository.deleteExpense(any()));
  });

  test('a second tap while saving, or after, saves once', () async {
    final saving = Completer<Either<Failure, int>>();
    when(() => repository.addExpense(any())).thenAnswer((_) => saving.future);
    await cubit.start(_day);
    cubit.amountChanged('50');

    final first = cubit.submit();
    await cubit.submit();
    saving.complete(const Right(3));
    await first;
    await cubit.submit();

    verify(() => repository.addExpense(any())).called(1);
  });

  test(
    'a failed save keeps the input, and a second failure fires again',
    () async {
      when(
        () => repository.addExpense(any()),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
      await cubit.start(_day);
      cubit.amountChanged('50');

      await cubit.submit();
      await cubit.submit();
      await settle();

      expect(
        statuses.where((status) => status == ExpenseStatus.failed),
        hasLength(2),
      );
      expect(cubit.state.amount, '50');
      expect(cubit.state.failure, isA<DatabaseFailure>());
    },
  );
}
```

`test/features/sales/view/widgets/expense_sheet_test.dart`:

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/view/widgets/expense_sheet.dart';
import 'package:oil/features/sales/view_model/expense_cubit.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

final _day = DateTime(2026, 9, 25);

Finder _field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(CustomTextInput),
  ),
  matching: find.byType(TextField),
);

void main() {
  late MockSalesRepository repository;
  late List<ExpenseOutcome?> outcomes;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
    registerFallbackValue(ExpenseDraft(spentAt: _day, amount: Money.zero));
  });

  setUp(() async {
    repository = MockSalesRepository();
    when(() => repository.recentExpenseTitles()).thenAnswer(
      (_) async => const Right(['شاي وقهوة', 'مواصلات بضاعة', 'كهربا', 'أكل']),
    );
    outcomes = [];
    await sl.reset();
    sl.registerFactory(
      () => ExpenseCubit(
        repository: repository,
        now: () => DateTime(2026, 9, 25, 15, 40),
      ),
    );
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    Expense? expense,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => outcomes.add(
              await showExpenseSheet(context, day: _day, expense: expense),
            ),
            child: const Text('افتح'),
          ),
        ),
        locale: locale,
        textScale: textScale,
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
  }

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(_field(label)).controller!.text;

  testWidgets('a new expense shows the day and the recent titles, and saves', (
    tester,
  ) async {
    when(
      () => repository.addExpense(any()),
    ).thenAnswer((_) async => const Right(3));
    await open(tester);

    expect(find.text('مصروف جديد'), findsOneWidget);
    expect(
      find.text('الجمعة 25 سبتمبر 2026 · بيتسجل على اليوم المعروض'),
      findsOneWidget,
    );
    expect(find.text('اتكتب قبل كده'), findsOneWidget);
    expect(find.text('لو الوصف فاضي هيتسجل «مصروف»'), findsOneWidget);
    expect(find.text('حذف'), findsNothing);

    await tester.enterText(_field('المبلغ'), '50');
    await tester.tap(find.text('شاي وقهوة'));
    await tester.pump();
    expect(textOf(tester, 'الوصف'), 'شاي وقهوة');

    await tester.tap(find.text('حفظ المصروف'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addExpense(
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 15, 40),
          amount: const Money.pounds(50),
          title: 'شاي وقهوة',
        ),
      ),
    ).called(1);
    expect(outcomes, [ExpenseOutcome.saved]);
    expect(find.text('مصروف جديد'), findsNothing);
  });

  testWidgets('an empty amount stays open and says it is required', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('حفظ المصروف'));
    await tester.pump();

    expect(find.text('مطلوب'), findsOneWidget);
    expect(find.text('مصروف جديد'), findsOneWidget);
    verifyNever(() => repository.addExpense(any()));
  });

  testWidgets('editing shows the expense and deletes it', (tester) async {
    when(
      () => repository.deleteExpense(1),
    ).thenAnswer((_) async => const Right(unit));
    await open(tester, expense: sampleExpense());

    expect(find.text('تعديل المصروف'), findsOneWidget);
    expect(textOf(tester, 'المبلغ'), '50');
    expect(textOf(tester, 'الوصف'), 'شاي وقهوة');
    expect(find.text('حفظ التعديل'), findsOneWidget);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    verify(() => repository.deleteExpense(1)).called(1);
    expect(outcomes, [ExpenseOutcome.deleted]);
  });

  testWidgets('an edit saves through the update and keeps its time', (
    tester,
  ) async {
    when(
      () => repository.updateExpense(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    await open(tester, expense: sampleExpense());

    await tester.enterText(_field('المبلغ'), '75');
    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();

    verify(
      () => repository.updateExpense(
        1,
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money.pounds(75),
          title: 'شاي وقهوة',
        ),
      ),
    ).called(1);
    expect(outcomes, [ExpenseOutcome.saved]);
  });

  testWidgets('a failed save shows the failure and stays open', (tester) async {
    when(
      () => repository.addExpense(any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.enterText(_field('المبلغ'), '50');
    await tester.tap(find.text('حفظ المصروف'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('مصروف جديد'), findsOneWidget);
    expect(outcomes, isEmpty);
    await settleSnackBar(tester);
  });

  testWidgets('without recent titles the chips are left out', (tester) async {
    when(
      () => repository.recentExpenseTitles(),
    ).thenAnswer((_) async => const Right([]));
    await open(tester);

    expect(find.text('اتكتب قبل كده'), findsNothing);
    expect(find.text('لو الوصف فاضي هيتسجل «مصروف»'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final arabic = locale.languageCode == 'ar';
      await open(
        tester,
        expense: sampleExpense(),
        locale: locale,
        textScale: 1.3,
      );
      await tester.enterText(_field(arabic ? 'المبلغ' : 'Amount'), '');
      await tester.tap(find.text(arabic ? 'حفظ التعديل' : 'Save changes'));
      await tester.pump();

      expect(find.text(arabic ? 'مطلوب' : 'Required'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
```

The launcher builds its sheet's Cubit from `sl` (D7), so each test registers an `ExpenseCubit` factory over a
mock repository and a fixed clock, and `sl.reset()` clears it. The finder `_field(label)` goes through the
`CustomTextInput` that draws the label, so it never picks up another text field.

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/sales/view_model/expense_cubit_test.dart test/features/sales/view/widgets/expense_sheet_test.dart`
Expected: compilation errors — `expense_cubit.dart`, `expense_state.dart` and `expense_sheet.dart` do not exist.

- [ ] **Step 4: Implement**

`lib/features/sales/view_model/expense_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../model/expense.dart';

enum ExpenseField { amount }

enum ExpenseStatus { editing, inProgress, saved, deleted, failed }

final class ExpenseState extends Equatable {
  final DateTime day;
  final Expense? expense;
  final String amount;
  final String title;
  final List<String> titles;
  final Map<ExpenseField, FieldError> errors;
  final ExpenseStatus status;
  final Failure? failure;

  const ExpenseState({
    required this.day,
    this.expense,
    this.amount = '',
    this.title = '',
    this.titles = const [],
    this.errors = const {},
    this.status = ExpenseStatus.editing,
    this.failure,
  });

  bool get isEditing => expense != null;

  bool get isBusy => switch (status) {
    ExpenseStatus.inProgress ||
    ExpenseStatus.saved ||
    ExpenseStatus.deleted => true,
    ExpenseStatus.editing || ExpenseStatus.failed => false,
  };

  ExpenseState copyWith({
    String? amount,
    String? title,
    List<String>? titles,
    Map<ExpenseField, FieldError>? errors,
    ExpenseStatus? status,
    Failure? Function()? failure,
  }) {
    return ExpenseState(
      day: day,
      expense: expense,
      amount: amount ?? this.amount,
      title: title ?? this.title,
      titles: titles ?? this.titles,
      errors: errors ?? this.errors,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [
    day,
    expense,
    amount,
    title,
    titles,
    errors,
    status,
    failure,
  ];
}
```

`lib/features/sales/view_model/expense_cubit.dart`:

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../data/sales_repository.dart';
import '../model/expense.dart';
import '../model/expense_draft.dart';
import 'expense_state.dart';

class ExpenseCubit extends Cubit<ExpenseState> {
  final SalesRepository repository;
  final DateTime Function() now;

  ExpenseCubit({required this.repository, this.now = DateTime.now})
    : super(ExpenseState(day: now()));

  Future<void> start(DateTime day, [Expense? expense]) async {
    emit(
      ExpenseState(
        day: day,
        expense: expense,
        amount: expense == null ? '' : '${expense.amount.piasters ~/ 100}',
        title: expense?.title ?? '',
      ),
    );
    final result = await repository.recentExpenseTitles();
    if (isClosed) return;
    result.fold((_) {}, (titles) => emit(state.copyWith(titles: titles)));
  }

  void amountChanged(String text) {
    if (state.amount == text) return;
    emit(state.copyWith(amount: text, errors: const {}));
  }

  void titleChanged(String text) {
    if (state.title == text) return;
    emit(state.copyWith(title: text));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final text = state.amount.trim();
    final pounds = DigitsInputFormatter.wholeNumber(text);
    if (pounds == null || pounds <= 0) {
      emit(
        state.copyWith(
          errors: {
            ExpenseField.amount: text.isEmpty
                ? FieldError.required
                : FieldError.invalidNumber,
          },
          status: ExpenseStatus.editing,
        ),
      );
      return;
    }
    final expense = state.expense;
    final title = state.title.trim();
    final draft = ExpenseDraft(
      spentAt: expense?.spentAt ?? _atNow(state.day),
      amount: Money.pounds(pounds),
      title: title.isEmpty ? null : title,
    );
    await _write(
      () => expense == null
          ? repository.addExpense(draft)
          : repository.updateExpense(expense.id, draft),
      ExpenseStatus.saved,
    );
  }

  Future<void> delete() async {
    final expense = state.expense;
    if (expense == null || state.isBusy) return;
    await _write(
      () => repository.deleteExpense(expense.id),
      ExpenseStatus.deleted,
    );
  }

  DateTime _atNow(DateTime day) {
    final clock = now();
    return DateTime(
      day.year,
      day.month,
      day.day,
      clock.hour,
      clock.minute,
      clock.second,
    );
  }

  Future<void> _write(
    Future<Either<Failure, Object>> Function() write,
    ExpenseStatus done,
  ) async {
    emit(state.copyWith(errors: const {}, status: ExpenseStatus.inProgress));
    final result = await write();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: ExpenseStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: done),
      ),
    );
  }
}
```

`DigitsInputFormatter` lives in `core/utils` and imports `flutter/services.dart`, not `material.dart`; Task 15's
`NewSaleCubit` reads `paidNow` through the same helper. A failed validation emits `editing`, so a later failure is
still a change and reaches the listener.

`lib/features/sales/view/widgets/expense_sheet.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/choice_chips.dart';
import '../../../../core/widgets/custom_numeric_input.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/expense.dart';
import '../../view_model/expense_cubit.dart';
import '../../view_model/expense_state.dart';

enum ExpenseOutcome { saved, deleted }

Future<ExpenseOutcome?> showExpenseSheet(
  BuildContext context, {
  required DateTime day,
  Expense? expense,
}) {
  return showAppBottomSheet<ExpenseOutcome>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<ExpenseCubit>()..start(day, expense),
      child: const _ExpenseSheet(),
    ),
  );
}

class _ExpenseSheet extends StatefulWidget {
  const _ExpenseSheet();

  @override
  State<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<_ExpenseSheet> {
  late final TextEditingController _amount;
  late final TextEditingController _title;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ExpenseCubit>();
    _amount = TextEditingController(text: cubit.state.amount)
      ..addListener(() => cubit.amountChanged(_amount.text));
    _title = TextEditingController(text: cubit.state.title)
      ..addListener(() => cubit.titleChanged(_title.text));
  }

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final cubit = context.read<ExpenseCubit>();
    return BlocListener<ExpenseCubit, ExpenseState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case ExpenseStatus.saved:
            Navigator.of(context).pop(ExpenseOutcome.saved);
          case ExpenseStatus.deleted:
            Navigator.of(context).pop(ExpenseOutcome.deleted);
          case ExpenseStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case ExpenseStatus.editing || ExpenseStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<ExpenseCubit, ExpenseState>(
        buildWhen: (previous, current) =>
            previous.day != current.day ||
            previous.expense != current.expense ||
            previous.title != current.title ||
            previous.titles != current.titles ||
            previous.errors != current.errors ||
            previous.isBusy != current.isBusy,
        builder: (context, state) {
          final editing = state.isEditing;
          return AppBottomSheet(
            title: editing ? l10n.editExpense : l10n.newExpense,
            subtitle: l10n.expenseSheetDay(
              AppFormat.date(state.day, context.locale),
            ),
            footer: FormFooter(
              decorated: false,
              onPrimary: cubit.submit,
              primaryLabel: editing ? l10n.saveEdit : l10n.saveExpense,
              onSecondary: editing ? cubit.delete : null,
              secondaryLabel: editing ? l10n.delete : null,
              isLoading: state.isBusy,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                CustomNumericInput(
                  label: l10n.expenseAmount,
                  controller: _amount,
                  isRequired: true,
                  allowDecimal: false,
                  emphasized: true,
                  suffix: l10n.currencySymbol,
                  errorText: state.errors[ExpenseField.amount]?.localized(l10n),
                ),
                CustomTextInput(
                  label: l10n.expenseTitle,
                  controller: _title,
                  isOptional: true,
                ),
                if (state.titles.isNotEmpty)
                  ChoiceChips(
                    label: l10n.expenseUsedBefore,
                    options: [for (final title in state.titles) (title, title)],
                    selected: state.title.trim(),
                    onSelected: (title) => _title.text = title,
                  ),
                Text(
                  l10n.expenseUntitledHint,
                  style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
```

The launcher is the sheet's `BlocProvider` boundary (D7), the one place outside a route builder that calls `sl`;
`BlocProvider` closes the Cubit when the sheet's route goes. The listener pops through the sheet's own context,
which sits on the root navigator's modal route. «حذف» is `FormFooter`'s outlined secondary with no confirmation
(D10), and `FormFooter` disables it while a write is in progress. A chip writes the controller; the controller's
listener calls `titleChanged`, which the chip's `selected` then follows.

- [ ] **Step 5: Register the factory**

`lib/features/sales/sales_di.dart`: replace

```dart
import 'view_model/sales_cubit.dart';
```

with

```dart
import 'view_model/expense_cubit.dart';
import 'view_model/sales_cubit.dart';
```

and replace

```dart
  sl.registerFactory(() => SalesCubit(repository: sl()));
```

with

```dart
  sl.registerFactory(() => SalesCubit(repository: sl()));
  sl.registerFactory(() => ExpenseCubit(repository: sl()));
```

`test/features/sales/sales_di_test.dart`: replace

```dart
import 'package:oil/features/sales/view_model/sales_cubit.dart';
```

with

```dart
import 'package:oil/features/sales/view_model/expense_cubit.dart';
import 'package:oil/features/sales/view_model/sales_cubit.dart';
```

and append inside `main()`, after the last test:

```dart
  test(
    'every expense sheet gets its own ExpenseCubit on the shared repository',
    () {
      final first = sl<ExpenseCubit>();
      final second = sl<ExpenseCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<SalesRepository>()));
    },
  );
```

- [ ] **Step 6: Run the tests to see them pass**

Run: `flutter test test/features/sales/view_model/expense_cubit_test.dart test/features/sales/view/widgets/expense_sheet_test.dart test/features/sales/sales_di_test.dart`
Expected: `+23: All tests passed!` (12 Cubit tests, 8 sheet tests, 3 DI tests).

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/sales/view_model lib/features/sales/view/widgets/expense_sheet.dart lib/features/sales/sales_di.dart test/features/sales/view_model/expense_cubit_test.dart test/features/sales/view/widgets/expense_sheet_test.dart test/features/sales/sales_di_test.dart
git add lib/l10n lib/features/sales/view_model lib/features/sales/view/widgets/expense_sheet.dart lib/features/sales/sales_di.dart test/features/sales/view_model/expense_cubit_test.dart test/features/sales/view/widgets/expense_sheet_test.dart test/features/sales/sales_di_test.dart
git commit -m "Add the expense sheet and ExpenseCubit" -m "A new expense is recorded on the day shown at the current time; an edit keeps its time and can delete. The sheet creates its own Cubit, offers the four latest descriptions as chips, and returns saved or deleted." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 12: The sales tab (02)

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`)
- Modify: `lib/features/sales/view/sales_view.dart` (replaces the placeholder), `lib/app/routes/app_routes.dart`, `lib/app/routes/app_router.dart`
- Test: `test/features/sales/view/sales_view_test.dart`, `test/app/routes/app_router_test.dart`

**Interfaces:**
- Consumes: `SalesCubit` (`repository`, `now`, `watch`, `previousDay`, `nextDay`, `search`), `SalesLoading`,
  `SalesLoaded` (`total`, `expensesTotal`, `debtCount`), `SalesError` (Task 10); `showExpenseSheet`,
  `ExpenseOutcome`, `ExpenseCubit` (Task 11); `DayNavigator`, `SaleTile`, `ExpenseTile` (Task 9);
  `MetricTile(inlineMoney:)` (Task 2); `AppScaffold`, `AppSearchBar`, `SectionHeader`, `DividedList`, `MoneyText`,
  `CustomEmptyView`, `CustomErrorView`, `ScrollableCenter`, `CustomSnackBar`, `CustomElevatedButton`;
  `l10n.noResults` and `l10n.navSales` (existing).
- Produces: `SalesView` reading `SalesCubit` from context; `static const newSalePath = '/new-sale';` on
  `AppRoutes`; the Sales branch built as
  `BlocProvider(create: (_) => sl<SalesCubit>()..watch(), child: const SalesView())`; l10n keys `expenseAction`,
  `salesSearchHint`, `dayTotal`, `expensesMetric`, `deferredMetric`, `invoiceCount(int count)`,
  `invoicesHeader(int count)`, `noSalesOnDay`, `dayExpensesHeader(int count)`, `expenseSaved`, `expenseDeleted`,
  and two keys Task 16 reuses: **`newSale`** («بيع جديد», this tab's button and 03's title) and **`total`**
  («الإجمالي», the label beside a total, 03's footer included).

Layout (frame 02, spec "Sales tab"): the app bar carries «+ مصروف» (ghost) and «+ بيع جديد» (filled). The
search bar and `DayNavigator` sit above the content in every state, built from `state.day`; only the area
below them switches between spinner, error and the day. A loaded day always shows the three metrics, over the
whole day. Then «الفواتير · N» (N counts what is shown, the matches while searching) and the invoice rows,
or `CustomEmptyView` «مفيش فواتير في اليوم ده» for a day with no sales, or the no-results view when the
search matches nothing. These replace only the header and its list. «مصروفات اليوم · N» with «الإجمالي» and
the red total follows, then the expense rows; it is hidden when the day has none. «+ بيع جديد» pushes
`AppRoutes.newSalePath`, whose route lands in Task 16, so no test taps it here.

- [ ] **Step 1: Add the strings**

`lib/l10n/arb/app_ar.arb`: Task 11 leaves `delete` the last entry. Replace

```json
  "@delete": { "description": "Deletes the thing a sheet was opened to edit" }
}
```

with

```json
  "@delete": { "description": "Deletes the thing a sheet was opened to edit" },
  "expenseAction": "مصروف",
  "@expenseAction": { "description": "Sales tab action that opens the new-expense sheet" },
  "newSale": "بيع جديد",
  "@newSale": { "description": "Sales tab action and the new-sale screen title" },
  "salesSearchHint": "ابحث باسم العميل أو رقم الفاتورة أو اللوحة",
  "@salesSearchHint": { "description": "Search field hint on the sales tab" },
  "dayTotal": "إجمالي اليوم",
  "@dayTotal": { "description": "Metric: the day's invoiced total" },
  "expensesMetric": "مصروفات",
  "@expensesMetric": { "description": "Metric: the day's expenses" },
  "deferredMetric": "آجل",
  "@deferredMetric": { "description": "Metric: how many of the day's invoices are deferred" },
  "invoiceCount": "{count, plural, =0{0 فاتورة} =1{فاتورة واحدة} =2{فاتورتين} few{{count} فواتير} many{{count} فاتورة} other{{count} فاتورة}}",
  "@invoiceCount": {
    "description": "A number of invoices",
    "placeholders": { "count": { "type": "int" } }
  },
  "invoicesHeader": "الفواتير · {count}",
  "@invoicesHeader": {
    "description": "Header over the day's invoices, with how many are shown",
    "placeholders": { "count": { "type": "int" } }
  },
  "noSalesOnDay": "مفيش فواتير في اليوم ده",
  "@noSalesOnDay": { "description": "Sales tab on a day without invoices" },
  "dayExpensesHeader": "مصروفات اليوم · {count}",
  "@dayExpensesHeader": {
    "description": "Header over the day's expenses, with how many there are",
    "placeholders": { "count": { "type": "int" } }
  },
  "total": "الإجمالي",
  "@total": { "description": "Label beside a total amount" },
  "expenseSaved": "اتسجل المصروف",
  "@expenseSaved": { "description": "Snackbar after saving an expense" },
  "expenseDeleted": "اتمسح المصروف",
  "@expenseDeleted": { "description": "Snackbar after deleting an expense" }
}
```

`lib/l10n/arb/app_en.arb`: replace

```json
  "delete": "Delete"
}
```

with

```json
  "delete": "Delete",
  "expenseAction": "Expense",
  "newSale": "New sale",
  "salesSearchHint": "Search by customer, invoice number or plate",
  "dayTotal": "Day total",
  "expensesMetric": "Expenses",
  "deferredMetric": "Deferred",
  "invoiceCount": "{count, plural, =1{1 invoice} other{{count} invoices}}",
  "invoicesHeader": "Invoices · {count}",
  "noSalesOnDay": "No invoices on this day",
  "dayExpensesHeader": "Day's expenses · {count}",
  "total": "Total",
  "expenseSaved": "Expense recorded",
  "expenseDeleted": "Expense deleted"
}
```

The two headers print the bare count, as frame 02 does; the «آجل» metric reads «فاتورتين» through `invoiceCount`.

Run: `flutter gen-l10n`

- [ ] **Step 2: Write the failing tests**

`test/features/sales/view/sales_view_test.dart`:

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/model/sale_summary.dart';
import 'package:oil/features/sales/view/sales_view.dart';
import 'package:oil/features/sales/view/widgets/expense_tile.dart';
import 'package:oil/features/sales/view/widgets/sale_tile.dart';
import 'package:oil/features/sales/view_model/expense_cubit.dart';
import 'package:oil/features/sales/view_model/sales_cubit.dart';
import 'package:oil/features/sales/view_model/sales_state.dart';

import '../../../support/pump_app.dart';
import '../../../support/sales.dart';

class _FakeSalesCubit extends Cubit<SalesState> implements SalesCubit {
  _FakeSalesCubit(super.initialState);

  final calls = <String>[];

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void watch() => calls.add('watch');

  @override
  void previousDay() => calls.add('previous');

  @override
  void nextDay() => calls.add('next');

  @override
  void search(String query) => calls.add('search $query');
}

final _today = DateTime(2026, 9, 25);
final _yesterday = DateTime(2026, 9, 24);

final _partial = sampleSummary(
  isDebt: true,
  plate: 'ن ص ق 7310',
  paid: const Money.pounds(1000),
);
final _cash = sampleSummary(
  id: 1064,
  customerName: 'محمود عبد الله',
  createdAt: DateTime(2026, 9, 25, 14, 15),
  total: const Money.pounds(950),
  lineCount: 1,
);
final _nile = sampleSummary(
  id: 1062,
  customerName: 'شركة النيل للنقل',
  createdAt: DateTime(2026, 9, 25, 12, 30),
  total: const Money.pounds(1900),
  isDebt: true,
  plate: 'ق ط ر 1234',
  lineCount: 1,
);
final _tea = sampleExpense();
final _freight = sampleExpense(
  id: 2,
  spentAt: DateTime(2026, 9, 25, 13, 30),
  amount: const Money.pounds(100),
  title: 'مواصلات بضاعة',
);

SalesLoaded _loaded({
  DateTime? day,
  List<SaleSummary>? sales,
  List<SaleSummary>? matches,
  List<Expense>? expenses,
  String query = '',
}) {
  final all = sales ?? [_partial, _cash, _nile];
  return SalesLoaded(
    day: day ?? _today,
    today: _today,
    sales: all,
    matches: matches ?? all,
    expenses: expenses ?? [_tea, _freight],
    query: query,
  );
}

Finder _field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(CustomTextInput),
  ),
  matching: find.byType(TextField),
);

void main() {
  late MockSalesRepository repository;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
    registerFallbackValue(ExpenseDraft(spentAt: _today, amount: Money.zero));
  });

  setUp(() async {
    repository = MockSalesRepository();
    when(
      () => repository.recentExpenseTitles(),
    ).thenAnswer((_) async => const Right([]));
    await sl.reset();
    sl.registerFactory(
      () => ExpenseCubit(
        repository: repository,
        now: () => DateTime(2026, 9, 25, 15, 40),
      ),
    );
  });

  tearDown(() => sl.reset());

  Future<_FakeSalesCubit> pump(
    WidgetTester tester,
    SalesState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeSalesCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        BlocProvider<SalesCubit>.value(value: cubit, child: const SalesView()),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  testWidgets('loading keeps the search bar and the day above a spinner', (
    tester,
  ) async {
    await pump(tester, SalesLoading(day: _today, today: _today));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      find.text('ابحث باسم العميل أو رقم الفاتورة أو اللوحة'),
      findsOneWidget,
    );
    expect(find.text('النهارده'), findsOneWidget);
  });

  testWidgets('an error shows the localized message and retries', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      SalesError(
        day: _yesterday,
        today: _today,
        failure: const DatabaseFailure('x'),
      ),
    );

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('امبارح'), findsOneWidget);

    await tester.tap(find.text('حاول تاني'));
    expect(cubit.calls, ['watch']);
  });

  testWidgets('a day lists its metrics, invoices and expenses', (tester) async {
    await pump(tester, _loaded());

    expect(find.text('إجمالي اليوم'), findsOneWidget);
    expect(find.text('5,940 ج.م'), findsOneWidget);
    expect(find.text('150 ج.م'), findsNWidgets(2));
    expect(find.text('فاتورتين'), findsOneWidget);
    expect(find.text('الفواتير · 3'), findsOneWidget);
    expect(find.byType(SaleTile), findsNWidgets(3));
    expect(find.text('مصروفات اليوم · 2'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.byType(ExpenseTile), findsNWidgets(2));
  });

  testWidgets(
    'a day without sales says so and keeps its metrics and expenses',
    (tester) async {
      await pump(tester, _loaded(sales: const [], expenses: [_tea]));

      expect(find.text('مفيش فواتير في اليوم ده'), findsOneWidget);
      expect(find.byType(SaleTile), findsNothing);
      expect(find.text('0 ج.م'), findsOneWidget);
      expect(find.text('0 فاتورة'), findsOneWidget);
      expect(find.text('مصروفات اليوم · 1'), findsOneWidget);
    },
  );

  testWidgets('a search with no match says so, and the metrics stay', (
    tester,
  ) async {
    await pump(tester, _loaded(matches: const [], query: 'zzz'));

    expect(find.text('مفيش نتايج'), findsOneWidget);
    expect(find.byType(SaleTile), findsNothing);
    expect(find.text('5,940 ج.م'), findsOneWidget);
  });

  testWidgets('the invoices header counts the matches', (tester) async {
    await pump(tester, _loaded(matches: [_cash], query: '1064'));

    expect(find.text('الفواتير · 1'), findsOneWidget);
    expect(find.byType(SaleTile), findsOneWidget);
  });

  testWidgets('a day without expenses hides their section', (tester) async {
    await pump(tester, _loaded(expenses: const []));

    expect(find.text('الفواتير · 3'), findsOneWidget);
    expect(find.textContaining('مصروفات اليوم'), findsNothing);
    expect(find.byType(ExpenseTile), findsNothing);
  });

  testWidgets('the arrows and the search reach the cubit', (tester) async {
    final cubit = await pump(tester, _loaded(day: _yesterday));

    await tester.tap(find.byTooltip('اليوم اللي قبله'));
    await tester.tap(find.byTooltip('اليوم اللي بعده'));
    await tester.enterText(find.byType(TextField), '1064');
    await tester.pump(const Duration(milliseconds: 400));

    expect(cubit.calls, ['previous', 'next', 'search 1064']);
  });

  testWidgets('«+ مصروف» records an expense on the shown day', (tester) async {
    when(
      () => repository.addExpense(any()),
    ).thenAnswer((_) async => const Right(3));
    await pump(tester, _loaded(day: _yesterday));

    await tester.tap(find.widgetWithText(CustomElevatedButton, 'مصروف'));
    await tester.pumpAndSettle();
    expect(
      find.text('الخميس 24 سبتمبر 2026 · بيتسجل على اليوم المعروض'),
      findsOneWidget,
    );

    await tester.enterText(_field('المبلغ'), '75');
    await tester.tap(find.text('حفظ المصروف'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addExpense(
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 24, 15, 40),
          amount: const Money.pounds(75),
        ),
      ),
    ).called(1);
    expect(find.text('اتسجل المصروف'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('an expense row opens it for editing, and «حذف» deletes it', (
    tester,
  ) async {
    when(
      () => repository.deleteExpense(1),
    ).thenAnswer((_) async => const Right(unit));
    await pump(tester, _loaded());

    await tester.ensureVisible(find.text('شاي وقهوة'));
    await tester.tap(find.text('شاي وقهوة'));
    await tester.pumpAndSettle();
    expect(find.text('تعديل المصروف'), findsOneWidget);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    verify(() => repository.deleteExpense(1)).called(1);
    expect(find.text('اتمسح المصروف'), findsOneWidget);
    await settleSnackBar(tester);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(
        tester,
        _loaded(
          sales: [
            _partial,
            sampleSummary(
              id: 1063,
              customerName: 'شركة النيل للنقل والتوريدات العامة',
              total: const Money.pounds(123450),
              isDebt: true,
              plate: 'ق ط ر 1234',
              paid: const Money.pounds(45000),
            ),
            _cash,
          ],
        ),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  }
}
```

`test/app/routes/app_router_test.dart`: append inside `main()`, after `the products tab reads the database`:

```dart
  testWidgets('the sales tab reads the database', (tester) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('المبيعات'));
    await tester.pumpAndSettle();

    expect(find.text('النهارده'), findsOneWidget);
    expect(find.text('مفيش فواتير في اليوم ده'), findsOneWidget);
  });
```

The view test's `testApp` has no `GoRouter`, so `context.push` would throw; the tests never tap «+ بيع جديد».
The fake overrides `repository` and `now` because both are fields of `SalesCubit`. The two sheet tests register
an `ExpenseCubit` factory, as the expense sheet test does. «+ مصروف» is found as the button that carries
«مصروف», because an expense saved without a description shows the same word as its row title. The existing
router tests still find `SalesView` after the branch gains its `BlocProvider`.

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/sales/view/sales_view_test.dart test/app/routes/app_router_test.dart`
Expected: FAIL — the placeholder `SalesView` reads no Cubit and shows only «لسه مفيش حاجة هنا», so the ten
tests that look for the spinner, the day, the metrics, the headers, the rows, the arrows or the sheet fail (the
two layout tests already pass), and `the sales tab reads the database` finds no «النهارده».

- [ ] **Step 4: Add the route constant and wire the branch**

`lib/app/routes/app_routes.dart`: replace

```dart
  static const newProductPath = '/new-product';
```

with

```dart
  static const newProductPath = '/new-product';
  static const newSalePath = '/new-sale';
```

`lib/app/routes/app_router.dart`: replace

```dart
import '../../features/sales/view/sales_view.dart';
```

with

```dart
import '../../features/sales/view/sales_view.dart';
import '../../features/sales/view_model/sales_cubit.dart';
```

and replace

```dart
          _branch('sales', AppRoutes.salesPath, const SalesView()),
```

with

```dart
          _branch(
            'sales',
            AppRoutes.salesPath,
            BlocProvider(
              create: (_) => sl<SalesCubit>()..watch(),
              child: const SalesView(),
            ),
          ),
```

- [ ] **Step 5: Implement** — replace `lib/features/sales/view/sales_view.dart` with

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/metric_tile.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_header.dart';
import '../model/expense.dart';
import '../view_model/sales_cubit.dart';
import '../view_model/sales_state.dart';
import 'widgets/day_navigator.dart';
import 'widgets/expense_sheet.dart';
import 'widgets/expense_tile.dart';
import 'widgets/sale_tile.dart';

class SalesView extends StatelessWidget {
  const SalesView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SalesCubit>();
    return AppScaffold(
      title: l10n.navSales,
      actions: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.s8,
          children: [
            CustomElevatedButton(
              variant: ButtonVariant.ghost,
              size: ButtonSize.compact,
              icon: AppIcons.add,
              onPressed: () => _openExpense(context),
              child: Text(l10n.expenseAction),
            ),
            CustomElevatedButton(
              size: ButtonSize.compact,
              icon: AppIcons.add,
              onPressed: () => context.push(AppRoutes.newSalePath),
              child: Text(l10n.newSale),
            ),
          ],
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.s16,
              AppSpacing.s12,
              AppSpacing.s16,
              AppSpacing.s4,
            ),
            child: AppSearchBar(
              hintText: l10n.salesSearchHint,
              onChanged: cubit.search,
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s4,
            ),
            child: BlocBuilder<SalesCubit, SalesState>(
              buildWhen: (previous, current) =>
                  previous.day != current.day ||
                  previous.today != current.today,
              builder: (context, state) => DayNavigator(
                day: state.day,
                today: state.today,
                onPrevious: cubit.previousDay,
                onNext: cubit.nextDay,
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<SalesCubit, SalesState>(
              buildWhen: (previous, current) =>
                  previous is! SalesLoaded ||
                  current is! SalesLoaded ||
                  previous.sales != current.sales ||
                  previous.matches != current.matches ||
                  previous.expenses != current.expenses,
              builder: (context, state) => switch (state) {
                SalesLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
                SalesError(:final failure) => ScrollableCenter(
                  child: CustomErrorView(
                    message: failure.localized(l10n),
                    onRetry: cubit.watch,
                  ),
                ),
                SalesLoaded() => _SalesDay(state: state),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SalesDay extends StatelessWidget {
  final SalesLoaded state;

  const _SalesDay({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s16,
        AppSpacing.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          Row(
            spacing: AppSpacing.s8,
            children: [
              Expanded(
                child: MetricTile(
                  label: l10n.dayTotal,
                  money: state.total,
                  inlineMoney: true,
                ),
              ),
              Expanded(
                child: MetricTile(
                  label: l10n.expensesMetric,
                  money: state.expensesTotal,
                  tone: AppTone.danger,
                  inlineMoney: true,
                ),
              ),
              Expanded(
                child: MetricTile(
                  label: l10n.deferredMetric,
                  value: l10n.invoiceCount(state.debtCount),
                  tone: AppTone.warning,
                ),
              ),
            ],
          ),
          if (state.sales.isEmpty)
            CustomEmptyView(title: l10n.noSalesOnDay, icon: AppIcons.sales)
          else if (state.matches.isEmpty)
            CustomEmptyView(title: l10n.noResults, icon: AppIcons.search)
          else
            _section(
              SectionHeader(title: l10n.invoicesHeader(state.matches.length)),
              [for (final sale in state.matches) SaleTile(sale: sale)],
            ),
          if (state.expenses.isNotEmpty)
            _section(
              SectionHeader(
                title: l10n.dayExpensesHeader(state.expenses.length),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.s6,
                  children: [
                    Text(
                      l10n.total,
                      style: TS.regular12.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    MoneyText(
                      state.expensesTotal,
                      tone: AppTone.danger,
                      inlineStyle: TS.bold14,
                    ),
                  ],
                ),
              ),
              [
                for (final expense in state.expenses)
                  ExpenseTile(
                    expense: expense,
                    onTap: () => _openExpense(context, expense),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _section(Widget header, List<Widget> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.s8,
    children: [
      header,
      DividedList(children: rows),
    ],
  );
}

Future<void> _openExpense(BuildContext context, [Expense? expense]) async {
  final outcome = await showExpenseSheet(
    context,
    day: context.read<SalesCubit>().state.day,
    expense: expense,
  );
  if (!context.mounted) return;
  final l10n = context.l10n;
  switch (outcome) {
    case ExpenseOutcome.saved:
      CustomSnackBar.showSuccess(context, message: l10n.expenseSaved);
    case ExpenseOutcome.deleted:
      CustomSnackBar.showSuccess(context, message: l10n.expenseDeleted);
    case null:
      break;
  }
}
```

Notes for the reviewer:
- Two `BlocBuilder`s split the state: the navigator rebuilds only when `day` or `today` changes, and the content
  only when the lists change or the variant does. A query change alone already shows up in `matches`.
- The sheet opens from callbacks, never from a builder. The day it records on is read when the button is tapped.
  The snackbar follows the sheet's result (pop-with-result), so nothing has to refresh 02: its streams pick up
  the new expense by themselves.
- `AppBar` lays its actions out in a `Row` with no gap, so the two buttons sit in one `Row(spacing: AppSpacing.s8)`
  action. Under Material 3 that row is centred vertically, exactly like a single action, and the theme's
  `actionsPadding` supplies the end inset.

- [ ] **Step 6: Run the tests to see them pass**

Run: `flutter test test/features/sales/ test/app/`
Expected: all pass — `sales_view_test.dart` adds 12 tests and `app_router_test.dart` 1. If the router test
reports a pending timer, the database was not opened with `closeStreamsSynchronously`: the test must use
`initTestDependencies()`, as it does today. At 320 wide and 1.3× text the two compact buttons fit and the
title ellipsizes.

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/sales/view/sales_view.dart lib/app/routes test/features/sales/view/sales_view_test.dart test/app/routes/app_router_test.dart
git add lib/l10n lib/features/sales/view/sales_view.dart lib/app/routes test/features/sales/view/sales_view_test.dart test/app/routes/app_router_test.dart
git commit -m "Build the sales tab" -m "The tab shows any day up to today, live: three metrics over the whole day, the invoices (searchable by name, number or plate) and the expenses, which open the expense sheet to add, edit or delete. The branch creates its SalesCubit, and AppRoutes gains newSalePath for 03." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```


---

### Task 13: 03's pieces and the shortage sheet (03c)

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`)
- Modify: `lib/features/sales/view/widgets/sale_text.dart` (created by Task 9; additive)
- Create: `lib/features/sales/view/widgets/struck_price.dart`, `deferred_remainder_field.dart`, `sale_line_card.dart`, `stock_shortage_sheet.dart`
- Test: `test/features/sales/view/widgets/sale_text_test.dart` (created by Task 9; additive), `struck_price_test.dart`, `deferred_remainder_field_test.dart`, `sale_line_card_test.dart`, `stock_shortage_sheet_test.dart`

**Interfaces:**
- Consumes: `SaleLine` (`count`, `qty`, `total`, `listPrice`, `unitPrice`, `discount`), `LineUnit`, `Shortage`
  (`line`, `requested`, `available`, `after`) and `shortageFor` (Task 5); `ProductText.sizedTitle` and
  `countsBottles` (Task 6); `CustomIconButton(tone:)` on the outlined style (Task 3); `MetricTile`,
  `FormFooter`, `AppBottomSheet`, `showAppBottomSheet`, `FieldLabel`, `CustomBadge`; `AppFormat.money`,
  `AppFormat.decimal`; the existing keys `stockJerrycans`, `stockBottles`, `stockLoose`, `stockNegative`,
  `currencySymbol`, `moneySemantics`; `sampleProduct` and `sampleLine` from `test/support/`.
- Produces:
  - in `sale_text.dart`: `extension SaleLineText on SaleLine { String quantityText(AppLocalizations l10n) }`
    («2 جركن × 900», «2 عبوة × 120», «6 لتر سايب × 215»);
    `String shortageAmount(AppLocalizations l10n, Shortage shortage, int value)` («6 لتر», «جركن واحد»,
    «سالب 2 لتر»; `value` is in the line's unit, containers or millilitres);
    `String shortageNote(AppLocalizations l10n, Shortage shortage)` («المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر»);
  - `StruckPrice({Key? key, required Money amount})`;
  - `DeferredRemainderField({Key? key, required String label, required Money amount})`;
  - `SaleLineCard({Key? key, required SaleLine line, Shortage? shortage, required VoidCallback onEdit})`;
  - `Future<bool?> showStockShortageSheet(BuildContext context, Shortage shortage)` — `true` from «أضِف برضه»,
    `false` from «عدّل الكمية», `null` when dismissed;
  - l10n keys `saleLineJerrycans`, `saleLineBottles`, `saleLineTimesPrice`, `saleLineDiscount`,
    `saleLinePriceWas`, `saleLineEdit`, `shortageLitres`, `shortageNote`, `shortageTitle`,
    `shortageRequested`, `shortageAvailable`, `shortageAfter`, `shortageBody`, `shortageAddAnyway`,
    `shortageEditQuantity`. Task 14 uses `saleLineEdit` as its edit-mode title.

Wording rules this task settles:
- A multiplication line keeps its digit (D10): the Arabic `=1` and `=2` branches are «1 جركن» and «2 جركن», not
  «جركن واحد» and «جركنين»; `few` keeps the plural noun («3 جراكن × 900») as `stockJerrycans` does. A litre line
  reuses `stockLoose` («6 لتر سايب»).
- The shortage tiles and note use the stock nouns of `ProductText` (`stockJerrycans`, `stockBottles`,
  `stockNegative`), so −2 containers reads «سالب جركنين» on 03c exactly as it will on 04, and an `available` that
  is already below zero reads «سالب …» too (spec: "a stock already negative reads as a negative «المتاح»").
- `SaleLineCard` keeps the total and the pencil beside the texts when the card is at least 300 wide (a 360 dp
  phone inside 03's page and card padding) and moves them under the texts below that, as the kit spec asks
  ("two rows below 360 dp").
- 03c's button is «أضِف برضه», as frame 03c and the spec draw it; the gallery's sample sheet still says
  «سجّل البيع برضه» and is left alone (it is sample data).
- «الباقي آجل», 03's screen strings and the آجل panel labels belong to Task 16; `DeferredRemainderField` takes
  its label from the caller.

- [ ] **Step 1: Add the strings**

`lib/l10n/arb/app_ar.arb` ends with Task 12's last entry. Replace

```json
  "@expenseDeleted": { "description": "Snackbar after deleting an expense" }
}
```

with

```json
  "@expenseDeleted": { "description": "Snackbar after deleting an expense" },
  "saleLineJerrycans": "{count, plural, =0{0 جركن} =1{1 جركن} =2{2 جركن} few{{count} جراكن} many{{count} جركن} other{{count} جركن}}",
  "@saleLineJerrycans": {
    "description": "Containers over 1 L on a sale line, before «× price»; the digit always stays",
    "placeholders": { "count": { "type": "int" } }
  },
  "saleLineBottles": "{count, plural, =0{0 عبوة} =1{1 عبوة} =2{2 عبوة} few{{count} عبوات} many{{count} عبوة} other{{count} عبوة}}",
  "@saleLineBottles": {
    "description": "Bottles of 1 L or less on a sale line, before «× price»; the digit always stays",
    "placeholders": { "count": { "type": "int" } }
  },
  "saleLineTimesPrice": "{quantity} × {price}",
  "@saleLineTimesPrice": {
    "description": "A sale line's quantity times its agreed unit price",
    "placeholders": { "quantity": { "type": "String", "example": "2 جركن" }, "price": { "type": "String", "example": "900" } }
  },
  "saleLineDiscount": "خصم {amount}",
  "@saleLineDiscount": {
    "description": "Badge on a sale line priced below its list price; the discount per unit",
    "placeholders": { "amount": { "type": "String", "example": "50" } }
  },
  "saleLinePriceWas": "كان {price}",
  "@saleLinePriceWas": {
    "description": "How a screen reader speaks a struck-through list price",
    "placeholders": { "price": { "type": "String", "example": "950" } }
  },
  "saleLineEdit": "تعديل الصنف",
  "@saleLineEdit": { "description": "Pencil tooltip on a sale line, and the title of the add-item sheet in edit mode" },
  "shortageLitres": "{litres} لتر",
  "@shortageLitres": {
    "description": "An amount of oil in litres on the stock-shortage sheet",
    "placeholders": { "litres": { "type": "String", "example": "4" } }
  },
  "shortageNote": "المتاح {available} بس · بعد البيع هيبقى {after}",
  "@shortageNote": {
    "description": "Red note on a sale line the stock does not cover",
    "placeholders": { "available": { "type": "String", "example": "4 لتر" }, "after": { "type": "String", "example": "سالب 2 لتر" } }
  },
  "shortageTitle": "المخزون مش كفاية",
  "@shortageTitle": { "description": "Title of the stock-shortage sheet" },
  "shortageRequested": "المطلوب",
  "@shortageRequested": { "description": "Shortage sheet tile: the quantity on the line" },
  "shortageAvailable": "المتاح",
  "@shortageAvailable": { "description": "Shortage sheet tile: the stock left before this line" },
  "shortageAfter": "بعد البيع",
  "@shortageAfter": { "description": "Shortage sheet tile: the stock this line leaves" },
  "shortageBody": "الصنف هيتضاف عادي، وهيظهر في «قرب يخلص» بعلامة «بالسالب» لحد ما تراجع العدّ أو تزوّد المخزون.",
  "@shortageBody": { "description": "What adding a line beyond the stock does" },
  "shortageAddAnyway": "أضِف برضه",
  "@shortageAddAnyway": { "description": "Adds the line although the stock does not cover it" },
  "shortageEditQuantity": "عدّل الكمية",
  "@shortageEditQuantity": { "description": "Goes back to the add-item sheet to change the line" }
}
```

`lib/l10n/arb/app_en.arb` ends with Task 12's last entry. Replace

```json
  "expenseDeleted": "Expense deleted"
}
```

with

```json
  "expenseDeleted": "Expense deleted",
  "saleLineJerrycans": "{count, plural, =1{1 jerrycan} other{{count} jerrycans}}",
  "saleLineBottles": "{count, plural, =1{1 bottle} other{{count} bottles}}",
  "saleLineTimesPrice": "{quantity} × {price}",
  "saleLineDiscount": "{amount} off",
  "saleLinePriceWas": "was {price}",
  "saleLineEdit": "Edit item",
  "shortageLitres": "{litres} L",
  "shortageNote": "Only {available} available · {after} after the sale",
  "shortageTitle": "Not enough stock",
  "shortageRequested": "Requested",
  "shortageAvailable": "Available",
  "shortageAfter": "After the sale",
  "shortageBody": "The item is added anyway and shows under “Running low” marked “negative” until you recount or add stock.",
  "shortageAddAnyway": "Add anyway",
  "shortageEditQuantity": "Change quantity"
}
```

Run: `flutter gen-l10n`
Expected: `lib/l10n/gen/` regenerates with no warnings.

- [ ] **Step 2: Write the failing tests**

`test/features/sales/view/widgets/sale_text_test.dart` (Task 9's file): replace its import block

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/view/widgets/sale_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/sales.dart';
```

with

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/stock.dart';
import 'package:oil/features/sales/view/widgets/sale_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/products.dart';
import '../../../../support/sales.dart';
```

Then append these two groups at the end of `main()`, after Task 9's tests. Each group declares its own `ar`
and `en`, so it does not depend on what Task 9 named its locals:

```dart
  group('SaleLineText', () {
    final ar = lookupAppLocalizations(AppLocales.arabic);
    final en = lookupAppLocalizations(AppLocales.english);

    test('a container line keeps its digit before the price', () {
      final line = sampleLine(unitPrice: const Money.pounds(900));

      expect(line.quantityText(ar), '2 جركن × 900');
      expect(line.quantityText(en), '2 jerrycans × 900');
      expect(sampleLine(qty: 1).quantityText(ar), '1 جركن × 950');
      expect(sampleLine(qty: 3).quantityText(ar), '3 جراكن × 950');
    });

    test('a product of 1 L or less counts bottles', () {
      final line = sampleLine(
        product: sampleProduct(sizeMl: 1000),
        unitPrice: const Money.pounds(120),
      );

      expect(line.quantityText(ar), '2 عبوة × 120');
      expect(line.quantityText(en), '2 bottles × 120');
    });

    test('a litre line reads in loose litres', () {
      final line = sampleLine(
        unit: LineUnit.liter,
        qty: 6000,
        listPrice: const Money.pounds(215),
      );

      expect(line.quantityText(ar), '6 لتر سايب × 215');
      expect(line.quantityText(en), '6 L loose × 215');
    });
  });

  group('shortage texts', () {
    final ar = lookupAppLocalizations(AppLocales.arabic);
    final en = lookupAppLocalizations(AppLocales.english);

    test('6 L of Castrol against 4 L loose reads as frame 03 draws it', () {
      final castrol = sampleProduct(
        id: 2,
        brand: 'Castrol',
        grade: '20W-50',
        sealedQty: 0,
        looseMl: 4000,
      );
      final shortage = shortageFor(
        sampleLine(
          product: castrol,
          unit: LineUnit.liter,
          qty: 6000,
          listPrice: const Money.pounds(215),
        ),
        const [],
      )!;

      expect(
        shortageNote(ar, shortage),
        'المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر',
      );
      expect(
        shortageNote(en, shortage),
        'Only 4 L available · minus 2 L after the sale',
      );
      expect(shortageAmount(ar, shortage, shortage.requested), '6 لتر');
    });

    test('a container line counts containers', () {
      final shortage = shortageFor(
        sampleLine(product: sampleProduct(sealedQty: 1), qty: 3),
        const [],
      )!;

      expect(
        shortageNote(ar, shortage),
        'المتاح جركن واحد بس · بعد البيع هيبقى سالب جركنين',
      );
      expect(shortageAmount(ar, shortage, shortage.requested), '3 جراكن');
    });

    test('half litres keep their fraction', () {
      final shortage = shortageFor(
        sampleLine(
          product: sampleProduct(sealedQty: 0),
          unit: LineUnit.liter,
          qty: 4000,
        ),
        const [],
      )!;

      expect(
        shortageNote(ar, shortage),
        'المتاح 2.5 لتر بس · بعد البيع هيبقى سالب 1.5 لتر',
      );
    });

    test('a stock already below zero reads as a negative available', () {
      final shortage = shortageFor(
        sampleLine(
          product: sampleProduct(sealedQty: 0, looseMl: -2000),
          unit: LineUnit.liter,
          qty: 1000,
        ),
        const [],
      )!;

      expect(
        shortageNote(ar, shortage),
        'المتاح سالب 2 لتر بس · بعد البيع هيبقى سالب 3 لتر',
      );
    });
  });
```

`test/features/sales/view/widgets/struck_price_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/view/widgets/struck_price.dart';

import '../../../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    testWidgets(
      'the list price is struck through and read as the old price, ${locale.languageCode}',
      (tester) async {
        await tester.pumpWidget(
          testApp(const StruckPrice(amount: Money.pounds(950)), locale: locale),
        );

        final style = tester.widget<Text>(find.text('950')).style!;
        expect(style.decoration, TextDecoration.lineThrough);
        expect(style.color, AppColors.grey500);
        expect(
          find.bySemanticsLabel(arabic ? 'كان 950' : 'was 950'),
          findsOneWidget,
        );
      },
    );
  }
}
```

`test/features/sales/view/widgets/deferred_remainder_field_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/view/widgets/deferred_remainder_field.dart';

import '../../../../support/pump_app.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      testWidgets(
        'a red box with the amount at the start, the symbol at the end',
        (tester) async {
          await tester.pumpWidget(
            testApp(
              const SizedBox(
                width: 160,
                child: DeferredRemainderField(
                  label: 'الباقي آجل',
                  amount: Money.pounds(2090),
                ),
              ),
              locale: locale,
            ),
          );

          final amount = tester.getRect(find.text('2,090'));
          final symbol = tester.getRect(find.text(arabic ? 'ج.م' : 'EGP'));
          expect(
            arabic ? amount.left > symbol.left : amount.left < symbol.left,
            isTrue,
          );
          final box = find
              .descendant(
                of: find.byType(DeferredRemainderField),
                matching: find.byType(Container),
              )
              .first;
          final decoration =
              tester.widget<Container>(box).decoration! as BoxDecoration;
          expect(decoration.color, AppColors.red050);
          expect(tester.getSize(box).height, greaterThanOrEqualTo(48));
          expect(
            tester.getSemantics(find.byType(DeferredRemainderField)).label,
            allOf(
              contains('الباقي آجل'),
              contains(arabic ? '2,090 جنيه' : '2,090 pounds'),
            ),
          );
        },
      );

      testWidgets('a wide amount fits half of 03 at 320 wide and 1.3x text', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 120,
              child: DeferredRemainderField(
                label: 'الباقي آجل',
                amount: Money.pounds(12090),
              ),
            ),
            locale: locale,
            textScale: 1.3,
          ),
        );

        expect(tester.takeException(), isNull);
      });
    });
  }
}
```

`test/features/sales/view/widgets/sale_line_card_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/model/stock.dart';
import 'package:oil/features/sales/view/widgets/sale_line_card.dart';
import 'package:oil/features/sales/view/widgets/struck_price.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

void main() {
  setUpAll(loadAppFonts);

  final mobil = sampleProduct(name: 'Mobil Super 5W-30');
  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
  );
  final discounted = sampleLine(
    product: mobil,
    unitPrice: const Money.pounds(900),
  );
  final short = sampleLine(
    product: castrol,
    unit: LineUnit.liter,
    qty: 6000,
    listPrice: const Money.pounds(215),
  );
  const note = 'المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر';

  Widget card(
    SaleLine line, {
    Shortage? shortage,
    VoidCallback? onEdit,
    double width = 358,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) {
    return testApp(
      SizedBox(
        width: width,
        child: SaleLineCard(
          line: line,
          shortage: shortage,
          onEdit: onEdit ?? () {},
        ),
      ),
      locale: locale,
      textScale: textScale,
    );
  }

  BoxDecoration surface(WidgetTester tester) =>
      tester
              .widget<DecoratedBox>(
                find
                    .descendant(
                      of: find.byType(SaleLineCard),
                      matching: find.byType(DecoratedBox),
                    )
                    .first,
              )
              .decoration
          as BoxDecoration;

  testWidgets(
    'a discounted line shows the struck list price and the discount',
    (tester) async {
      var edits = 0;
      await tester.pumpWidget(card(discounted, onEdit: () => edits++));

      expect(
        find.text('\u2068Mobil Super 5W-30\u2069 — 4 لتر'),
        findsOneWidget,
      );
      expect(find.text('2 جركن × 900'), findsOneWidget);
      expect(find.byType(StruckPrice), findsOneWidget);
      expect(find.text('خصم 50'), findsOneWidget);
      expect(find.text('1,800'), findsOneWidget);
      expect(find.text('ج.م'), findsNothing);

      await tester.tap(find.byTooltip('تعديل الصنف'));
      expect(edits, 1);
      await expectMeetsGuidelines(tester);
    },
  );

  testWidgets('a line at its list price sits on the grey surface, plain', (
    tester,
  ) async {
    await tester.pumpWidget(card(sampleLine(product: mobil)));

    expect(find.byType(StruckPrice), findsNothing);
    expect(find.byType(CustomBadge), findsNothing);
    expect(find.text('1,900'), findsOneWidget);
    expect(surface(tester).color, AppColors.grey050);
    expect(surface(tester).border, isNull);
  });

  testWidgets('a short line is tinted red and says what is left', (
    tester,
  ) async {
    await tester.pumpWidget(
      card(short, shortage: shortageFor(short, const [])),
    );

    expect(find.text('6 لتر سايب × 215'), findsOneWidget);
    expect(find.text('1,290'), findsOneWidget);
    expect(tester.widget<Text>(find.text(note)).style!.color, AppColors.red700);
    expect(surface(tester).color, AppColors.red050);
    expect(surface(tester).border, Border.all(color: AppColors.red200));
  });

  testWidgets('a narrow card moves the total under the texts', (tester) async {
    await tester.pumpWidget(card(discounted));
    expect(
      tester.getRect(find.text('1,800')).top,
      lessThan(tester.getRect(find.text('2 جركن × 900')).bottom),
    );

    await tester.pumpWidget(card(discounted, width: 288));
    expect(
      tester.getRect(find.text('1,800')).top,
      greaterThanOrEqualTo(tester.getRect(find.text('2 جركن × 900')).bottom),
    );
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      final line = sampleLine(
        product: castrol,
        unit: LineUnit.liter,
        qty: 6000,
        listPrice: const Money.pounds(215),
        unitPrice: const Money.pounds(200),
      );
      await tester.pumpWidget(
        card(
          line,
          shortage: shortageFor(line, const []),
          width: 260,
          locale: locale,
          textScale: 1.3,
        ),
      );

      expect(find.byType(StruckPrice), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
```

The 320 case is 260 wide: a 320 phone less 03's page padding (2 × 16) and `SectionCard` padding (2 × 14). It
carries every optional part at once: the struck price, the badge and the shortage note.

`test/features/sales/view/widgets/stock_shortage_sheet_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/metric_tile.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/stock.dart';
import 'package:oil/features/sales/view/widgets/stock_shortage_sheet.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

void main() {
  setUpAll(loadAppFonts);

  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
  );
  final shortage = shortageFor(
    sampleLine(
      product: castrol,
      unit: LineUnit.liter,
      qty: 6000,
      listPrice: const Money.pounds(215),
    ),
    const [],
  )!;

  testWidgets('shows what is asked, what is left and what the sale leaves', (
    tester,
  ) async {
    await tester.pumpWidget(
      launcherApp((context) => showStockShortageSheet(context, shortage)),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    expect(find.text('المخزون مش كفاية'), findsOneWidget);
    expect(find.text('\u2068Castrol GTX 20W-50\u2069 — 4 لتر'), findsOneWidget);
    expect(find.text('6 لتر'), findsOneWidget);
    expect(find.text('4 لتر'), findsOneWidget);
    expect(
      find.text(
        'الصنف هيتضاف عادي، وهيظهر في «قرب يخلص» بعلامة «بالسالب» لحد ما تراجع العدّ أو تزوّد المخزون.',
      ),
      findsOneWidget,
    );
    final after = tester.widget<MetricTile>(
      find.ancestor(
        of: find.text('سالب 2 لتر'),
        matching: find.byType(MetricTile),
      ),
    );
    expect(after.style, MetricTileStyle.tinted);
    expect(after.tone, AppTone.danger);
    await expectMeetsGuidelines(tester);
  });

  for (final (button, expected) in [
    ('أضِف برضه', true),
    ('عدّل الكمية', false),
  ]) {
    testWidgets('«$button» closes the sheet with $expected', (tester) async {
      bool? result;
      await tester.pumpWidget(
        launcherApp(
          (context) async =>
              result = await showStockShortageSheet(context, shortage),
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();

      expect(result, expected);
    });
  }

  testWidgets('dismissing the sheet answers nothing', (tester) async {
    bool? result = true;
    var closed = false;
    await tester.pumpWidget(
      launcherApp((context) async {
        result = await showStockShortageSheet(context, shortage);
        closed = true;
      }),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result, isNull);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        testApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showStockShortageSheet(context, shortage),
              child: const Text('افتح'),
            ),
          ),
          locale: locale,
          textScale: 1.3,
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();

      expect(find.byType(MetricTile), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });
  }
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/sales/view/widgets/sale_text_test.dart test/features/sales/view/widgets/struck_price_test.dart test/features/sales/view/widgets/deferred_remainder_field_test.dart test/features/sales/view/widgets/sale_line_card_test.dart test/features/sales/view/widgets/stock_shortage_sheet_test.dart`
Expected: compilation errors — `struck_price.dart`, `deferred_remainder_field.dart`, `sale_line_card.dart` and
`stock_shortage_sheet.dart` do not exist, and `quantityText`, `shortageNote` and `shortageAmount` are not defined.

- [ ] **Step 4: Implement**

`lib/features/sales/view/widgets/sale_text.dart` (Task 9's file): replace its import block

```dart
import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/sale_summary.dart';
```

with

```dart
import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/line_unit.dart';
import '../../model/sale_line.dart';
import '../../model/sale_summary.dart';
import '../../model/stock.dart';
```

Then append at the end of the file, after `SaleSummaryText`:

```dart
extension SaleLineText on SaleLine {
  String quantityText(AppLocalizations l10n) {
    final quantity = switch (unit) {
      LineUnit.whole =>
        product.countsBottles
            ? l10n.saleLineBottles(count)
            : l10n.saleLineJerrycans(count),
      LineUnit.liter => l10n.stockLoose(AppFormat.decimal(qty / 1000)),
    };
    return l10n.saleLineTimesPrice(quantity, AppFormat.money(unitPrice));
  }
}

String shortageAmount(AppLocalizations l10n, Shortage shortage, int value) {
  final line = shortage.line;
  final size = value.abs();
  final amount = switch (line.unit) {
    LineUnit.whole =>
      line.product.countsBottles
          ? l10n.stockBottles(size)
          : l10n.stockJerrycans(size),
    LineUnit.liter => l10n.shortageLitres(AppFormat.decimal(size / 1000)),
  };
  return value < 0 ? l10n.stockNegative(amount) : amount;
}

String shortageNote(AppLocalizations l10n, Shortage shortage) =>
    l10n.shortageNote(
      shortageAmount(l10n, shortage, shortage.available),
      shortageAmount(l10n, shortage, shortage.after),
    );
```

`lib/features/sales/view/widgets/struck_price.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';

class StruckPrice extends StatelessWidget {
  final Money amount;

  const StruckPrice({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    final color = context.colorScheme.onSurfaceVariant;
    final formatted = AppFormat.money(amount);
    return Semantics(
      label: context.l10n.saleLinePriceWas(formatted),
      excludeSemantics: true,
      child: Text(
        formatted,
        style: TS.regular13.copyWith(
          color: color,
          decoration: TextDecoration.lineThrough,
          decorationColor: color,
        ),
      ),
    );
  }
}
```

`lib/features/sales/view/widgets/deferred_remainder_field.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/field_label.dart';

class DeferredRemainderField extends StatelessWidget {
  final String label;
  final Money amount;

  const DeferredRemainderField({
    super.key,
    required this.label,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppTone.danger.colors;
    final formatted = AppFormat.money(amount);
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          FieldLabel(label: label),
          Semantics(
            label: l10n.moneySemantics(formatted),
            excludeSemantics: true,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s12,
              ),
              decoration: BoxDecoration(
                color: colors.container,
                borderRadius: BorderRadius.circular(AppRadii.field),
              ),
              child: Row(
                spacing: AppSpacing.s8,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        formatted,
                        style: TS.bold15.copyWith(color: colors.color),
                      ),
                    ),
                  ),
                  Text(
                    l10n.currencySymbol,
                    style: TS.regular12.copyWith(color: colors.color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

It is shaped like a `CustomNumericInput` with a suffix (a 48 minimum, `AppRadii.field`, the value at the start and
«ج.م» at the end), so it lines up with «المدفوع دلوقتي» beside it on 03, and reads as one stop: the label, then
the amount.

`lib/features/sales/view/widgets/sale_line_card.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_icon_button.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/sale_line.dart';
import '../../model/stock.dart';
import 'sale_text.dart';
import 'struck_price.dart';

class SaleLineCard extends StatelessWidget {
  final SaleLine line;
  final Shortage? shortage;
  final VoidCallback onEdit;

  const SaleLineCard({
    super.key,
    required this.line,
    this.shortage,
    required this.onEdit,
  });

  static const _oneRowWidth = 300.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final danger = AppTone.danger.colors;
    final short = shortage;
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s4,
      children: [
        Text(
          line.product.sizedTitle(l10n),
          style: TS.semi14.copyWith(color: scheme.onSurface),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s6,
          runSpacing: AppSpacing.s4,
          children: [
            Text(
              line.quantityText(l10n),
              style: TS.regular13.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (line.discount.piasters > 0) ...[
              StruckPrice(amount: line.listPrice),
              CustomBadge(
                text: l10n.saleLineDiscount(AppFormat.money(line.discount)),
                tone: AppTone.success,
              ),
            ],
          ],
        ),
        if (short != null)
          Text(
            shortageNote(l10n, short),
            style: TS.regular12.copyWith(color: danger.color),
          ),
      ],
    );
    final end = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s8,
      children: [
        Text(
          AppFormat.money(line.total),
          style: TS.bold15.copyWith(color: scheme.onSurface),
        ),
        CustomIconButton(
          icon: AppIcons.edit,
          tooltip: l10n.saleLineEdit,
          style: CustomIconButtonStyle.outlined,
          tone: AppTone.info,
          onTap: onEdit,
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) => DecoratedBox(
        decoration: BoxDecoration(
          color: short == null ? scheme.surface : danger.container,
          border: short == null ? null : Border.all(color: danger.border),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
          child: constraints.maxWidth < _oneRowWidth
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s4,
                  children: [
                    details,
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: end,
                    ),
                  ],
                )
              : Row(
                  spacing: AppSpacing.s8,
                  children: [
                    Expanded(child: details),
                    end,
                  ],
                ),
        ),
      ),
    );
  }
}
```

The struck price and «خصم» show only for a price below the list price; a raised price shows the agreed price
alone. The total carries no «ج.م», as frame 03 draws it.

`lib/features/sales/view/widgets/stock_shortage_sheet.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/metric_tile.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/stock.dart';
import 'sale_text.dart';

Future<bool?> showStockShortageSheet(BuildContext context, Shortage shortage) {
  final l10n = context.l10n;
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.shortageTitle,
      subtitle: shortage.line.product.sizedTitle(l10n),
      icon: AppIcons.warning,
      tone: AppTone.danger,
      footer: FormFooter(
        decorated: false,
        onPrimary: () => Navigator.of(sheetContext).pop(true),
        primaryLabel: l10n.shortageAddAnyway,
        onSecondary: () => Navigator.of(sheetContext).pop(false),
        secondaryLabel: l10n.shortageEditQuantity,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s14,
        children: [
          Row(
            spacing: AppSpacing.s8,
            children: [
              Expanded(
                child: MetricTile(
                  label: l10n.shortageRequested,
                  value: shortageAmount(l10n, shortage, shortage.requested),
                  style: MetricTileStyle.filled,
                ),
              ),
              Expanded(
                child: MetricTile(
                  label: l10n.shortageAvailable,
                  value: shortageAmount(l10n, shortage, shortage.available),
                  style: MetricTileStyle.filled,
                ),
              ),
              Expanded(
                child: MetricTile(
                  label: l10n.shortageAfter,
                  value: shortageAmount(l10n, shortage, shortage.after),
                  tone: AppTone.danger,
                  style: MetricTileStyle.tinted,
                ),
              ),
            ],
          ),
          Text(
            l10n.shortageBody,
            style: TS.regular13.copyWith(
              color: sheetContext.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}
```

The launcher has the shape of `showStopProductSheet`: the main button first (D8 of the kit spec), the outlined one
second. It needs no Cubit; Task 16's listener calls it on `NewSaleStatus.confirmShortage`.

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/sales/view/widgets/`
Expected: all pass, Task 9's and Task 11's tests in that folder included.

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/sales/view/widgets/sale_text.dart lib/features/sales/view/widgets/struck_price.dart lib/features/sales/view/widgets/deferred_remainder_field.dart lib/features/sales/view/widgets/sale_line_card.dart lib/features/sales/view/widgets/stock_shortage_sheet.dart test/features/sales/view/widgets/sale_text_test.dart test/features/sales/view/widgets/struck_price_test.dart test/features/sales/view/widgets/deferred_remainder_field_test.dart test/features/sales/view/widgets/sale_line_card_test.dart test/features/sales/view/widgets/stock_shortage_sheet_test.dart
git add lib/l10n lib/features/sales/view/widgets test/features/sales/view/widgets
git commit -m "Add the sale line card, struck price, remainder field and shortage sheet" -m "A multiplication line keeps its digit, the shortage note and tiles use the products' stock nouns, and a card narrower than a 360 dp phone moves its total under the texts." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 14: `SaleLineCubit` and the add-item sheet (03b)

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`)
- Create: `lib/features/sales/view_model/sale_line_state.dart`, `sale_line_cubit.dart`, `lib/features/sales/view/widgets/sale_line_sheet.dart`
- Modify: `lib/features/sales/sales_di.dart` (additive)
- Test: `test/features/sales/view_model/sale_line_cubit_test.dart`, `test/features/sales/view/widgets/sale_line_sheet_test.dart`, `test/features/sales/sales_di_test.dart` (additive)

**Interfaces:**
- Consumes: `Product`, `SaleMode`, `StockLevel`, `Product.stock` (Task 5); `ProductText.sizedTitle`,
  `countsBottles`, `stockLine(l10n, [stock])` (Task 6); `SaleLine`, `LineUnit`, `stockAfter` (Task 5);
  `DigitsInputFormatter.wholeNumber`, `FieldError` (Task 1); `CustomNumericInput(emphasized:)`,
  `QuantityStepper(framed:)` (Task 2); `StruckPrice` and the key `saleLineEdit` (Task 13); `initSales()` and
  `sales_di_test.dart` (Task 8, as Tasks 10 and 11 extend them); the keys `saveEdit` and `delete` (Task 11); the
  existing keys `wholePrice` («سعر الجركن»), `literPrice` («سعر اللتر»),
  `clear`, `currencySymbol`, `fieldRequired`; `sampleProduct`, `sampleLine`, `testApp`, `loadAppFonts`,
  `expectMeetsGuidelines`, `testLocales`.
- Produces:
  - `enum SaleLineField { product, price }`;
  - `final class SaleLineState extends Equatable` —
    `const SaleLineState({List<Product> products = const [], List<SaleLine> earlierLines = const [], Product? product, LineUnit unit = LineUnit.whole, int count = 1, String price = '', Map<SaleLineField, FieldError> errors = const {}, SaleLine? result})`
    with `List<LineUnit> get units`, `Money? get listPrice`, `Money? get unitPrice`, `SaleLine? get line`,
    `StockLevel? get available` and
    `SaleLineState copyWith({Product? Function()? product, LineUnit? unit, int? count, String? price, Map<SaleLineField, FieldError>? errors, SaleLine? Function()? result})`;
  - `class SaleLineCubit extends Cubit<SaleLineState>` — `SaleLineCubit()`;
    `void start({required List<Product> products, required List<SaleLine> earlierLines, SaleLine? initial})`;
    `void productSelected(Product product)`; `void productCleared()`; `void unitChanged(LineUnit unit)`;
    `void qtyChanged(int count)`; `void priceChanged(String text)`; `void resetPrice()`; `void submit()`;
  - in `sale_line_sheet.dart`: `sealed class SaleLineResult extends Equatable`;
    `final class LineSaved extends SaleLineResult { final SaleLine line; const LineSaved(this.line); }`;
    `final class LineRemoved extends SaleLineResult { const LineRemoved(); }`;
    `Future<SaleLineResult?> showSaleLineSheet(BuildContext context, {required List<Product> products, required List<SaleLine> earlierLines, SaleLine? initial, bool editing = false})`
    — `null` when dismissed;
  - `sl.registerFactory(SaleLineCubit.new)` in `initSales()`;
  - l10n keys `saleLineAddTitle`, `saleLineProduct`, `saleLineAvailable`, `saleLineUnit`, `saleLineJerrycan`,
    `saleLineBottle`, `saleLineLitre`, `saleLineQuantity`, `saleLineBottlePrice`, `saleLineListPrice`,
    `saleLineResetPrice`, `saleLineDiscountJerrycan`, `saleLineDiscountBottle`, `saleLineDiscountLitre`,
    `saleLineTotal`, `saleLineSaving`, `saleLineSubmit`; it reuses Task 11's `saveEdit` and `delete`.

How the pieces fit:
- **No repository, so no `inProgress` and no `isClosed`.** The products and the earlier lines come from 03, every
  method is synchronous, and nothing writes. D7's "every write emits `inProgress` first" and the `isClosed` rule
  have nothing to apply to here; the reviewer should not look for them.
- **The stepper holds a whole count** (spec, 03b): a litre `initial` starts at `qty ~/ 1000` (`SaleLine.count`),
  `unitChanged` keeps the count, and the built line's `qty` is the count, × 1000 for a litre line.
- **The price is text in the Cubit**, so a half-typed price survives a rebuild, and `unitPrice` parses it with
  `DigitsInputFormatter.wholeNumber` (commas dropped, so Task 17's grouped text parses unchanged). The Cubit writes
  the list price as plain digits («950»); Task 17 makes those writes grouped.
- **The sheet's State owns both controllers.** The price controller sends every edit to `priceChanged`; a
  `BlocListener` on `price` writes `controller.value` back when the Cubit changes it (`productSelected`,
  `unitChanged`, `resetPrice`, `productCleared`). `priceChanged` returns early on an unchanged value, so the
  write-back never echoes. The product controller is filled by the autocomplete; any edit that leaves it different
  from the picked product's title clears the pick (the ✕ clears the text, which does the same), so a half-erased
  name never submits the old product.
- **The product field's first text comes from the launcher**, which reads `context.l10n` for the edited line's
  title. The sheet's `initState` cannot: `AppLocalizations.of` registers an inherited dependency, which asserts
  there.
- **«حذف» pops `LineRemoved()` directly**, as the contract says; the Cubit has no remove method. Results are
  `Equatable`, so a test compares `LineSaved(line)` by value.
- **Keys are `saleLine…`-prefixed**, except «حفظ التعديل» and «حذف», which reuse Task 11's `saveEdit` and
  `delete`.
- **Frame 03b draws no star on the price** (it is prefilled), so the field is not `isRequired`; an emptied price is
  still caught by `submit`. The «·» between «السعر الأساسي 950» and «رجوع للأساسي» is drawn as spacing.

- [ ] **Step 1: Add the strings**

`lib/l10n/arb/app_ar.arb` ends with Task 13's last entry. Replace

```json
  "@shortageEditQuantity": { "description": "Goes back to the add-item sheet to change the line" }
}
```

with

```json
  "@shortageEditQuantity": { "description": "Goes back to the add-item sheet to change the line" },
  "saleLineAddTitle": "إضافة صنف",
  "@saleLineAddTitle": { "description": "Title of the add-item sheet" },
  "saleLineProduct": "الصنف",
  "@saleLineProduct": { "description": "Label of the item picker on the add-item sheet" },
  "saleLineAvailable": "متاح: {stock}",
  "@saleLineAvailable": {
    "description": "Under the item picker: the stock left after the invoice's earlier lines",
    "placeholders": { "stock": { "type": "String", "example": "12 جركن · 2.5 لتر سايب" } }
  },
  "saleLineUnit": "نوع البيع",
  "@saleLineUnit": { "description": "Label of the container-or-litre control on the add-item sheet" },
  "saleLineJerrycan": "جركن",
  "@saleLineJerrycan": { "description": "Segment: sell sealed containers over 1 L" },
  "saleLineBottle": "عبوة",
  "@saleLineBottle": { "description": "Segment: sell sealed bottles of 1 L or less" },
  "saleLineLitre": "لتر",
  "@saleLineLitre": { "description": "Segment: sell loose litres" },
  "saleLineQuantity": "الكمية",
  "@saleLineQuantity": { "description": "Label of the quantity stepper on the add-item sheet" },
  "saleLineBottlePrice": "سعر العبوة",
  "@saleLineBottlePrice": { "description": "Price field label for a bottle of 1 L or less" },
  "saleLineListPrice": "السعر الأساسي",
  "@saleLineListPrice": { "description": "Before the struck-through list price when the typed price differs" },
  "saleLineResetPrice": "رجوع للأساسي",
  "@saleLineResetPrice": { "description": "Puts the list price back in the price field" },
  "saleLineDiscountJerrycan": "خصم {amount} على الجركن",
  "@saleLineDiscountJerrycan": {
    "description": "Badge: the discount on each container over 1 L",
    "placeholders": { "amount": { "type": "String", "example": "50" } }
  },
  "saleLineDiscountBottle": "خصم {amount} على العبوة",
  "@saleLineDiscountBottle": {
    "description": "Badge: the discount on each bottle of 1 L or less",
    "placeholders": { "amount": { "type": "String", "example": "10" } }
  },
  "saleLineDiscountLitre": "خصم {amount} على اللتر",
  "@saleLineDiscountLitre": {
    "description": "Badge: the discount on each loose litre",
    "placeholders": { "amount": { "type": "String", "example": "5" } }
  },
  "saleLineTotal": "إجمالي الصنف",
  "@saleLineTotal": { "description": "The line total above the add-item sheet's button" },
  "saleLineSaving": "وفّر {amount}",
  "@saleLineSaving": {
    "description": "Badge beside the line total: what the discount saves on the whole line",
    "placeholders": { "amount": { "type": "String", "example": "100" } }
  },
  "saleLineSubmit": "إضافة للفاتورة",
  "@saleLineSubmit": { "description": "Adds the line to the invoice" }
}
```

`lib/l10n/arb/app_en.arb` ends with Task 13's last entry. Replace

```json
  "shortageEditQuantity": "Change quantity"
}
```

with

```json
  "shortageEditQuantity": "Change quantity",
  "saleLineAddTitle": "Add item",
  "saleLineProduct": "Item",
  "saleLineAvailable": "In stock: {stock}",
  "saleLineUnit": "Sold by",
  "saleLineJerrycan": "Jerrycan",
  "saleLineBottle": "Bottle",
  "saleLineLitre": "Litre",
  "saleLineQuantity": "Quantity",
  "saleLineBottlePrice": "Bottle price",
  "saleLineListPrice": "List price",
  "saleLineResetPrice": "Back to list price",
  "saleLineDiscountJerrycan": "{amount} off each jerrycan",
  "saleLineDiscountBottle": "{amount} off each bottle",
  "saleLineDiscountLitre": "{amount} off each litre",
  "saleLineTotal": "Item total",
  "saleLineSaving": "Save {amount}",
  "saleLineSubmit": "Add to invoice"
}
```

Run: `flutter gen-l10n`
Expected: `lib/l10n/gen/` regenerates with no warnings.

- [ ] **Step 2: Write the failing tests**

`test/features/sales/view_model/sale_line_cubit_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';
import 'package:oil/features/sales/view_model/sale_line_state.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  final mobil = sampleProduct(name: 'Mobil Super 5W-30');
  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
  );
  final products = [mobil, castrol];
  late SaleLineCubit cubit;

  setUp(() {
    cubit = SaleLineCubit()..start(products: products, earlierLines: const []);
  });

  tearDown(() => cubit.close());

  test('a new line starts with no item, a count of one and no price', () {
    expect(cubit.state, SaleLineState(products: products));
    expect(cubit.state.units, isEmpty);
    expect(cubit.state.available, isNull);
    expect(cubit.state.line, isNull);
  });

  test('picking an item takes the first unit it sells at its list price', () {
    cubit.productSelected(mobil);

    expect(cubit.state.units, [LineUnit.whole, LineUnit.liter]);
    expect((cubit.state.unit, cubit.state.price), (LineUnit.whole, '950'));
    expect(cubit.state.line, sampleLine(product: mobil, qty: 1));

    cubit.productSelected(castrol);

    expect(cubit.state.units, [LineUnit.liter]);
    expect((cubit.state.unit, cubit.state.price), (LineUnit.liter, '260'));
  });

  test('a lower price is a discount on each unit', () {
    cubit
      ..productSelected(mobil)
      ..qtyChanged(2)
      ..priceChanged('900');

    final line = cubit.state.line!;
    expect(
      line,
      sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
    );
    expect(
      (line.discount, line.total, line.listTotal),
      (
        const Money.pounds(50),
        const Money.pounds(1800),
        const Money.pounds(1900),
      ),
    );
  });

  test('resetting the price puts the list price back', () {
    cubit
      ..productSelected(mobil)
      ..priceChanged('900')
      ..resetPrice();

    expect(cubit.state.price, '950');
  });

  test('changing the unit keeps the count and resets the price', () {
    cubit
      ..productSelected(mobil)
      ..qtyChanged(3)
      ..priceChanged('900')
      ..unitChanged(LineUnit.liter);

    expect((cubit.state.count, cubit.state.price), (3, '260'));
    expect(
      cubit.state.line,
      sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000),
    );
  });

  test('the stock offered leaves out the earlier lines of the same item', () {
    cubit
      ..start(
        products: products,
        earlierLines: [
          sampleLine(product: mobil),
          sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000),
          sampleLine(product: castrol, unit: LineUnit.liter, qty: 1000),
        ],
      )
      ..productSelected(mobil);

    expect(cubit.state.available, (sealedQty: 9, looseMl: 3500));

    cubit.productSelected(castrol);

    expect(cubit.state.available, (sealedQty: 0, looseMl: 3000));
  });

  test('an empty submit asks for the item and the price', () {
    cubit.submit();

    expect(cubit.state.errors, {
      SaleLineField.product: FieldError.required,
      SaleLineField.price: FieldError.required,
    });
    expect(cubit.state.result, isNull);
  });

  test('a price must be a whole number above zero', () {
    cubit
      ..productSelected(mobil)
      ..priceChanged('0')
      ..submit();

    expect(cubit.state.errors, {SaleLineField.price: FieldError.invalidNumber});

    cubit
      ..priceChanged('9.5')
      ..submit();

    expect(cubit.state.errors, {SaleLineField.price: FieldError.invalidNumber});
    expect(cubit.state.result, isNull);
  });

  test('typing a price clears its error, and picking an item clears both', () {
    cubit
      ..submit()
      ..priceChanged('900');

    expect(cubit.state.errors, {SaleLineField.product: FieldError.required});

    cubit.productSelected(mobil);

    expect(cubit.state.errors, isEmpty);
  });

  test('a valid submit hands back the line', () {
    cubit
      ..productSelected(mobil)
      ..qtyChanged(2)
      ..priceChanged('900')
      ..submit();

    expect(
      cubit.state.result,
      sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
    );
    expect(cubit.state.errors, isEmpty);
  });

  test('a grouped price parses', () {
    cubit
      ..productSelected(mobil)
      ..priceChanged('1,000');

    expect(cubit.state.unitPrice, const Money.pounds(1000));
  });

  test('editing starts from the line, its litres as a count', () {
    final initial = sampleLine(
      product: castrol,
      unit: LineUnit.liter,
      qty: 6000,
      unitPrice: const Money.pounds(215),
    );

    cubit.start(products: products, earlierLines: const [], initial: initial);

    expect(
      (
        cubit.state.product,
        cubit.state.unit,
        cubit.state.count,
        cubit.state.price,
      ),
      (castrol, LineUnit.liter, 6, '215'),
    );
    expect(cubit.state.line, initial);
  });

  test('clearing the item clears its price', () {
    cubit
      ..productSelected(mobil)
      ..productCleared();

    expect(
      (cubit.state.product, cubit.state.price, cubit.state.line),
      (null, '', null),
    );
  });

  test('an unchanged price emits nothing, so the field never echoes', () async {
    cubit.productSelected(mobil);
    final emitted = <SaleLineState>[];
    final subscription = cubit.stream.listen(emitted.add);

    cubit.priceChanged('950');
    await Future<void>.delayed(Duration.zero);

    expect(emitted, isEmpty);
    await subscription.cancel();
  });
}
```

The stock case: Mobil starts at «12 جركن · 2.5 لتر سايب». Two containers leave (10, 2500); 3 L is 500 ml short,
so one container opens: (9, 6500 − 3000). Castrol's earlier litre leaves (0, 3000).

`test/features/sales/view/widgets/sale_line_sheet_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/view/widgets/sale_line_sheet.dart';
import 'package:oil/features/sales/view/widgets/struck_price.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

void main() {
  final mobil = sampleProduct(name: 'Mobil Super 5W-30');
  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
  );
  const mobilTitle = '\u2068Mobil Super 5W-30\u2069 — 4 لتر';
  const castrolTitle = '\u2068Castrol GTX 20W-50\u2069 — 4 لتر';
  SaleLineResult? result;
  var closed = false;

  setUpAll(loadAppFonts);

  setUp(() {
    result = null;
    closed = false;
    sl.registerFactory(SaleLineCubit.new);
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    List<SaleLine> earlierLines = const [],
    SaleLine? initial,
    bool editing = false,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showSaleLineSheet(
                context,
                products: [mobil, castrol],
                earlierLines: earlierLines,
                initial: initial,
                editing: editing,
              );
              closed = true;
            },
            child: const Text('افتح'),
          ),
        ),
        locale: locale,
        textScale: textScale,
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;

  Future<void> pick(WidgetTester tester, String query, String title) async {
    await tester.enterText(field('الصنف'), query);
    await tester.pumpAndSettle();
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  testWidgets('a picked item comes in at its list price and is added', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('إضافة صنف'), findsOneWidget);

    await pick(tester, 'Mobil', mobilTitle);

    expect(find.text('متاح: 12 جركن · 2.5 لتر سايب'), findsOneWidget);
    expect(find.text('نوع البيع'), findsOneWidget);
    expect(textOf(tester, 'سعر الجركن'), '950');
    expect(find.byType(StruckPrice), findsNothing);

    await tester.tap(find.text('إضافة للفاتورة'));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result, LineSaved(sampleLine(product: mobil, qty: 1)));
  });

  testWidgets(
    'a lower price shows the discount and goes back to the list price',
    (tester) async {
      await open(tester);
      await pick(tester, 'Mobil', mobilTitle);
      await tester.tap(find.byTooltip('زوّد'));
      await tester.enterText(field('سعر الجركن'), '900');
      await tester.pump();

      expect(find.text('السعر الأساسي'), findsOneWidget);
      expect(find.byType(StruckPrice), findsOneWidget);
      expect(find.text('خصم 50 على الجركن'), findsOneWidget);
      expect(find.text('وفّر 100'), findsOneWidget);
      expect(find.text('1,800'), findsOneWidget);
      await expectMeetsGuidelines(tester);

      await tester.tap(find.text('رجوع للأساسي'));
      await tester.pump();

      expect(textOf(tester, 'سعر الجركن'), '950');
      expect(find.text('خصم 50 على الجركن'), findsNothing);
    },
  );

  testWidgets('switching to litres prices the litre', (tester) async {
    await open(tester);
    await pick(tester, 'Mobil', mobilTitle);
    await tester.enterText(field('سعر الجركن'), '900');
    await tester.tap(find.text('لتر'));
    await tester.pump();

    expect(textOf(tester, 'سعر اللتر'), '260');
  });

  testWidgets('an item sold only by the litre has no unit control', (
    tester,
  ) async {
    await open(tester);
    await pick(tester, 'Castrol', castrolTitle);

    expect(find.text('نوع البيع'), findsNothing);
    expect(find.text('الكمية'), findsOneWidget);
    expect(textOf(tester, 'سعر اللتر'), '260');
  });

  testWidgets('the stock offered leaves out the invoice\'s earlier lines', (
    tester,
  ) async {
    await open(tester, earlierLines: [sampleLine(product: mobil)]);
    await pick(tester, 'Mobil', mobilTitle);

    expect(find.text('متاح: 10 جراكن · 2.5 لتر سايب'), findsOneWidget);
  });

  testWidgets('clearing the item empties the field and its price', (
    tester,
  ) async {
    await open(tester);
    await pick(tester, 'Mobil', mobilTitle);

    await tester.tap(find.byTooltip('مسح'));
    await tester.pump();

    expect(textOf(tester, 'الصنف'), isEmpty);
    expect(textOf(tester, 'سعر الجركن'), isEmpty);
    expect(find.textContaining('متاح:'), findsNothing);
  });

  testWidgets(
    'an empty submit asks for the item and the price and stays open',
    (tester) async {
      await open(tester);

      await tester.tap(find.text('إضافة للفاتورة'));
      await tester.pump();

      expect(find.text('مطلوب'), findsNWidgets(2));
      expect(closed, isFalse);
    },
  );

  testWidgets('editing starts from the line and saves the change', (
    tester,
  ) async {
    await open(
      tester,
      initial: sampleLine(product: castrol, unit: LineUnit.liter, qty: 6000),
      editing: true,
    );

    expect(find.text('تعديل الصنف'), findsOneWidget);
    expect(textOf(tester, 'الصنف'), castrolTitle);
    expect(textOf(tester, 'سعر اللتر'), '260');
    expect(find.text('6'), findsOneWidget);
    expect(find.text('حذف'), findsOneWidget);

    await tester.tap(find.byTooltip('زوّد'));
    await tester.pump();
    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();

    expect(
      result,
      LineSaved(sampleLine(product: castrol, unit: LineUnit.liter, qty: 7000)),
    );
  });

  testWidgets('«حذف» closes the sheet with the line removed', (tester) async {
    await open(tester, initial: sampleLine(product: mobil), editing: true);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(result, const LineRemoved());
  });

  testWidgets('dismissing the sheet answers nothing', (tester) async {
    await open(tester);

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result, isNull);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await open(
        tester,
        earlierLines: [sampleLine(product: mobil)],
        initial: sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
        editing: true,
        locale: locale,
        textScale: 1.3,
      );

      expect(find.byType(StruckPrice), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
```

The 320 case is the densest the sheet gets: the helper, both halves of the unit row, the price hint row with its
badge, the saving badge and the two footer buttons.

`test/features/sales/sales_di_test.dart` (Task 8's file, as Tasks 10 and 11 left it): replace

```dart
import 'package:oil/features/sales/view_model/expense_cubit.dart';
```

with

```dart
import 'package:oil/features/sales/view_model/expense_cubit.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';
```

and append inside `main()`, after the last test:

```dart
  test('every add-item sheet gets its own SaleLineCubit', () {
    final first = sl<SaleLineCubit>();
    final second = sl<SaleLineCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
  });
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/sales/view_model/sale_line_cubit_test.dart test/features/sales/view/widgets/sale_line_sheet_test.dart test/features/sales/sales_di_test.dart`
Expected: compilation errors — `sale_line_cubit.dart`, `sale_line_state.dart` and `sale_line_sheet.dart` do not
exist.

- [ ] **Step 4: Implement**

`lib/features/sales/view_model/sale_line_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../products/model/product.dart';
import '../../products/model/sale_mode.dart';
import '../model/line_unit.dart';
import '../model/sale_line.dart';
import '../model/stock.dart';

enum SaleLineField { product, price }

final class SaleLineState extends Equatable {
  final List<Product> products;
  final List<SaleLine> earlierLines;
  final Product? product;
  final LineUnit unit;
  final int count;
  final String price;
  final Map<SaleLineField, FieldError> errors;
  final SaleLine? result;

  const SaleLineState({
    this.products = const [],
    this.earlierLines = const [],
    this.product,
    this.unit = LineUnit.whole,
    this.count = 1,
    this.price = '',
    this.errors = const {},
    this.result,
  });

  List<LineUnit> get units => switch (product?.saleMode) {
    null => const [],
    SaleMode.whole => const [LineUnit.whole],
    SaleMode.liter => const [LineUnit.liter],
    SaleMode.both => const [LineUnit.whole, LineUnit.liter],
  };

  Money? get listPrice => switch (unit) {
    LineUnit.whole => product?.wholePrice,
    LineUnit.liter => product?.literPrice,
  };

  Money? get unitPrice {
    final pounds = DigitsInputFormatter.wholeNumber(price);
    return pounds == null || pounds <= 0 ? null : Money.pounds(pounds);
  }

  SaleLine? get line {
    final picked = product;
    final list = listPrice;
    final agreed = unitPrice;
    if (picked == null || list == null || agreed == null) return null;
    return SaleLine(
      product: picked,
      unit: unit,
      qty: unit == LineUnit.liter ? count * 1000 : count,
      listPrice: list,
      unitPrice: agreed,
    );
  }

  StockLevel? get available {
    final picked = product;
    if (picked == null) return null;
    var stock = picked.stock;
    for (final earlier in earlierLines) {
      if (earlier.product.id != picked.id) continue;
      stock = stockAfter(
        stock,
        sizeMl: picked.sizeMl,
        unit: earlier.unit,
        qty: earlier.qty,
      );
    }
    return stock;
  }

  SaleLineState copyWith({
    Product? Function()? product,
    LineUnit? unit,
    int? count,
    String? price,
    Map<SaleLineField, FieldError>? errors,
    SaleLine? Function()? result,
  }) {
    return SaleLineState(
      products: products,
      earlierLines: earlierLines,
      product: product == null ? this.product : product(),
      unit: unit ?? this.unit,
      count: count ?? this.count,
      price: price ?? this.price,
      errors: errors ?? this.errors,
      result: result == null ? this.result : result(),
    );
  }

  @override
  List<Object?> get props => [
    products,
    earlierLines,
    product,
    unit,
    count,
    price,
    errors,
    result,
  ];
}
```

`products` and `earlierLines` are set once by `start` and never change, so `copyWith` does not take them.
`available` replays the earlier lines of the picked product with the same `stockAfter` the sale transaction uses,
so «متاح» on 03b, 03c's «المتاح» and the saved stock agree.

`lib/features/sales/view_model/sale_line_cubit.dart`:

```dart
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/money.dart';
import '../../products/model/product.dart';
import '../model/line_unit.dart';
import '../model/sale_line.dart';
import 'sale_line_state.dart';

class SaleLineCubit extends Cubit<SaleLineState> {
  SaleLineCubit() : super(const SaleLineState());

  void start({
    required List<Product> products,
    required List<SaleLine> earlierLines,
    SaleLine? initial,
  }) {
    emit(
      SaleLineState(
        products: products,
        earlierLines: earlierLines,
        product: initial?.product,
        unit: initial?.unit ?? LineUnit.whole,
        count: initial?.count ?? 1,
        price: _digits(initial?.unitPrice),
      ),
    );
  }

  void productSelected(Product product) {
    final picked = state.copyWith(
      product: () => product,
      errors: _without(SaleLineField.product),
    );
    _emitListPrice(picked.copyWith(unit: picked.units.first));
  }

  void productCleared() {
    emit(state.copyWith(product: () => null, price: ''));
  }

  void unitChanged(LineUnit unit) => _emitListPrice(state.copyWith(unit: unit));

  void qtyChanged(int count) => emit(state.copyWith(count: count));

  void priceChanged(String text) {
    if (state.price == text) return;
    emit(state.copyWith(price: text, errors: _without(SaleLineField.price)));
  }

  void resetPrice() => _emitListPrice(state);

  void submit() {
    final errors = {
      if (state.product == null) SaleLineField.product: FieldError.required,
      if (state.price.trim().isEmpty)
        SaleLineField.price: FieldError.required
      else if (state.unitPrice == null)
        SaleLineField.price: FieldError.invalidNumber,
    };
    final line = errors.isEmpty ? state.line : null;
    emit(state.copyWith(errors: errors, result: () => line));
  }

  void _emitListPrice(SaleLineState next) {
    emit(
      next.copyWith(
        price: _digits(next.listPrice),
        errors: {...next.errors}..remove(SaleLineField.price),
      ),
    );
  }

  Map<SaleLineField, FieldError> _without(SaleLineField field) =>
      {...state.errors}..remove(field);

  static String _digits(Money? price) =>
      price == null ? '' : '${price.piasters ~/ 100}';
}
```

`lib/features/sales/view/widgets/sale_line_sheet.dart`:

```dart
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_autocomplete_field.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_icon_button.dart';
import '../../../../core/widgets/custom_numeric_input.dart';
import '../../../../core/widgets/custom_segmented_control.dart';
import '../../../../core/widgets/field_label.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../products/model/product.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/line_unit.dart';
import '../../model/sale_line.dart';
import '../../view_model/sale_line_cubit.dart';
import '../../view_model/sale_line_state.dart';
import 'struck_price.dart';

sealed class SaleLineResult extends Equatable {
  const SaleLineResult();

  @override
  List<Object?> get props => const [];
}

final class LineSaved extends SaleLineResult {
  final SaleLine line;

  const LineSaved(this.line);

  @override
  List<Object?> get props => [line];
}

final class LineRemoved extends SaleLineResult {
  const LineRemoved();
}

Future<SaleLineResult?> showSaleLineSheet(
  BuildContext context, {
  required List<Product> products,
  required List<SaleLine> earlierLines,
  SaleLine? initial,
  bool editing = false,
}) {
  return showAppBottomSheet<SaleLineResult>(
    context: context,
    builder: (sheetContext) => BlocProvider(
      create: (_) => sl<SaleLineCubit>()
        ..start(
          products: products,
          earlierLines: earlierLines,
          initial: initial,
        ),
      child: _SaleLineSheet(
        editing: editing,
        productText: initial?.product.sizedTitle(sheetContext.l10n) ?? '',
      ),
    ),
  );
}

class _SaleLineSheet extends StatefulWidget {
  final bool editing;
  final String productText;

  const _SaleLineSheet({required this.editing, required this.productText});

  @override
  State<_SaleLineSheet> createState() => _SaleLineSheetState();
}

class _SaleLineSheetState extends State<_SaleLineSheet> {
  late final TextEditingController _product;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<SaleLineCubit>();
    _product = TextEditingController(text: widget.productText)
      ..addListener(_productEdited);
    _price = TextEditingController(text: cubit.state.price)
      ..addListener(() => cubit.priceChanged(_price.text));
  }

  @override
  void dispose() {
    _product.dispose();
    _price.dispose();
    super.dispose();
  }

  void _productEdited() {
    final cubit = context.read<SaleLineCubit>();
    final picked = cubit.state.product;
    if (picked != null && _product.text != picked.sizedTitle(context.l10n)) {
      cubit.productCleared();
    }
  }

  void _writePrice(BuildContext context, SaleLineState state) {
    final text = state.price;
    if (_price.text == text) return;
    _price.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SaleLineCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<SaleLineCubit, SaleLineState>(
          listenWhen: (previous, current) => previous.price != current.price,
          listener: _writePrice,
        ),
        BlocListener<SaleLineCubit, SaleLineState>(
          listenWhen: (previous, current) => previous.result != current.result,
          listener: (context, state) {
            final line = state.result;
            if (line != null) Navigator.of(context).pop(LineSaved(line));
          },
        ),
      ],
      child: BlocBuilder<SaleLineCubit, SaleLineState>(
        buildWhen: (previous, current) =>
            previous.product != current.product ||
            previous.unit != current.unit ||
            previous.count != current.count ||
            previous.price != current.price ||
            previous.errors != current.errors,
        builder: (context, state) => AppBottomSheet(
          title: widget.editing ? l10n.saleLineEdit : l10n.saleLineAddTitle,
          footer: FormFooter(
            decorated: false,
            onPrimary: cubit.submit,
            primaryLabel: widget.editing ? l10n.saveEdit : l10n.saleLineSubmit,
            onSecondary: widget.editing
                ? () => Navigator.of(context).pop(const LineRemoved())
                : null,
            secondaryLabel: widget.editing ? l10n.delete : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s16,
            children: [
              _picker(state, l10n, cubit),
              _quantity(state, l10n, cubit),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.s8,
                children: [
                  _priceField(state, l10n),
                  ?_priceHint(state, l10n, cubit),
                ],
              ),
              _summary(state, l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _picker(
    SaleLineState state,
    AppLocalizations l10n,
    SaleLineCubit cubit,
  ) {
    final picked = state.product;
    return AppAutocompleteField(
      label: l10n.saleLineProduct,
      controller: _product,
      isRequired: true,
      prefix: const Icon(AppIcons.search),
      suffix: picked == null
          ? null
          : CustomIconButton(
              icon: AppIcons.close,
              tooltip: l10n.clear,
              style: CustomIconButtonStyle.plain,
              onTap: _product.clear,
            ),
      helper: picked == null
          ? null
          : l10n.saleLineAvailable(picked.stockLine(l10n, state.available)),
      errorText: state.errors[SaleLineField.product]?.localized(l10n),
      optionsBuilder: (query) => state.products.where(
        (option) =>
            AppAutocompleteField.matches(option.sizedTitle(l10n), query),
      ),
      displayString: (option) => option.sizedTitle(l10n),
      onSelected: cubit.productSelected,
    );
  }

  Widget _quantity(
    SaleLineState state,
    AppLocalizations l10n,
    SaleLineCubit cubit,
  ) {
    final picked = state.product;
    final stepper = _labelled(
      l10n.saleLineQuantity,
      QuantityStepper(
        semanticLabel: picked?.sizedTitle(l10n) ?? l10n.saleLineQuantity,
        value: state.count,
        min: 1,
        framed: true,
        onChanged: cubit.qtyChanged,
      ),
    );
    if (picked == null || state.units.length < 2) return stepper;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s10,
      children: [
        Expanded(
          child: _labelled(
            l10n.saleLineUnit,
            CustomSegmentedControl(
              selected: state.unit,
              segments: [
                (
                  LineUnit.whole,
                  picked.countsBottles
                      ? l10n.saleLineBottle
                      : l10n.saleLineJerrycan,
                ),
                (LineUnit.liter, l10n.saleLineLitre),
              ],
              onSegmentChanged: cubit.unitChanged,
            ),
          ),
        ),
        Expanded(child: stepper),
      ],
    );
  }

  Widget _labelled(String label, Widget control) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [
        FieldLabel(label: label),
        control,
      ],
    );
  }

  Widget _priceField(SaleLineState state, AppLocalizations l10n) {
    return CustomNumericInput(
      label: switch (state.unit) {
        LineUnit.whole =>
          state.product?.countsBottles == true
              ? l10n.saleLineBottlePrice
              : l10n.wholePrice,
        LineUnit.liter => l10n.literPrice,
      },
      controller: _price,
      allowDecimal: false,
      emphasized: true,
      suffix: l10n.currencySymbol,
      errorText: state.errors[SaleLineField.price]?.localized(l10n),
    );
  }

  Widget? _priceHint(
    SaleLineState state,
    AppLocalizations l10n,
    SaleLineCubit cubit,
  ) {
    final line = state.line;
    if (line == null || line.unitPrice == line.listPrice) return null;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s4,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s6,
          children: [
            Text(
              l10n.saleLineListPrice,
              style: TS.regular13.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            StruckPrice(amount: line.listPrice),
            CustomElevatedButton(
              variant: ButtonVariant.text,
              size: ButtonSize.compact,
              onPressed: cubit.resetPrice,
              child: Text(l10n.saleLineResetPrice),
            ),
          ],
        ),
        if (line.discount.piasters > 0)
          CustomBadge(text: _discount(line, l10n), tone: AppTone.success),
      ],
    );
  }

  Widget _summary(SaleLineState state, AppLocalizations l10n) {
    final line = state.line;
    final saving = line == null ? Money.zero : line.listTotal - line.total;
    return SummaryRow(
      label: l10n.saleLineTotal,
      amount: line?.total ?? Money.zero,
      badge: saving.piasters > 0
          ? CustomBadge(
              text: l10n.saleLineSaving(AppFormat.money(saving)),
              tone: AppTone.success,
            )
          : null,
    );
  }
}

String _discount(SaleLine line, AppLocalizations l10n) {
  final amount = AppFormat.money(line.discount);
  return switch (line.unit) {
    LineUnit.whole =>
      line.product.countsBottles
          ? l10n.saleLineDiscountBottle(amount)
          : l10n.saleLineDiscountJerrycan(amount),
    LineUnit.liter => l10n.saleLineDiscountLitre(amount),
  };
}
```

The launcher is the `BlocProvider` boundary, so it is the one place in the view that calls `sl<…>()` (D7;
`architecture.md` lets route and sheet builders resolve). The sheet rebuilds on every field but `result`; the
result emit only pops. `products` is fixed for the sheet's life, so the `optionsBuilder` closure over the built
state is current.

`lib/features/sales/sales_di.dart` (as Tasks 8, 10 and 11 left it): replace

```dart
import 'view_model/expense_cubit.dart';
```

with

```dart
import 'view_model/expense_cubit.dart';
import 'view_model/sale_line_cubit.dart';
```

and replace

```dart
  sl.registerFactory(() => ExpenseCubit(repository: sl()));
```

with

```dart
  sl.registerFactory(() => ExpenseCubit(repository: sl()));
  sl.registerFactory(SaleLineCubit.new);
```

The Cubit takes no arguments, so the constructor tear-off is the factory.

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/sales/`
Expected: all pass — the 14 Cubit tests, the 12 sheet tests and the new DI test, with everything before them.

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/sales/view_model/sale_line_state.dart lib/features/sales/view_model/sale_line_cubit.dart lib/features/sales/view/widgets/sale_line_sheet.dart lib/features/sales/sales_di.dart test/features/sales/view_model/sale_line_cubit_test.dart test/features/sales/view/widgets/sale_line_sheet_test.dart test/features/sales/sales_di_test.dart
git add lib/l10n lib/features/sales/view_model/sale_line_state.dart lib/features/sales/view_model/sale_line_cubit.dart lib/features/sales/view/widgets/sale_line_sheet.dart lib/features/sales/sales_di.dart test/features/sales/view_model/sale_line_cubit_test.dart test/features/sales/view/widgets/sale_line_sheet_test.dart test/features/sales/sales_di_test.dart
git commit -m "Add the add-item sheet and its Cubit" -m "The sheet picks an item, its unit and count, and a price that starts at the list price; it pops the line, or LineRemoved in edit mode. The stock it offers leaves out the invoice's earlier lines of the same item." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```


---

### Task 15: `NewSaleCubit`

**Files:**
- Create: `lib/features/sales/view_model/new_sale_state.dart`, `lib/features/sales/view_model/new_sale_cubit.dart`
- Modify: `lib/features/sales/sales_di.dart` (extended by Tasks 8, 10, 11 and 14; additive)
- Test: `test/features/sales/view_model/new_sale_cubit_test.dart`, `test/features/sales/sales_di_test.dart` (additive)

**Interfaces:**
- Consumes: `SalesRepository.getCustomers()` and `add(SaleDraft)` (Task 8); `ProductsRepository.getAll()` and
  `Product.isStopped` (products); `Customer`, `SaleLine` (`total`, `listTotal`), `SaleDraft`, `Shortage` and
  `shortageFor(SaleLine, Iterable<SaleLine>)` (Task 5); `DigitsInputFormatter.wholeNumber`, `FieldError.tooLarge`
  (Task 1); `SearchText.fold`; `MockSalesRepository`, `sampleCustomer`, `sampleLine`, `sampleSaleDraft`
  (Tasks 5 and 8) and `MockProductsRepository`, `sampleProduct` (`test/support/products.dart`).
- Produces:
  - `enum SaleField { customerName, phone, plate, paidNow, lines }`;
  - `enum NewSaleStatus { loading, loadFailed, editing, confirmShortage, inProgress, saved, failed }`;
  - `final class NewSaleState extends Equatable` —
    `const NewSaleState({List<Customer> customers = const [], List<Product> products = const [], Map<SaleField, String> input = const {}, bool isDebt = false, List<SaleLine> lines = const [], Map<SaleField, FieldError> errors = const {}, SaleLine? pending, int? pendingIndex, bool phoneFromMatch = false, NewSaleStatus status = NewSaleStatus.loading, Failure? failure})`
    with `String text(SaleField field)`, `Customer? get match`, `Money get total`, `Money get listTotal`,
    `Money get saving`, `Money get paidNow`, `Money get remaining`, `Shortage? shortageAt(int index)`,
    `Shortage? get pendingShortage`, `bool get isBusy` and
    `NewSaleState copyWith({List<Customer>? customers, List<Product>? products, Map<SaleField, String>? input, bool? isDebt, List<SaleLine>? lines, Map<SaleField, FieldError>? errors, SaleLine? Function()? pending, int? Function()? pendingIndex, bool? phoneFromMatch, NewSaleStatus? status, Failure? Function()? failure})`;
  - `class NewSaleCubit extends Cubit<NewSaleState>` —
    `NewSaleCubit({required SalesRepository repository, required ProductsRepository productsRepository})` with
    `final SalesRepository repository;`, `final ProductsRepository productsRepository;`, `Future<void> start()`,
    `void fieldChanged(SaleField field, String text)`, `void paymentChanged(bool isDebt)`,
    `void addLine(SaleLine line)`, `void updateLine(int index, SaleLine line)`, `void removeLine(int index)`,
    `void confirmShortage()`, `void cancelShortage()`, `Future<void> submit()`;
  - `sl.registerFactory(() => NewSaleCubit(repository: sl(), productsRepository: sl()))` in `initSales()`.

How the pieces fit:
- **The phone rule (D6, Review Focus 5).** `phoneFromMatch` says the phone field holds what a match put there. A
  name change that changes the match first clears a phone that is still `phoneFromMatch`, then fills an empty
  phone from the new match. So losing the match clears the filled phone, and switching from one customer to
  another brings the second one's phone (or none). Typing in the phone clears `phoneFromMatch`. The early
  return on an unchanged value comes first, so 03's controller write-back of a filled phone never clears it.
- **Confirm-then-continue is a status (D8).** `addLine` and `updateLine` stage the line as `pending` (with
  `pendingIndex` for an edit) and ask `pendingShortage`, which checks the pending line against the lines before
  it: all lines for a new one, `lines.take(pendingIndex)` for an edit, the same rule as `shortageAt`. A
  shortage emits `confirmShortage` and leaves `lines` alone. `confirmShortage()` applies the pending line;
  `cancelShortage()` drops it and returns to `editing`. Both clear `pending` and `pendingIndex`, so the view
  reads them before it calls either, and an equal confirmation can fire again.
- **`start()` emits `loading` first** (and clears the failure), so a retry from `loadFailed` shows the spinner
  again. The two reads run together; either failing gives `loadFailed` with its failure. Stopped products are
  left out.
- **A failure keeps the input.** `submit()` emits `inProgress`, then `saved` or `failed` with the failure. Nothing
  else changes. `isBusy` is `inProgress` or `saved`, so a second tap while saving, or one after it saved, does
  nothing (Review Focus 1).
- **The draft.** `customerId` is the match's id, or null for a new name. `customerName` is the trimmed name. A
  cash draft carries no phone, no plate and `Money.zero`, whatever was typed. A deferred draft carries the
  trimmed plate, the phone or null when it is empty, and `paidNow`.
- **Validation.** The name is required. At least one line is required (`errors[SaleField.lines] =
  FieldError.required`, which 03 words as «ضيف صنف واحد على الأقل»). On a deferred sale the plate is required, and
  «المدفوع دلوقتي» must be empty (0) or a whole number of 0 or more (`invalidNumber` otherwise, a typed minus
  included) and below the total (`tooLarge` at or above it). `tooLarge` is checked only when there are lines.
  `paymentChanged` drops the plate and payment errors; adding a line drops the lines error; typing drops that
  field's error.
- `pendingShortage` is the one addition to the contract's getters. The Cubit and the view both use it, so the
  "lines before it" rule lives in one place.

- [ ] **Step 1: Write the failing test** — `test/features/sales/view_model/new_sale_cubit_test.dart`

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_draft.dart';
import 'package:oil/features/sales/model/stock.dart';
import 'package:oil/features/sales/view_model/new_sale_cubit.dart';
import 'package:oil/features/sales/view_model/new_sale_state.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  final mobil = sampleProduct(name: 'Mobil Super 5W-30');
  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
  );
  final stopped = sampleProduct(
    id: 3,
    brand: 'Valvoline',
    grade: '15W-40',
    stoppedAt: DateTime(2026, 8, 2),
  );
  final mohamed = sampleCustomer(phone: '01012345678');
  final hassan = sampleCustomer(id: 2, name: 'حسن علي', phone: '01198765432');
  final mahmoud = sampleCustomer(id: 3, name: 'محمود عبد الله');
  final short = sampleLine(product: castrol, unit: LineUnit.liter, qty: 6000);

  late MockSalesRepository repository;
  late MockProductsRepository productsRepository;
  late NewSaleCubit cubit;
  late List<NewSaleStatus> statuses;

  setUpAll(() => registerFallbackValue(sampleSaleDraft()));

  setUp(() {
    repository = MockSalesRepository();
    productsRepository = MockProductsRepository();
    when(
      () => repository.getCustomers(),
    ).thenAnswer((_) async => Right([mohamed, hassan, mahmoud]));
    when(
      () => productsRepository.getAll(),
    ).thenAnswer((_) async => Right([mobil, castrol, stopped]));
    cubit = NewSaleCubit(
      repository: repository,
      productsRepository: productsRepository,
    );
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  void typeName(String text) =>
      cubit.fieldChanged(SaleField.customerName, text);

  String phone() => cubit.state.text(SaleField.phone);

  test('start loads the customers and only the active products', () async {
    await cubit.start();

    expect(cubit.state.status, NewSaleStatus.editing);
    expect(cubit.state.customers, [mohamed, hassan, mahmoud]);
    expect(cubit.state.products, [mobil, castrol]);
  });

  test('a failed read stops the load, and a retry loads again', () async {
    when(
      () => repository.getCustomers(),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await cubit.start();

    expect(cubit.state.status, NewSaleStatus.loadFailed);
    expect(cubit.state.failure, isA<DatabaseFailure>());

    when(
      () => repository.getCustomers(),
    ).thenAnswer((_) async => Right([mohamed]));
    await cubit.start();

    expect(
      statuses,
      containsAllInOrder([
        NewSaleStatus.loadFailed,
        NewSaleStatus.loading,
        NewSaleStatus.editing,
      ]),
    );
    expect(cubit.state.failure, isNull);
  });

  test('a failed product read stops the load too', () async {
    when(
      () => productsRepository.getAll(),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));

    await cubit.start();

    expect(cubit.state.status, NewSaleStatus.loadFailed);
    expect(cubit.state.failure, isA<DatabaseFailure>());
  });

  test(
    'a typed name matches a customer whatever the spacing or spelling',
    () async {
      await cubit.start();

      typeName(' محمد  فتحى ');
      expect(cubit.state.match, mohamed);

      typeName('محمد');
      expect(cubit.state.match, isNull);
    },
  );

  group('the phone a customer brings', () {
    setUp(() => cubit.start());

    test('typing their name fills an empty phone', () {
      typeName('محمد فتحي');

      expect((phone(), cubit.state.phoneFromMatch), ('01012345678', true));
    });

    test('a name that stops matching clears the phone it filled', () {
      typeName('محمد فتحي');
      typeName('محمد فتحي السيد');

      expect((phone(), cubit.state.phoneFromMatch), ('', false));
    });

    test('another customer brings their own phone, or none', () {
      typeName('محمد فتحي');
      typeName('حسن علي');

      expect((phone(), cubit.state.phoneFromMatch), ('01198765432', true));

      typeName('محمود عبد الله');

      expect((phone(), cubit.state.phoneFromMatch), ('', false));
    });

    test('a phone the user typed is never replaced or cleared', () {
      cubit.fieldChanged(SaleField.phone, '01000000000');
      typeName('محمد فتحي');

      expect((phone(), cubit.state.phoneFromMatch), ('01000000000', false));

      cubit.fieldChanged(SaleField.phone, '');
      typeName('محمد');
      typeName('محمد فتحي');
      cubit.fieldChanged(SaleField.phone, '01011111111');
      typeName('كريم مصطفى');

      expect((phone(), cubit.state.phoneFromMatch), ('01011111111', false));
    });
  });

  test(
    'an empty sale asks for the name and a line, and saves nothing',
    () async {
      await cubit.start();

      await cubit.submit();

      expect(cubit.state.errors, {
        SaleField.customerName: FieldError.required,
        SaleField.lines: FieldError.required,
      });
      verifyNever(() => repository.add(any()));
    },
  );

  test('typing the name or adding a line clears its error', () async {
    await cubit.start();
    await cubit.submit();

    typeName('م');
    cubit.addLine(sampleLine(product: mobil));

    expect(cubit.state.errors, isEmpty);
  });

  test(
    'a deferred sale needs a plate and pays less than the total now',
    () async {
      await cubit.start();
      typeName('محمد فتحي');
      cubit
        ..addLine(sampleLine(product: mobil))
        ..paymentChanged(true);

      await cubit.submit();
      expect(cubit.state.errors, {SaleField.plate: FieldError.required});

      cubit
        ..fieldChanged(SaleField.plate, 'ن ص ق 7310')
        ..fieldChanged(SaleField.paidNow, '1,900');
      await cubit.submit();
      expect(cubit.state.errors, {SaleField.paidNow: FieldError.tooLarge});

      cubit.fieldChanged(SaleField.paidNow, '-5');
      await cubit.submit();
      expect(cubit.state.errors, {SaleField.paidNow: FieldError.invalidNumber});

      verifyNever(() => repository.add(any()));
    },
  );

  test(
    'a cash sale sends no phone, plate or payment, whatever was typed',
    () async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
      await cubit.start();
      final line = sampleLine(product: mobil);
      typeName('  كريم مصطفى ');
      cubit
        ..addLine(line)
        ..paymentChanged(true)
        ..fieldChanged(SaleField.phone, '01000000000')
        ..fieldChanged(SaleField.paidNow, '5000');
      await cubit.submit();

      cubit.paymentChanged(false);
      expect(cubit.state.errors, isEmpty);

      await cubit.submit();

      verify(
        () => repository.add(
          SaleDraft(
            customerName: 'كريم مصطفى',
            isDebt: false,
            paidNow: Money.zero,
            lines: [line],
          ),
        ),
      ).called(1);
      expect(
        statuses,
        containsAllInOrder([NewSaleStatus.inProgress, NewSaleStatus.saved]),
      );
    },
  );

  test(
    'a deferred sale sends the customer, the phone, the plate and the payment',
    () async {
      when(
        () => repository.add(any()),
      ).thenAnswer((_) async => const Right(1065));
      await cubit.start();
      final line = sampleLine(product: mobil);
      typeName('محمد فتحي');
      cubit
        ..addLine(line)
        ..paymentChanged(true)
        ..fieldChanged(SaleField.plate, ' ن ص ق 7310 ')
        ..fieldChanged(SaleField.paidNow, '1,000');

      await cubit.submit();

      verify(
        () => repository.add(
          SaleDraft(
            customerId: 1,
            customerName: 'محمد فتحي',
            phone: '01012345678',
            isDebt: true,
            plate: 'ن ص ق 7310',
            paidNow: const Money.pounds(1000),
            lines: [line],
          ),
        ),
      ).called(1);
      expect(cubit.state.status, NewSaleStatus.saved);
    },
  );

  test(
    'a deferred sale with nothing paid and no phone sends zero and no phone',
    () async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
      await cubit.start();
      final line = sampleLine(product: mobil);
      typeName('كريم مصطفى');
      cubit
        ..addLine(line)
        ..paymentChanged(true)
        ..fieldChanged(SaleField.plate, 'ن ص ق 7310');

      await cubit.submit();

      verify(
        () => repository.add(
          SaleDraft(
            customerName: 'كريم مصطفى',
            isDebt: true,
            plate: 'ن ص ق 7310',
            paidNow: Money.zero,
            lines: [line],
          ),
        ),
      ).called(1);
    },
  );

  test(
    'frame 03 adds up: 3,090, 3,190 at list prices, 100 saved, 2,090 left',
    () async {
      await cubit.start();
      cubit
        ..addLine(
          sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
        )
        ..addLine(
          sampleLine(
            product: castrol,
            unit: LineUnit.liter,
            qty: 6000,
            listPrice: const Money.pounds(215),
          ),
        )
        ..confirmShortage()
        ..paymentChanged(true)
        ..fieldChanged(SaleField.paidNow, '1,000');

      final state = cubit.state;
      expect(
        (
          state.total,
          state.listTotal,
          state.saving,
          state.paidNow,
          state.remaining,
        ),
        (
          const Money.pounds(3090),
          const Money.pounds(3190),
          const Money.pounds(100),
          const Money.pounds(1000),
          const Money.pounds(2090),
        ),
      );
      expect(state.shortageAt(0), isNull);
      expect(
        state.shortageAt(1),
        isA<Shortage>().having(
          (shortage) =>
              (shortage.requested, shortage.available, shortage.after),
          'requested, available, after',
          (6000, 4000, -2000),
        ),
      );
    },
  );

  test(
    '3 L from 12 jerrycans and 2.5 L loose opens one and is no shortage',
    () async {
      await cubit.start();
      final line = sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000);

      cubit.addLine(line);

      expect(cubit.state.lines, [line]);
      expect(cubit.state.status, NewSaleStatus.editing);
      expect(cubit.state.pending, isNull);
      expect(cubit.state.shortageAt(0), isNull);
    },
  );

  test('a line beyond the stock waits, and a confirmation adds it', () async {
    await cubit.start();

    cubit.addLine(short);

    expect(cubit.state.status, NewSaleStatus.confirmShortage);
    expect(cubit.state.pending, short);
    expect(cubit.state.pendingIndex, isNull);
    expect(cubit.state.pendingShortage?.after, -2000);
    expect(cubit.state.lines, isEmpty);

    cubit.confirmShortage();

    expect(cubit.state.lines, [short]);
    expect(cubit.state.status, NewSaleStatus.editing);
    expect(cubit.state.pending, isNull);
    expect(cubit.state.shortageAt(0), isNotNull);
  });

  test('a cancelled shortage fires again for the same line', () async {
    await cubit.start();

    cubit
      ..addLine(short)
      ..cancelShortage();

    expect(cubit.state.status, NewSaleStatus.editing);
    expect(cubit.state.pending, isNull);
    expect(cubit.state.lines, isEmpty);

    cubit.addLine(short);
    await Future<void>.delayed(Duration.zero);

    expect(
      statuses.where((status) => status == NewSaleStatus.confirmShortage),
      hasLength(2),
    );
  });

  test('an edit is checked against the lines before it only', () async {
    await cubit.start();
    cubit
      ..addLine(sampleLine(product: mobil, qty: 10))
      ..addLine(sampleLine(product: mobil))
      ..updateLine(0, sampleLine(product: mobil, qty: 11));

    expect(cubit.state.status, NewSaleStatus.editing);
    expect(cubit.state.lines.first, sampleLine(product: mobil, qty: 11));
    expect(cubit.state.shortageAt(1), isNotNull);

    final more = sampleLine(product: mobil, qty: 3);
    cubit.updateLine(1, more);

    expect(cubit.state.status, NewSaleStatus.confirmShortage);
    expect((cubit.state.pending, cubit.state.pendingIndex), (more, 1));
    expect(cubit.state.lines[1], sampleLine(product: mobil));

    cubit.confirmShortage();

    expect(cubit.state.lines, [sampleLine(product: mobil, qty: 11), more]);
    expect(cubit.state.pendingIndex, isNull);
  });

  test('removing a line drops just that one', () async {
    await cubit.start();
    final litres = sampleLine(product: mobil, unit: LineUnit.liter, qty: 1000);

    cubit
      ..addLine(sampleLine(product: mobil))
      ..addLine(litres)
      ..removeLine(0);

    expect(cubit.state.lines, [litres]);
  });

  test('a second tap while saving, or after, saves one sale', () async {
    final saving = Completer<Either<Failure, int>>();
    when(() => repository.add(any())).thenAnswer((_) => saving.future);
    await cubit.start();
    typeName('محمد فتحي');
    cubit.addLine(sampleLine(product: mobil));

    final first = cubit.submit();
    await cubit.submit();
    saving.complete(const Right(1));
    await first;
    await cubit.submit();

    verify(() => repository.add(any())).called(1);
    expect(
      statuses,
      containsAllInOrder([NewSaleStatus.inProgress, NewSaleStatus.saved]),
    );
  });

  test(
    'a failed save keeps the input, and a second failure fires again',
    () async {
      when(
        () => repository.add(any()),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
      await cubit.start();
      final line = sampleLine(product: mobil);
      typeName('محمد فتحي');
      cubit.addLine(line);

      await cubit.submit();
      await cubit.submit();

      expect(
        statuses.where((status) => status == NewSaleStatus.failed),
        hasLength(2),
      );
      expect(cubit.state.failure, isA<DatabaseFailure>());
      expect(cubit.state.text(SaleField.customerName), 'محمد فتحي');
      expect(cubit.state.lines, [line]);
    },
  );
}
```

The stock cases use `sampleProduct()`'s «12 جركن · 2.5 لتر سايب» on a 4 L jerrycan. Review Focus 2's line opens one
jerrycan (11 sealed, 3.5 L loose, which Task 5 pins) and stays covered, so the line is added with no
confirmation. In the edit case, 10 then 2 jerrycans use all 12; raising the first to 11 is still covered by
itself, though it pushes the second line short (its card turns red, with no question asked); raising the second
to 3 against the 11 before it asks.

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/sales/view_model/new_sale_cubit_test.dart`
Expected: compilation error, `new_sale_cubit.dart` and `new_sale_state.dart` do not exist.

- [ ] **Step 3: Implement**

`lib/features/sales/view_model/new_sale_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/search_text.dart';
import '../../products/model/product.dart';
import '../model/customer.dart';
import '../model/sale_line.dart';
import '../model/stock.dart';

enum SaleField { customerName, phone, plate, paidNow, lines }

enum NewSaleStatus {
  loading,
  loadFailed,
  editing,
  confirmShortage,
  inProgress,
  saved,
  failed,
}

final class NewSaleState extends Equatable {
  final List<Customer> customers;
  final List<Product> products;
  final Map<SaleField, String> input;
  final bool isDebt;
  final List<SaleLine> lines;
  final Map<SaleField, FieldError> errors;
  final SaleLine? pending;
  final int? pendingIndex;
  final bool phoneFromMatch;
  final NewSaleStatus status;
  final Failure? failure;

  const NewSaleState({
    this.customers = const [],
    this.products = const [],
    this.input = const {},
    this.isDebt = false,
    this.lines = const [],
    this.errors = const {},
    this.pending,
    this.pendingIndex,
    this.phoneFromMatch = false,
    this.status = NewSaleStatus.loading,
    this.failure,
  });

  String text(SaleField field) => (input[field] ?? '').trim();

  Customer? get match {
    final name = SearchText.fold(text(SaleField.customerName));
    if (name.isEmpty) return null;
    for (final customer in customers) {
      if (SearchText.fold(customer.name) == name) return customer;
    }
    return null;
  }

  Money get total => lines.fold(Money.zero, (sum, line) => sum + line.total);

  Money get listTotal =>
      lines.fold(Money.zero, (sum, line) => sum + line.listTotal);

  Money get saving => listTotal - total;

  Money get paidNow => Money.pounds(
    DigitsInputFormatter.wholeNumber(text(SaleField.paidNow)) ?? 0,
  );

  Money get remaining => total - paidNow;

  Shortage? shortageAt(int index) =>
      shortageFor(lines[index], lines.take(index));

  Shortage? get pendingShortage {
    final line = pending;
    if (line == null) return null;
    return shortageFor(line, lines.take(pendingIndex ?? lines.length));
  }

  bool get isBusy => switch (status) {
    NewSaleStatus.inProgress || NewSaleStatus.saved => true,
    NewSaleStatus.loading ||
    NewSaleStatus.loadFailed ||
    NewSaleStatus.editing ||
    NewSaleStatus.confirmShortage ||
    NewSaleStatus.failed => false,
  };

  NewSaleState copyWith({
    List<Customer>? customers,
    List<Product>? products,
    Map<SaleField, String>? input,
    bool? isDebt,
    List<SaleLine>? lines,
    Map<SaleField, FieldError>? errors,
    SaleLine? Function()? pending,
    int? Function()? pendingIndex,
    bool? phoneFromMatch,
    NewSaleStatus? status,
    Failure? Function()? failure,
  }) {
    return NewSaleState(
      customers: customers ?? this.customers,
      products: products ?? this.products,
      input: input ?? this.input,
      isDebt: isDebt ?? this.isDebt,
      lines: lines ?? this.lines,
      errors: errors ?? this.errors,
      pending: pending == null ? this.pending : pending(),
      pendingIndex: pendingIndex == null ? this.pendingIndex : pendingIndex(),
      phoneFromMatch: phoneFromMatch ?? this.phoneFromMatch,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [
    customers,
    products,
    input,
    isDebt,
    lines,
    errors,
    pending,
    pendingIndex,
    phoneFromMatch,
    status,
    failure,
  ];
}
```

`lib/features/sales/view_model/new_sale_cubit.dart`:

```dart
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../products/data/products_repository.dart';
import '../data/sales_repository.dart';
import '../model/sale_draft.dart';
import '../model/sale_line.dart';
import 'new_sale_state.dart';

class NewSaleCubit extends Cubit<NewSaleState> {
  final SalesRepository repository;
  final ProductsRepository productsRepository;

  NewSaleCubit({required this.repository, required this.productsRepository})
    : super(const NewSaleState());

  Future<void> start() async {
    emit(state.copyWith(status: NewSaleStatus.loading, failure: () => null));
    final (customers, products) = await (
      repository.getCustomers(),
      productsRepository.getAll(),
    ).wait;
    if (isClosed) return;
    emit(
      customers.fold(
        _loadFailed,
        (customers) => products.fold(
          _loadFailed,
          (products) => state.copyWith(
            customers: customers,
            products: [
              for (final product in products)
                if (!product.isStopped) product,
            ],
            status: NewSaleStatus.editing,
          ),
        ),
      ),
    );
  }

  void fieldChanged(SaleField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    final input = {...state.input, field: text};
    var phoneFromMatch = field != SaleField.phone && state.phoneFromMatch;
    if (field == SaleField.customerName) {
      final match = state.copyWith(input: input).match;
      if (match != state.match) {
        if (phoneFromMatch) input[SaleField.phone] = '';
        final phone = match?.phone ?? '';
        phoneFromMatch =
            phone.isNotEmpty && (input[SaleField.phone] ?? '').trim().isEmpty;
        if (phoneFromMatch) input[SaleField.phone] = phone;
      }
    }
    emit(
      state.copyWith(
        input: input,
        errors: _cleared(field),
        phoneFromMatch: phoneFromMatch,
      ),
    );
  }

  void paymentChanged(bool isDebt) {
    if (state.isDebt == isDebt) return;
    emit(
      state.copyWith(
        isDebt: isDebt,
        errors: {...state.errors}
          ..remove(SaleField.plate)
          ..remove(SaleField.paidNow),
      ),
    );
  }

  void addLine(SaleLine line) => _place(line, null);

  void updateLine(int index, SaleLine line) => _place(line, index);

  void removeLine(int index) {
    emit(state.copyWith(lines: [...state.lines]..removeAt(index)));
  }

  void confirmShortage() {
    final line = state.pending;
    if (line == null) return;
    emit(
      _withLine(line, state.pendingIndex).copyWith(
        status: NewSaleStatus.editing,
        pending: () => null,
        pendingIndex: () => null,
      ),
    );
  }

  void cancelShortage() {
    emit(
      state.copyWith(
        status: NewSaleStatus.editing,
        pending: () => null,
        pendingIndex: () => null,
      ),
    );
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final errors = <SaleField, FieldError>{};
    final draft = _validate(errors);
    if (draft == null) {
      emit(state.copyWith(errors: errors, status: NewSaleStatus.editing));
      return;
    }
    emit(state.copyWith(errors: const {}, status: NewSaleStatus.inProgress));
    final result = await repository.add(draft);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: NewSaleStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: NewSaleStatus.saved),
      ),
    );
  }

  void _place(SaleLine line, int? index) {
    final staged = state.copyWith(
      pending: () => line,
      pendingIndex: () => index,
    );
    emit(
      staged.pendingShortage == null
          ? _withLine(line, index)
          : staged.copyWith(status: NewSaleStatus.confirmShortage),
    );
  }

  NewSaleState _withLine(SaleLine line, int? index) => state.copyWith(
    lines: index == null
        ? [...state.lines, line]
        : ([...state.lines]..[index] = line),
    errors: _cleared(SaleField.lines),
  );

  NewSaleState _loadFailed(Failure failure) =>
      state.copyWith(status: NewSaleStatus.loadFailed, failure: () => failure);

  Map<SaleField, FieldError>? _cleared(SaleField field) =>
      state.errors.containsKey(field)
      ? ({...state.errors}..remove(field))
      : null;

  SaleDraft? _validate(Map<SaleField, FieldError> errors) {
    final name = state.text(SaleField.customerName);
    final plate = state.text(SaleField.plate);
    final phone = state.text(SaleField.phone);
    if (name.isEmpty) errors[SaleField.customerName] = FieldError.required;
    if (state.lines.isEmpty) errors[SaleField.lines] = FieldError.required;
    if (state.isDebt) {
      if (plate.isEmpty) errors[SaleField.plate] = FieldError.required;
      final paid = state.text(SaleField.paidNow);
      final pounds = paid.isEmpty ? 0 : DigitsInputFormatter.wholeNumber(paid);
      if (pounds == null || pounds < 0) {
        errors[SaleField.paidNow] = FieldError.invalidNumber;
      } else if (state.lines.isNotEmpty &&
          Money.pounds(pounds).compareTo(state.total) >= 0) {
        errors[SaleField.paidNow] = FieldError.tooLarge;
      }
    }
    if (errors.isNotEmpty) return null;
    return SaleDraft(
      customerId: state.match?.id,
      customerName: name,
      phone: state.isDebt && phone.isNotEmpty ? phone : null,
      isDebt: state.isDebt,
      plate: state.isDebt ? plate : null,
      paidNow: state.isDebt ? state.paidNow : Money.zero,
      lines: state.lines,
    );
  }
}
```

`start()` reads both lists at once through the record `.wait` from `dart:async`; neither future throws, since
`guard()` turns errors into `Left`. The fold keeps the first failure. A staged line that is covered goes straight
in through `_withLine`; one that is not keeps `lines` as they were and waits in `pending`.

`lib/features/sales/sales_di.dart`: replace

```dart
import 'view_model/expense_cubit.dart';
import 'view_model/sale_line_cubit.dart';
```

with

```dart
import 'view_model/expense_cubit.dart';
import 'view_model/new_sale_cubit.dart';
import 'view_model/sale_line_cubit.dart';
```

and replace

```dart
  sl.registerFactory(SaleLineCubit.new);
}
```

with

```dart
  sl.registerFactory(SaleLineCubit.new);
  sl.registerFactory(
    () => NewSaleCubit(repository: sl(), productsRepository: sl()),
  );
}
```

`test/features/sales/sales_di_test.dart` (as Tasks 8, 10, 11 and 14 left it): replace

```dart
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
```

with

```dart
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
```

replace

```dart
import 'package:oil/features/sales/view_model/expense_cubit.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';
```

with

```dart
import 'package:oil/features/sales/view_model/expense_cubit.dart';
import 'package:oil/features/sales/view_model/new_sale_cubit.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';
```

and append inside `main()`, after the last test:

```dart
  test('every new sale gets its own NewSaleCubit on the shared repositories', () {
    final first = sl<NewSaleCubit>();
    final second = sl<NewSaleCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
    expect(first.repository, same(sl<SalesRepository>()));
    expect(first.productsRepository, same(sl<ProductsRepository>()));
  });
```

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/features/sales/view_model/new_sale_cubit_test.dart test/features/sales/sales_di_test.dart`
Expected: `+27: All tests passed!` (22 Cubit tests; 5 DI tests, one each from Tasks 8, 10, 11, 14 and this one).

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 5: Format and commit**

```bash
dart format lib/features/sales/view_model/new_sale_state.dart lib/features/sales/view_model/new_sale_cubit.dart lib/features/sales/sales_di.dart test/features/sales/view_model/new_sale_cubit_test.dart test/features/sales/sales_di_test.dart
git add lib/features/sales/view_model/new_sale_state.dart lib/features/sales/view_model/new_sale_cubit.dart lib/features/sales/sales_di.dart test/features/sales/view_model/new_sale_cubit_test.dart test/features/sales/sales_di_test.dart
git commit -m "Add NewSaleCubit: the sale form, the matched phone and the shortage confirmation" -m "A matched customer fills an empty phone, and losing the match clears it unless it was edited. A line beyond the stock waits as pending under confirmShortage until it is confirmed or cancelled. A cash draft carries no phone, plate or payment, a second tap while saving saves once, and a failure keeps the input." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 16: The new-sale screen (03)

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`)
- Create: `lib/features/sales/view/new_sale_view.dart`
- Modify: `lib/app/routes/app_router.dart`, `lib/core/widgets/form_footer.dart` (`heightFactor: 1` on the leading `Align`)
- Test: `test/features/sales/view/new_sale_view_test.dart`, `test/app/routes/app_router_test.dart`, `test/core/widgets/form_footer_test.dart`

**Interfaces:**
- Consumes: `NewSaleCubit`, `NewSaleState` (`input`, `isDebt`, `lines`, `errors`, `status`, `failure`, `products`,
  `customers`, `pending`, `pendingIndex`, `text`, `total`, `listTotal`, `saving`, `remaining`, `shortageAt`,
  `pendingShortage`, `isBusy`), `SaleField`, `NewSaleStatus` (Task 15); `SaleLineCard`, `DeferredRemainderField`,
  `showStockShortageSheet` and the key `saleLineEdit` (Task 13); `showSaleLineSheet`, `LineSaved`, `LineRemoved`,
  `SaleLineCubit` (Task 14); `FormFooter(caption:)`, `CustomElevatedButton(variant: text, tone:)` (Task 3);
  `FieldError.tooLarge` (Task 1); `AppRoutes.newSalePath` and the keys `newSale`, `total` (Task 12); the existing
  keys `cancel`, `currencySymbol`, `genericError`, `retry`; `AppScaffold`, `AppAutocompleteField`, `SectionCard`,
  `SectionHeader`, `CustomSegmentedControl`, `CalloutPanel`, `CustomNumericInput`, `CustomTextInput`, `MoneyText`,
  `CustomErrorView`, `ScrollableCenter`, `CustomSnackBar`; `sampleProduct`, `sampleLine`, `sampleCustomer`,
  `testRouterApp`, `loadAppFonts`, `settleSnackBar`, `testLocales`, `initTestDependencies`.
- Produces: `NewSaleView` (`const NewSaleView({Key? key})`, reads `NewSaleCubit` from context); the root route
  `AppRoutes.newSalePath` built as
  `BlocProvider(create: (_) => sl<NewSaleCubit>()..start(), child: const NewSaleView())`; l10n keys
  `newSaleCustomer`, `newSaleLinesHeader(int count)`, `newSaleAddLine`, `newSaleNoLines`, `newSalePayment`,
  `newSaleCash`, `newSaleDebt`, `newSaleDebtDetails`, `newSalePaidNow`, `newSaleRemaining`, `newSalePlate`,
  `newSalePhone`, `newSalePhoneHint`, `newSaleNoPhone`, `newSaleListTotal(String amount)`,
  `newSaleSaving(String amount)`, `newSaleSave`, `newSaleSaved`.

Layout (frame 03, spec "New sale"):
- `AppScaffold(title: بيع جديد)` with the back button and a grey text «إلغاء» at the end
  (`CustomElevatedButton(variant: text, tone: neutral, size: compact)`). Both pop without asking.
- A `BlocBuilder` on `status` switches the body: a spinner while loading, `CustomErrorView` with retry
  (`start()`) after a failed read, and the form in every other status. So the form stays drawn under 03c and
  while saving. The footer shows only with the form.
- **Card 1:** `AppAutocompleteField` «اسم العميل *» with `AppIcons.customers` at the start, matching folded names.
- **Card 2:** `SectionHeader` «الأصناف · N» with a text «+ إضافة صنف» at the end. After a submit with no lines, the
  error «ضيف صنف واحد على الأقل» shows under it, styled like a field error. Then a `SaleLineCard` per line, with
  `state.shortageAt(index)`. Its pencil opens 03b with `editing: true` and the lines before it.
- **Card 3:** `SectionHeader` «طريقة الدفع» with a compact `CustomSegmentedControl` كاش / آجل at the end, as the
  gallery already draws it. آجل adds the warning `CalloutPanel` «بيانات الآجل» with two rows of equal halves,
  built like 05's `row()`. The first row is «المدفوع دلوقتي» (`CustomNumericInput(allowDecimal: false, suffix:
  ج.م)`) beside `DeferredRemainderField` «الباقي آجل». The second is «رقم اللوحة *» beside «رقم التليفون»
  (`CustomTextInput`, optional, hint «01xxxxxxxxx», phone keyboard, left to right, ASCII digits). While the phone
  is empty, the amber «من غير تليفون هيبقى صعب تتابع الدين» runs under both rows.
- **Footer:** `FormFooter` with `leading` «الأصناف 3,190 قبل الخصم» (only with a saving), «الإجمالي» and
  `MoneyText(total, size: lg)`. The `caption` «وفّر 100 ج.م» shows only with a saving, styled like Task 3's
  gallery entry. The primary is «حفظ الفاتورة» with `AppIcons.sales` (D1, not the frame's «حفظ وإصدار
  الفاتورة»). A `BlocSelector` on the busy flag and the totals rebuilds it.
- **Listeners:** on `status`, `saved` shows «اتحفظت الفاتورة» and pops, `failed` shows the localized failure and
  stays, and `confirmShortage` runs the shortage flow. On the phone's input, a second listener writes the phone
  controller when its text differs. The Cubit ignores an unchanged value, so the write never echoes back.
- **The shortage flow (D8):** read `pending`, `pendingIndex` and `pendingShortage` before awaiting anything, and
  open 03c. `true` calls `confirmShortage()`. Anything else calls `cancelShortage()` and reopens 03b with
  `initial: pending`, `editing: pendingIndex != null` and the lines before it. 03b's result goes to `addLine`, or
  to `updateLine`/`removeLine(pendingIndex)`, exactly as a pencil edit does. `if (!mounted) return;` follows each
  await.

The State owns a controller per text field (`SaleField.values` without `lines`). Each sends its text to
`fieldChanged`, as 05 does. The phone is a `CustomTextInput`, so Task 17's grouping never touches it; «المدفوع
دلوقتي» is a `CustomNumericInput` and groups once Task 17 lands, which `paidNow` already parses through
`wholeNumber`.

New keys, not reuse: the segments say «كاش»/«آجل» like 02's badges, but `saleBadgeDebt` means "nothing paid yet",
and «إضافة صنف» is 03b's title as well as this button. Each role gets its own key, so either can change alone.

- [ ] **Step 1: Add the strings**

`lib/l10n/arb/app_ar.arb` ends with Task 14's last entry. Replace

```json
  "@saleLineSubmit": { "description": "Adds the line to the invoice" }
}
```

with

```json
  "@saleLineSubmit": { "description": "Adds the line to the invoice" },
  "newSaleCustomer": "اسم العميل",
  "@newSaleCustomer": { "description": "Customer name field on the new-sale screen" },
  "newSaleLinesHeader": "الأصناف · {count}",
  "@newSaleLinesHeader": {
    "description": "Header over the invoice's lines, with how many there are",
    "placeholders": { "count": { "type": "int" } }
  },
  "newSaleAddLine": "إضافة صنف",
  "@newSaleAddLine": { "description": "New-sale screen button that opens the add-item sheet" },
  "newSaleNoLines": "ضيف صنف واحد على الأقل",
  "@newSaleNoLines": { "description": "Error under the lines header when an invoice is saved without lines" },
  "newSalePayment": "طريقة الدفع",
  "@newSalePayment": { "description": "Header of the payment card on the new-sale screen" },
  "newSaleCash": "كاش",
  "@newSaleCash": { "description": "Payment choice: paid in full now" },
  "newSaleDebt": "آجل",
  "@newSaleDebt": { "description": "Payment choice: deferred, all or part paid later" },
  "newSaleDebtDetails": "بيانات الآجل",
  "@newSaleDebtDetails": { "description": "Title of the deferred-payment panel" },
  "newSalePaidNow": "المدفوع دلوقتي",
  "@newSalePaidNow": { "description": "What the customer pays now on a deferred sale" },
  "newSaleRemaining": "الباقي آجل",
  "@newSaleRemaining": { "description": "What stays owed on a deferred sale after the amount paid now" },
  "newSalePlate": "رقم اللوحة",
  "@newSalePlate": { "description": "Car plate field on a deferred sale" },
  "newSalePhone": "رقم التليفون",
  "@newSalePhone": { "description": "Customer phone field on a deferred sale" },
  "newSalePhoneHint": "01xxxxxxxxx",
  "@newSalePhoneHint": { "description": "Hint showing the shape of an Egyptian mobile number" },
  "newSaleNoPhone": "من غير تليفون هيبقى صعب تتابع الدين",
  "@newSaleNoPhone": { "description": "Warning under the deferred-payment fields while the phone is empty" },
  "newSaleListTotal": "الأصناف {amount} قبل الخصم",
  "@newSaleListTotal": {
    "description": "Footer line: the invoice at list prices, shown only when there is a discount",
    "placeholders": { "amount": { "type": "String", "example": "3,190" } }
  },
  "newSaleSaving": "وفّر {amount} ج.م",
  "@newSaleSaving": {
    "description": "Footer line above the save button: what the discounts save in all",
    "placeholders": { "amount": { "type": "String", "example": "100" } }
  },
  "newSaleSave": "حفظ الفاتورة",
  "@newSaleSave": { "description": "Saves the new sale" },
  "newSaleSaved": "اتحفظت الفاتورة",
  "@newSaleSaved": { "description": "Snackbar after a sale is saved" }
}
```

`lib/l10n/arb/app_en.arb` ends with Task 14's last entry. Replace

```json
  "saleLineSubmit": "Add to invoice"
}
```

with

```json
  "saleLineSubmit": "Add to invoice",
  "newSaleCustomer": "Customer name",
  "newSaleLinesHeader": "Items · {count}",
  "newSaleAddLine": "Add item",
  "newSaleNoLines": "Add at least one item",
  "newSalePayment": "Payment",
  "newSaleCash": "Cash",
  "newSaleDebt": "Deferred",
  "newSaleDebtDetails": "Deferred payment",
  "newSalePaidNow": "Paid now",
  "newSaleRemaining": "Left to pay",
  "newSalePlate": "Plate number",
  "newSalePhone": "Phone number",
  "newSalePhoneHint": "01xxxxxxxxx",
  "newSaleNoPhone": "Without a phone the debt is hard to follow up",
  "newSaleListTotal": "Items {amount} before discount",
  "newSaleSaving": "You save {amount} EGP",
  "newSaleSave": "Save invoice",
  "newSaleSaved": "Invoice saved"
}
```

Run: `flutter gen-l10n`
Expected: `lib/l10n/gen/` regenerates with no warnings.

- [ ] **Step 2: Write the failing tests**

`test/features/sales/view/new_sale_view_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/view/new_sale_view.dart';
import 'package:oil/features/sales/view_model/new_sale_cubit.dart';
import 'package:oil/features/sales/view_model/new_sale_state.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';

import '../../../support/products.dart';
import '../../../support/pump_app.dart';
import '../../../support/sales.dart';

class _FakeNewSaleCubit extends Cubit<NewSaleState> implements NewSaleCubit {
  _FakeNewSaleCubit(super.initialState);

  final fields = <(SaleField, String)>[];
  final payments = <bool>[];
  final added = <SaleLine>[];
  final updated = <(int, SaleLine)>[];
  final removed = <int>[];
  var starts = 0;
  var submits = 0;
  var confirms = 0;
  var cancels = 0;

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  ProductsRepository get productsRepository => throw UnimplementedError();

  @override
  Future<void> start() async {
    starts++;
  }

  @override
  void fieldChanged(SaleField field, String text) => fields.add((field, text));

  @override
  void paymentChanged(bool isDebt) => payments.add(isDebt);

  @override
  void addLine(SaleLine line) => added.add(line);

  @override
  void updateLine(int index, SaleLine line) => updated.add((index, line));

  @override
  void removeLine(int index) => removed.add(index);

  @override
  void confirmShortage() {
    confirms++;
    _settle();
  }

  @override
  void cancelShortage() {
    cancels++;
    _settle();
  }

  @override
  Future<void> submit() async {
    submits++;
  }

  void push(NewSaleState state) => emit(state);

  void _settle() => emit(
    state.copyWith(
      status: NewSaleStatus.editing,
      pending: () => null,
      pendingIndex: () => null,
    ),
  );
}

final _mobil = sampleProduct(name: 'Mobil Super 5W-30');
final _castrol = sampleProduct(
  id: 2,
  name: 'Castrol GTX 20W-50',
  brand: 'Castrol',
  grade: '20W-50',
  saleMode: SaleMode.liter,
  sealedQty: 0,
  looseMl: 4000,
);
const _mobilTitle = '\u2068Mobil Super 5W-30\u2069 — 4 لتر';
const _castrolTitle = '\u2068Castrol GTX 20W-50\u2069 — 4 لتر';
final _discounted = sampleLine(
  product: _mobil,
  unitPrice: const Money.pounds(900),
);
final _short = sampleLine(
  product: _castrol,
  unit: LineUnit.liter,
  qty: 6000,
  listPrice: const Money.pounds(215),
);
final _ready = NewSaleState(
  customers: [sampleCustomer(phone: '01012345678')],
  products: [_mobil, _castrol],
  status: NewSaleStatus.editing,
);

void main() {
  setUpAll(loadAppFonts);

  setUp(() => sl.registerFactory(SaleLineCubit.new));

  tearDown(() => sl.reset());

  Future<_FakeNewSaleCubit> pump(
    WidgetTester tester,
    NewSaleState initial, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeNewSaleCubit(initial);
    addTearDown(cubit.close);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/new',
          builder: (context, state) => BlocProvider<NewSaleCubit>.value(
            value: cubit,
            child: const NewSaleView(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testRouterApp(router, locale: locale, textScale: textScale),
    );
    router.push('/new');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return cubit;
  }

  Finder field(String label) => find.descendant(
    of: find.widgetWithText(CustomTextInput, label),
    matching: find.byType(EditableText),
  );

  String textOf(WidgetTester tester, String label) =>
      tester.widget<EditableText>(field(label)).controller.text;

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('loading shows a spinner and no footer', (tester) async {
    await pump(tester, const NewSaleState());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(FormFooter), findsNothing);
    expect(find.text('اسم العميل'), findsNothing);
  });

  testWidgets('a failed read shows the failure and retries', (tester) async {
    final cubit = await pump(
      tester,
      const NewSaleState(
        status: NewSaleStatus.loadFailed,
        failure: DatabaseFailure('x'),
      ),
    );

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.byType(FormFooter), findsNothing);

    await tester.tap(find.text('حاول تاني'));
    await tester.pump();

    expect(cubit.starts, 1);
  });

  testWidgets('draws frame 03: the lines, the deferred panel and the footer', (
    tester,
  ) async {
    await pump(
      tester,
      _ready.copyWith(
        lines: [_discounted, _short],
        isDebt: true,
        input: {
          SaleField.customerName: 'محمد فتحي',
          SaleField.paidNow: '1,000',
          SaleField.plate: 'ن ص ق 7310',
        },
      ),
    );

    expect(find.text('بيع جديد'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
    expect(find.text('الأصناف · 2'), findsOneWidget);
    expect(find.text(_mobilTitle), findsOneWidget);
    expect(find.text(_castrolTitle), findsOneWidget);
    expect(
      find.text('المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر'),
      findsOneWidget,
    );
    expect(find.text('بيانات الآجل'), findsOneWidget);
    expect(find.text('2,090'), findsOneWidget);
    expect(find.text('من غير تليفون هيبقى صعب تتابع الدين'), findsOneWidget);
    expect(textOf(tester, 'المدفوع دلوقتي'), '1,000');
    expect(find.text('الأصناف 3,190 قبل الخصم'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.text('3,090'), findsOneWidget);
    expect(find.text('وفّر 100 ج.م'), findsOneWidget);
    expect(find.text('حفظ الفاتورة'), findsOneWidget);
  });

  testWidgets('a cash sale has no deferred panel and no discount lines', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _ready.copyWith(lines: [sampleLine(product: _mobil)]),
    );

    expect(find.text('بيانات الآجل'), findsNothing);
    expect(find.textContaining('قبل الخصم'), findsNothing);
    expect(find.textContaining('وفّر'), findsNothing);
    expect(find.text('1,900'), findsNWidgets(2));

    await tapText(tester, 'آجل');

    expect(cubit.payments, [true]);
  });

  testWidgets('typing reaches the Cubit, and a matched phone comes back', (
    tester,
  ) async {
    final cubit = await pump(tester, _ready.copyWith(isDebt: true));

    await tester.enterText(field('اسم العميل'), 'محمد فتحي');
    await tester.pump();

    expect(cubit.fields, contains((SaleField.customerName, 'محمد فتحي')));
    expect(find.text('من غير تليفون هيبقى صعب تتابع الدين'), findsOneWidget);

    cubit.push(
      cubit.state.copyWith(
        input: {
          SaleField.customerName: 'محمد فتحي',
          SaleField.phone: '01012345678',
        },
        phoneFromMatch: true,
      ),
    );
    await tester.pump();

    expect(textOf(tester, 'رقم التليفون'), '01012345678');
    expect(find.text('من غير تليفون هيبقى صعب تتابع الدين'), findsNothing);
  });

  testWidgets('errors show under their fields and under the lines header', (
    tester,
  ) async {
    await pump(
      tester,
      _ready.copyWith(
        isDebt: true,
        errors: {
          SaleField.customerName: FieldError.required,
          SaleField.lines: FieldError.required,
          SaleField.plate: FieldError.required,
          SaleField.paidNow: FieldError.tooLarge,
        },
      ),
    );

    expect(find.text('مطلوب'), findsNWidgets(2));
    expect(find.text('ضيف صنف واحد على الأقل'), findsOneWidget);
    expect(find.text('لازم يكون أقل من الإجمالي'), findsOneWidget);
  });

  testWidgets('saving submits, and the button spins while it saves', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _ready.copyWith(lines: [sampleLine(product: _mobil)]),
    );

    await tester.tap(find.text('حفظ الفاتورة'));
    await tester.pump();
    expect(cubit.submits, 1);

    cubit.push(cubit.state.copyWith(status: NewSaleStatus.inProgress));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(FormFooter),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a saved sale says so and closes the screen', (tester) async {
    final cubit = await pump(tester, _ready);

    cubit.push(cubit.state.copyWith(status: NewSaleStatus.saved));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text('اتحفظت الفاتورة'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('a failed save shows the failure and stays', (tester) async {
    final cubit = await pump(tester, _ready);

    cubit.push(
      cubit.state.copyWith(
        status: NewSaleStatus.failed,
        failure: () => const DatabaseFailure('x'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.byType(NewSaleView), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('«إلغاء» closes the screen', (tester) async {
    await pump(tester, _ready);

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('«+ إضافة صنف» opens 03b and adds the line it returns', (
    tester,
  ) async {
    final cubit = await pump(tester, _ready);

    await tapText(tester, 'إضافة صنف');
    await tester.enterText(field('الصنف'), 'Mobil');
    await tester.pumpAndSettle();
    await tester.tap(find.text(_mobilTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة للفاتورة'));
    await tester.pumpAndSettle();

    expect(cubit.added, [sampleLine(product: _mobil, qty: 1)]);
  });

  testWidgets('a line\'s pencil opens 03b to edit it, and sends the change', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _ready.copyWith(lines: [sampleLine(product: _mobil)]),
    );

    await tester.tap(find.byTooltip('تعديل الصنف'));
    await tester.pumpAndSettle();

    expect(find.text('تعديل الصنف'), findsOneWidget);

    await tester.tap(find.byTooltip('زوّد'));
    await tester.pump();
    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();

    expect(cubit.updated, [(0, sampleLine(product: _mobil, qty: 3))]);
  });

  testWidgets('a shortage asks, and «أضِف برضه» confirms', (tester) async {
    final cubit = await pump(tester, _ready);

    cubit.push(
      _ready.copyWith(
        status: NewSaleStatus.confirmShortage,
        pending: () => _short,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('المخزون مش كفاية'), findsOneWidget);

    await tester.tap(find.text('أضِف برضه'));
    await tester.pumpAndSettle();

    expect((cubit.confirms, cubit.cancels), (1, 0));
    expect(find.text('المخزون مش كفاية'), findsNothing);
  });

  testWidgets(
    '«عدّل الكمية» reopens 03b with the new line and adds the change',
    (tester) async {
      final short = sampleLine(
        product: _castrol,
        unit: LineUnit.liter,
        qty: 6000,
      );
      final cubit = await pump(tester, _ready);

      cubit.push(
        _ready.copyWith(
          status: NewSaleStatus.confirmShortage,
          pending: () => short,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('عدّل الكمية'));
      await tester.pumpAndSettle();

      expect(cubit.cancels, 1);
      expect(find.text('إضافة للفاتورة'), findsOneWidget);
      expect(textOf(tester, 'الصنف'), _castrolTitle);

      await tester.tap(find.byTooltip('قلّل'));
      await tester.pump();
      await tester.tap(find.byTooltip('قلّل'));
      await tester.pump();
      await tester.tap(find.text('إضافة للفاتورة'));
      await tester.pumpAndSettle();

      expect(cubit.added, [
        sampleLine(product: _castrol, unit: LineUnit.liter, qty: 4000),
      ]);
    },
  );

  testWidgets('a short edit reopens 03b in edit mode, which can remove it', (
    tester,
  ) async {
    final litre = sampleLine(
      product: _castrol,
      unit: LineUnit.liter,
      qty: 1000,
    );
    final more = sampleLine(product: _castrol, unit: LineUnit.liter, qty: 6000);
    final cubit = await pump(tester, _ready.copyWith(lines: [litre]));

    cubit.push(
      cubit.state.copyWith(
        status: NewSaleStatus.confirmShortage,
        pending: () => more,
        pendingIndex: () => 0,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('عدّل الكمية'));
    await tester.pumpAndSettle();

    expect(cubit.cancels, 1);
    expect(find.text('تعديل الصنف'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(cubit.removed, [0]);
  });

  testWidgets('dismissing the shortage sheet also goes back to 03b', (
    tester,
  ) async {
    final cubit = await pump(tester, _ready);

    cubit.push(
      _ready.copyWith(
        status: NewSaleStatus.confirmShortage,
        pending: () => _short,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect((cubit.confirms, cubit.cancels), (0, 1));
    expect(find.text('إضافة للفاتورة'), findsOneWidget);

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.text('إضافة للفاتورة'), findsNothing);
    expect(cubit.added, isEmpty);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(
        tester,
        _ready.copyWith(
          lines: [_discounted, _short],
          isDebt: true,
          input: {
            SaleField.customerName: 'شركة النيل للنقل والتوريدات',
            SaleField.paidNow: '3,090',
          },
          errors: {
            SaleField.plate: FieldError.required,
            SaleField.paidNow: FieldError.tooLarge,
          },
        ),
        locale: locale,
        textScale: 1.3,
      );

      expect(find.byType(FormFooter), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
```

The fake overrides `repository` and `productsRepository`, the two fields of `NewSaleCubit`. Its
`confirmShortage` and `cancelShortage` leave `confirmShortage` the way the real Cubit does, so the shortage
listener sees a status change. The view pops through `context.pop()`, so every test pumps it under a `GoRouter`
with a `home` page to return to. The 03b tests run the real add-item sheet, which needs the `SaleLineCubit`
factory, as Task 14's sheet test registers it. In the frame test, «1,900» is drawn twice (the line card and the
footer); the frame's line totals are 1,800 and 1,290.

`test/app/routes/app_router_test.dart` (Task 12 appended a test and left the imports alone): replace

```dart
import 'package:oil/features/sales/view/sales_view.dart';
```

with

```dart
import 'package:oil/features/sales/view/new_sale_view.dart';
import 'package:oil/features/sales/view/sales_view.dart';
```

and append inside `main()`, after `new product covers the bar` (still the file's last test):

```dart
  testWidgets('new sale covers the bar and loads from the database', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.push(AppRoutes.newSalePath);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(NewSaleView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(find.text('اسم العميل'), findsOneWidget);
  });
```

`test/core/widgets/form_footer_test.dart` (as Task 3 left it): append inside `main()`, after `undecorated drops the
bar`:

```dart
  testWidgets('a summary keeps a bottom bar as tall as its content', (
    tester,
  ) async {
    Future<double> barHeight({Widget? leading}) async {
      await tester.pumpWidget(
        testApp(
          Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: FormFooter(
              onPrimary: () {},
              primaryLabel: 'حفظ الفاتورة',
              leading: leading,
            ),
          ),
          framed: false,
        ),
      );
      return tester.getSize(find.byType(FormFooter)).height;
    }

    expect(
      await barHeight(
        leading: const MoneyText(Money.pounds(3090), size: MoneySize.lg),
      ),
      await barHeight(),
    );
  });
```

The file already imports `material.dart`, `money.dart`, `form_footer.dart` and `money_text.dart`.

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/sales/view/new_sale_view_test.dart test/app/routes/app_router_test.dart test/core/widgets/form_footer_test.dart`
Expected: compilation error, `new_sale_view.dart` does not exist. In `form_footer_test.dart`,
`a summary keeps a bottom bar as tall as its content` fails with `Expected: <72.0>` and `Actual: <600.0>`; every
other footer test passes.

- [ ] **Step 4: Implement** — `lib/features/sales/view/new_sale_view.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_autocomplete_field.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/callout_panel.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_numeric_input.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_input.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../model/sale_line.dart';
import '../view_model/new_sale_cubit.dart';
import '../view_model/new_sale_state.dart';
import 'widgets/deferred_remainder_field.dart';
import 'widgets/sale_line_card.dart';
import 'widgets/sale_line_sheet.dart';
import 'widgets/stock_shortage_sheet.dart';

class NewSaleView extends StatefulWidget {
  const NewSaleView({super.key});

  @override
  State<NewSaleView> createState() => _NewSaleViewState();
}

class _NewSaleViewState extends State<NewSaleView> {
  late final Map<SaleField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<NewSaleCubit>();
    _controllers = {
      for (final field in SaleField.values)
        if (field != SaleField.lines)
          field: TextEditingController(text: cubit.state.input[field]),
    };
    _controllers.forEach(
      (field, controller) => controller.addListener(
        () => cubit.fieldChanged(field, controller.text),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<NewSaleCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<NewSaleCubit, NewSaleState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (context, state) {
            switch (state.status) {
              case NewSaleStatus.saved:
                CustomSnackBar.showSuccess(context, message: l10n.newSaleSaved);
                context.pop();
              case NewSaleStatus.failed:
                CustomSnackBar.showError(
                  context,
                  message: state.failure?.localized(l10n) ?? l10n.genericError,
                );
              case NewSaleStatus.confirmShortage:
                _confirmShortage(state);
              case NewSaleStatus.loading ||
                  NewSaleStatus.loadFailed ||
                  NewSaleStatus.editing ||
                  NewSaleStatus.inProgress:
                break;
            }
          },
        ),
        BlocListener<NewSaleCubit, NewSaleState>(
          listenWhen: (previous, current) =>
              previous.input[SaleField.phone] != current.input[SaleField.phone],
          listener: _syncPhone,
        ),
      ],
      child: BlocBuilder<NewSaleCubit, NewSaleState>(
        buildWhen: (previous, current) => previous.status != current.status,
        builder: (context, state) => AppScaffold(
          title: l10n.newSale,
          actions: [
            CustomElevatedButton(
              variant: ButtonVariant.text,
              tone: AppTone.neutral,
              size: ButtonSize.compact,
              onPressed: () => context.pop(),
              child: Text(l10n.cancel),
            ),
          ],
          body: switch (state.status) {
            NewSaleStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            NewSaleStatus.loadFailed => ScrollableCenter(
              child: CustomErrorView(
                message: state.failure?.localized(l10n) ?? l10n.genericError,
                onRetry: cubit.start,
              ),
            ),
            _ => _form(l10n, cubit),
          },
          bottomBar: switch (state.status) {
            NewSaleStatus.loading || NewSaleStatus.loadFailed => null,
            _ => _footer(l10n, cubit),
          },
        ),
      ),
    );
  }

  Widget _form(AppLocalizations l10n, NewSaleCubit cubit) {
    return BlocBuilder<NewSaleCubit, NewSaleState>(
      buildWhen: (previous, current) =>
          previous.input != current.input ||
          previous.isDebt != current.isDebt ||
          previous.lines != current.lines ||
          previous.errors != current.errors,
      builder: (context, state) => SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s12,
          children: [
            SectionCard(child: _customer(state, l10n, cubit)),
            SectionCard(child: _lines(state, l10n)),
            SectionCard(child: _payment(state, l10n, cubit)),
          ],
        ),
      ),
    );
  }

  Widget _customer(
    NewSaleState state,
    AppLocalizations l10n,
    NewSaleCubit cubit,
  ) {
    return AppAutocompleteField(
      label: l10n.newSaleCustomer,
      controller: _controller(SaleField.customerName),
      isRequired: true,
      prefix: const Icon(AppIcons.customers),
      optionsBuilder: (query) => state.customers.where(
        (customer) => AppAutocompleteField.matches(customer.name, query),
      ),
      displayString: (customer) => customer.name,
      onSelected: (customer) =>
          cubit.fieldChanged(SaleField.customerName, customer.name),
      errorText: _error(state, SaleField.customerName, l10n),
    );
  }

  Widget _lines(NewSaleState state, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s10,
      children: [
        SectionHeader(
          title: l10n.newSaleLinesHeader(state.lines.length),
          trailing: CustomElevatedButton(
            variant: ButtonVariant.text,
            size: ButtonSize.compact,
            icon: AppIcons.add,
            onPressed: _openLine,
            child: Text(l10n.newSaleAddLine),
          ),
        ),
        if (state.errors.containsKey(SaleField.lines))
          Text(
            l10n.newSaleNoLines,
            style: TS.regular11.copyWith(color: AppTone.danger.colors.color),
          ),
        for (final (index, line) in state.lines.indexed)
          SaleLineCard(
            line: line,
            shortage: state.shortageAt(index),
            onEdit: () => _openLine(initial: line, index: index),
          ),
      ],
    );
  }

  Widget _payment(
    NewSaleState state,
    AppLocalizations l10n,
    NewSaleCubit cubit,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        SectionHeader(
          title: l10n.newSalePayment,
          trailing: CustomSegmentedControl(
            compact: true,
            selected: state.isDebt,
            segments: [(false, l10n.newSaleCash), (true, l10n.newSaleDebt)],
            onSegmentChanged: cubit.paymentChanged,
          ),
        ),
        if (state.isDebt)
          CalloutPanel(
            tone: AppTone.warning,
            title: l10n.newSaleDebtDetails,
            child: _debt(state, l10n),
          ),
      ],
    );
  }

  Widget _debt(NewSaleState state, AppLocalizations l10n) {
    Widget row(List<Widget> fields) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s10,
      children: [for (final field in fields) Expanded(child: field)],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        row([
          CustomNumericInput(
            label: l10n.newSalePaidNow,
            controller: _controller(SaleField.paidNow),
            allowDecimal: false,
            suffix: l10n.currencySymbol,
            errorText: _error(state, SaleField.paidNow, l10n),
          ),
          DeferredRemainderField(
            label: l10n.newSaleRemaining,
            amount: state.remaining,
          ),
        ]),
        row([
          CustomTextInput(
            label: l10n.newSalePlate,
            controller: _controller(SaleField.plate),
            isRequired: true,
            errorText: _error(state, SaleField.plate, l10n),
          ),
          CustomTextInput(
            label: l10n.newSalePhone,
            controller: _controller(SaleField.phone),
            isOptional: true,
            hint: l10n.newSalePhoneHint,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            inputFormatters: [DigitsInputFormatter.asciiDigits],
          ),
        ]),
        if (state.text(SaleField.phone).isEmpty)
          Text(
            l10n.newSaleNoPhone,
            style: TS.regular12.copyWith(color: AppTone.warning.colors.color),
          ),
      ],
    );
  }

  Widget _footer(AppLocalizations l10n, NewSaleCubit cubit) {
    return BlocSelector<
      NewSaleCubit,
      NewSaleState,
      (bool, Money, Money, Money)
    >(
      selector: (state) =>
          (state.isBusy, state.listTotal, state.total, state.saving),
      builder: (context, footer) {
        final (busy, listTotal, total, saving) = footer;
        final muted = context.colorScheme.onSurfaceVariant;
        final discounted = saving.piasters > 0;
        return FormFooter(
          onPrimary: cubit.submit,
          primaryLabel: l10n.newSaleSave,
          primaryIcon: AppIcons.sales,
          isLoading: busy,
          leading: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (discounted)
                Text(
                  l10n.newSaleListTotal(AppFormat.money(listTotal)),
                  style: TS.regular11.copyWith(color: muted),
                ),
              Text(l10n.total, style: TS.regular12.copyWith(color: muted)),
              MoneyText(total, size: MoneySize.lg),
            ],
          ),
          caption: discounted
              ? Text(
                  l10n.newSaleSaving(AppFormat.money(saving)),
                  style: TS.semi12.copyWith(
                    color: AppTone.success.colors.color,
                  ),
                )
              : null,
        );
      },
    );
  }

  Future<void> _confirmShortage(NewSaleState state) async {
    final line = state.pending;
    final shortage = state.pendingShortage;
    if (line == null || shortage == null) return;
    final index = state.pendingIndex;
    final cubit = context.read<NewSaleCubit>();
    final confirmed = await showStockShortageSheet(context, shortage);
    if (!mounted) return;
    if (confirmed == true) {
      cubit.confirmShortage();
      return;
    }
    cubit.cancelShortage();
    await _openLine(initial: line, index: index);
  }

  Future<void> _openLine({SaleLine? initial, int? index}) async {
    final cubit = context.read<NewSaleCubit>();
    final lines = cubit.state.lines;
    final result = await showSaleLineSheet(
      context,
      products: cubit.state.products,
      earlierLines: lines.take(index ?? lines.length).toList(),
      initial: initial,
      editing: index != null,
    );
    if (!mounted) return;
    switch ((result, index)) {
      case (LineSaved(:final line), null):
        cubit.addLine(line);
      case (LineSaved(:final line), final at?):
        cubit.updateLine(at, line);
      case (LineRemoved(), final at?):
        cubit.removeLine(at);
    }
  }

  void _syncPhone(BuildContext context, NewSaleState state) {
    final text = state.input[SaleField.phone] ?? '';
    final controller = _controller(SaleField.phone);
    if (controller.text == text) return;
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  TextEditingController _controller(SaleField field) => _controllers[field]!;

  String? _error(NewSaleState state, SaleField field, AppLocalizations l10n) =>
      state.errors[field]?.localized(l10n);
}
```

How it fits:
- The outer `BlocBuilder` rebuilds on `status` only. Every non-loading status draws the same form, so 03c and a
  save in progress leave it in place. The form's own `BlocBuilder` rebuilds on the four fields it draws. The
  customers and products are fixed once loaded.
- `_openLine` serves «+ إضافة صنف» (`index` null: all lines are earlier lines), the pencil and the shortage
  reopen (`index` set: the lines before it). A record switch routes 03b's answer. `LineRemoved` can only come
  in edit mode, and a dismissed sheet (`null`) matches no case.
- `_confirmShortage` takes `pending`, `pendingIndex` and `pendingShortage` from the state before its first
  await, because `cancelShortage()` clears them. `mounted` guards both awaits, since 03 closes its Cubit when it
  goes.
- The phone is the only field the Cubit writes. `_syncPhone` sets the controller's value with the caret at the
  end. The controller's listener then calls `fieldChanged` with the same text, which returns early.

`lib/app/routes/app_router.dart` (Task 12 added the Sales branch's Cubit): replace

```dart
import '../../features/sales/view/sales_view.dart';
import '../../features/sales/view_model/sales_cubit.dart';
```

with

```dart
import '../../features/sales/view/new_sale_view.dart';
import '../../features/sales/view/sales_view.dart';
import '../../features/sales/view_model/new_sale_cubit.dart';
import '../../features/sales/view_model/sales_cubit.dart';
```

and replace

```dart
      GoRoute(
        path: AppRoutes.newProductPath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) => sl<NewProductCubit>()..start(),
            child: const NewProductView(),
          ),
        ),
      ),
```

with

```dart
      GoRoute(
        path: AppRoutes.newProductPath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) => sl<NewProductCubit>()..start(),
            child: const NewProductView(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.newSalePath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) => sl<NewSaleCubit>()..start(),
            child: const NewSaleView(),
          ),
        ),
      ),
```

The route sits beside `/new-product`, outside the shell, so it covers the tab bar. 02's «+ بيع جديد» (Task 12)
now lands here.

`lib/core/widgets/form_footer.dart` (as Task 3 left it): replace

```dart
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(fit: BoxFit.scaleDown, child: leading),
              ),
```

with

```dart
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                heightFactor: 1,
                child: FittedBox(fit: BoxFit.scaleDown, child: leading),
              ),
```

03 is the first screen to put `FormFooter(leading:)` in `AppScaffold.bottomBar`. `Scaffold` lets a bottom bar grow
to the screen's height, and an `Align` without a `heightFactor` takes all of it, so the footer would cover the form
and swallow its taps. `heightFactor: 1` sizes the `Align` to the summary, so the row is as tall as its tallest
child: the 48-high button, with Task 3's caption above it, or the summary. The summary keeps its start alignment
and its scale-down.

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/sales/view/new_sale_view_test.dart test/app/routes/app_router_test.dart test/core/widgets/form_footer_test.dart`
Expected: all pass. `new_sale_view_test.dart` has 18 tests, and `app_router_test.dart` and `form_footer_test.dart`
gain 1 each.

If `a line's pencil opens 03b…` finds two «تعديل الصنف», a tooltip is showing over the pencil. Check
`find.descendant(of: find.byType(BottomSheet), matching: find.text('تعديل الصنف'))` instead. If the router test
finds no «اسم العميل» after `pump(1s)`, replace its two pumps with `await tester.pumpAndSettle();`: a load that
never finishes then fails loudly on the spinner.

Run: `flutter test test/features/sales/ test/app/ test/core/widgets/`
Expected: all pass, the earlier sales, router, gallery and kit tests included.

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/sales/view/new_sale_view.dart lib/app/routes/app_router.dart lib/core/widgets/form_footer.dart test/features/sales/view/new_sale_view_test.dart test/app/routes/app_router_test.dart test/core/widgets/form_footer_test.dart
git add lib/l10n lib/features/sales/view/new_sale_view.dart lib/app/routes/app_router.dart lib/core/widgets/form_footer.dart test/features/sales/view/new_sale_view_test.dart test/app/routes/app_router_test.dart test/core/widgets/form_footer_test.dart
git commit -m "Build the new-sale screen" -m "03 takes a customer, the lines from the add-item sheet and cash or deferred payment, with the deferred panel's paid-now, remainder, plate and phone. The footer totals the invoice and what the discounts save. A line beyond the stock asks first; changing the quantity reopens the add-item sheet with the line. The route covers the tab bar, and a footer with a leading summary keeps to its content's height in a bottom bar." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```


---

### Task 17: Grouping while typing (first to drop)

This is the first task to drop if the plan runs long. Ask the user before you skip it. Tasks 1–16 stay
correct without it: they parse with `DigitsInputFormatter.wholeNumber`, which also reads ungrouped text,
and they write ungrouped text that the fields accept.

**What this task decides:**

- Only whole-number fields group (`CustomNumericInput(allowDecimal: false)`). A decimal field keeps its
  current behaviour. Grouping works on the digits after the separators are stripped, so leading zeros
  and long pastes stay as typed.
- The caret stays right after the same digit it followed before the edit. A paste is grouped as a whole.
- Backspace on a comma deletes the digit before it, so the key is never dead. Forward delete is not
  handled, because a phone keyboard has no forward-delete key.
- An input formatter only runs on typing. Text that a Cubit puts into a controller goes through the new
  `DigitsInputFormatter.grouped`. Two sheets do this. 03b seeds and resets the price from the Cubit
  (`start`, `productSelected`, `unitChanged`, `resetPrice`). 02b seeds the amount when it edits an
  expense.
- A phone number is not a whole number, so it is never grouped. On 03, the Cubit writes only one field:
  the phone it fills from a matched customer. That field is a `CustomTextInput(keyboardType:
  TextInputType.phone)`. «المدفوع دلوقتي» is a `CustomNumericInput(allowDecimal: false)`, so it groups as
  the user types, and `NewSaleState.paidNow` already reads it through `wholeNumber`. That is why
  `new_sale_view.dart` needs no change. One test pins both fields.
- `SaleLineState.unitPrice` already parses through `wholeNumber`, and Task 14's `a grouped price parses`
  pins `priceChanged('1,000')`, so `sale_line_cubit_test.dart` gets no new test.

**Files:**
- Modify: `lib/core/utils/digits_input_formatter.dart`, `lib/core/widgets/custom_numeric_input.dart`,
  `lib/features/products/view_model/new_product_cubit.dart`,
  `lib/features/sales/view/widgets/sale_line_sheet.dart` (Task 14),
  `lib/features/sales/view/widgets/expense_sheet.dart` (Task 11), `lib/app/gallery/gallery_view.dart`
- Test: `test/core/utils/digits_input_formatter_test.dart`, `test/core/widgets/custom_numeric_input_test.dart`,
  `test/features/products/view_model/new_product_cubit_test.dart`,
  `test/features/sales/view/widgets/sale_line_sheet_test.dart`,
  `test/features/sales/view/widgets/expense_sheet_test.dart`,
  `test/features/sales/view/new_sale_view_test.dart`
- Unchanged: `lib/features/sales/view/new_sale_view.dart` (see above)

**Interfaces:**
- Consumes:
  - from Task 1: `static int? DigitsInputFormatter.wholeNumber(String text)`;
  - from Task 2: the `field({bool allowDecimal = true, String? suffix, bool emphasized = false})` helper in
    `custom_numeric_input_test.dart`, and the gallery's `_expense` controller with its «المبلغ» field;
  - from Task 5: `sampleLine({Product? product, LineUnit unit, int qty, Money? listPrice, Money? unitPrice})`
    and `sampleExpense({int id = 1, DateTime? spentAt, Money amount, String? title})`;
  - from Task 11: `expense_sheet.dart`, whose State seeds `_amount` in `initState` from `cubit.state.amount`
    and never writes it again; in `expense_sheet_test.dart`, `repository`, `open(tester, expense: …)`,
    `_field(label)` and `textOf(tester, label)`; the «حفظ التعديل» label;
  - from Task 14: `sale_line_sheet.dart`, whose State seeds `_price` in `initState` from `cubit.state.price`
    and writes it back in `_writePrice`, the `BlocListener` on `price`; its price field already has
    `allowDecimal: false`; in `sale_line_sheet_test.dart`, `open(tester, initial: …)`,
    `field(label)` and `textOf(tester, label)`; the «سعر الجركن» and «رجوع للأساسي» labels;
  - from Task 16: in `new_sale_view_test.dart`, `_FakeNewSaleCubit` (its `fields` log), `_ready`,
    `pump(tester, state)`, `field(label)` and `textOf(tester, label)`; the «المدفوع دلوقتي» and
    «رقم التليفون» labels;
  - from Products: in `new_product_cubit_test.dart`, `repository`, `cubit`, `fill` and `fillMobil`.
- Produces:
  - `const DigitsInputFormatter({bool decimal = false, int maxDecimals = 2, bool group = false})`, which
    asserts that `group` is never combined with `decimal`;
  - `static String DigitsInputFormatter.grouped(String text)`, which returns the text with its
    digits normalised and a comma every three digits, or the text unchanged when it is not a whole
    number;
  - `CustomNumericInput` groups when `allowDecimal` is false. Its parameters do not change.

- [ ] **Step 1: Write the failing core tests**

`test/core/utils/digits_input_formatter_test.dart` (as Task 1 left it). Add two top-level helpers after
`_type`: replace

```dart
      selection: TextSelection.collapsed(offset: cursor ?? text.length),
    ),
  );
}

void main() {
```

with

```dart
      selection: TextSelection.collapsed(offset: cursor ?? text.length),
    ),
  );
}

TextEditingValue _caret(String text) => TextEditingValue(
  text: text.replaceFirst('|', ''),
  selection: TextSelection.collapsed(offset: text.indexOf('|')),
);

String _marked(TextEditingValue value) => value.text.replaceRange(
  value.selection.baseOffset,
  value.selection.baseOffset,
  '|',
);

void main() {
```

Then add a group at the end of `main()`, after Task 1's `wholeNumber` group: replace

```dart
      expect(DigitsInputFormatter.wholeNumber('0x10'), isNull);
    });
  });
}
```

with

```dart
      expect(DigitsInputFormatter.wholeNumber('0x10'), isNull);
    });
  });

  group('grouping', () {
    const grouping = DigitsInputFormatter(group: true);

    String edit(String before, String after) =>
        _marked(grouping.formatEditUpdate(_caret(before), _caret(after)));

    test('typing groups thousands with the caret at the end', () {
      expect(edit('|', '1|'), '1|');
      expect(edit('123|', '1234|'), '1,234|');
      expect(edit('1,234|', '1,2345|'), '12,345|');
      expect(edit('123,456|', '123,4567|'), '1,234,567|');
    });

    test('a digit typed in the middle keeps the caret after it', () {
      expect(edit('1,2|34', '1,29|34'), '12,9|34');
      expect(edit('12,|345', '12,9|345'), '129|,345');
    });

    test('a paste is grouped as a whole', () {
      expect(edit('|', '1234567|'), '1,234,567|');
      expect(edit('|', '١٬٥٠٠|'), '1,500|');
      expect(edit('|', '12,400|'), '12,400|');
      expect(edit('|', '1 500|'), '1,500|');
      expect(edit('1|,000', '123|,000'), '123|,000');
    });

    test('pasting the same digits over a selection deletes nothing', () {
      final value = grouping.formatEditUpdate(
        const TextEditingValue(
          text: '1,234',
          selection: TextSelection(baseOffset: 0, extentOffset: 5),
        ),
        _caret('1234|'),
      );

      expect(_marked(value), '1,234|');
    });

    test('deleting a digit regroups and keeps the caret in place', () {
      expect(edit('12|,345', '1|,345'), '1|,345');
      expect(edit('1|,234', '|,234'), '|234');
      expect(edit('1,2|34', '1,|34'), '1|34');
    });

    test('backspace on a comma deletes the digit before it', () {
      expect(edit('1,|234', '1|234'), '|234');
      expect(edit('12,|345', '12|345'), '1|,345');
      expect(edit('1,234,|567', '1,234|567'), '123|,567');
    });

    test('anything but a whole number is rejected', () {
      expect(edit('1,234|', '1,234.|'), '1,234|');
      expect(edit('12|', '12a|'), '12|');
    });

    test('grouped writes a value the way the field shows it', () {
      expect(DigitsInputFormatter.grouped('1250'), '1,250');
      expect(DigitsInputFormatter.grouped('1,250'), '1,250');
      expect(DigitsInputFormatter.grouped('١٢٥٠٠٠٠'), '1,250,000');
      expect(DigitsInputFormatter.grouped('950'), '950');
      expect(DigitsInputFormatter.grouped(''), '');
      expect(DigitsInputFormatter.grouped('9.5'), '9.5');
      expect(
        DigitsInputFormatter.wholeNumber(
          DigitsInputFormatter.grouped('1234567'),
        ),
        1234567,
      );
    });
  });
}
```

`'|'` marks the caret: `edit(before, after)` hands the formatter the field before the keystroke and the
platform's raw value after it, then marks where the caret lands. The existing test `a comma groups
thousands, the way AppFormat shows amounts` stays as it is. It pins the default `group: false`.

`test/core/widgets/custom_numeric_input_test.dart` (as Task 2 left it): add two tests at the end of `main()`,
after `emphasized reaches the text field`. Replace

```dart
    expect(style.fontWeight, TS.bold22.fontWeight);
    await expectMeetsGuidelines(tester);
  });
}
```

with

```dart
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
}
```

`test/features/products/view_model/new_product_cubit_test.dart`. Replace

```dart
import 'package:oil/core/error/field_error.dart';
import 'package:oil/features/products/model/sale_mode.dart';
```

with

```dart
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
```

Then add this test at the end of `main()`, after `reactivating the match brings it back`:

```dart
  test('grouped whole numbers save as their value', () async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    fillMobil();
    fill({
      ProductField.cost: '1,820',
      ProductField.wholePrice: '1,950',
      ProductField.sealed: '1,000',
    });

    await cubit.submit();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.errors, isEmpty);
    verify(
      () => repository.add(
        const ProductDraft(
          brand: 'Mobil',
          grade: '5W-30',
          sizeMl: 4000,
          saleMode: SaleMode.both,
          cost: Money.pounds(1820),
          wholePrice: Money.pounds(1950),
          literPrice: Money.pounds(260),
          sealedQty: 1000,
          looseMl: 2500,
          minSealed: 3,
        ),
      ),
    ).called(1);
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/core/utils/digits_input_formatter_test.dart test/core/widgets/custom_numeric_input_test.dart test/features/products/view_model/new_product_cubit_test.dart`

Expected:
- `digits_input_formatter_test.dart` fails to compile. It reports "No named parameter with the name
  'group'" and "Member not found: 'grouped'".
- `a whole-number field groups thousands as it is typed` fails with `Expected: '1,250,000'`,
  `Actual: '1250000'`.
- `grouped whole numbers save as their value` fails with `Expected: empty`, `Actual:
  {ProductField.cost: FieldError.invalidNumber, ProductField.wholePrice: FieldError.invalidNumber,
  ProductField.sealed: FieldError.invalidNumber}`.

The decimal-field test already passes.

- [ ] **Step 3: Implement**

`lib/core/utils/digits_input_formatter.dart` becomes this file. Task 1's `wholeNumber` is kept as it is.

```dart
import 'package:flutter/services.dart';

class DigitsInputFormatter extends TextInputFormatter {
  final bool decimal;
  final int maxDecimals;
  final bool group;

  const DigitsInputFormatter({
    this.decimal = false,
    this.maxDecimals = 2,
    this.group = false,
  }) : assert(!decimal || !group);

  static final _separators = RegExp('[٬, ]');
  static final _integer = RegExp(r'^\d*$');
  static final _thousands = RegExp(r'\B(?=(\d{3})+(?!\d))');

  static final asciiDigits = TextInputFormatter.withFunction(
    (_, value) => value.copyWith(text: normalizeDigits(value.text)),
  );

  static String normalizeDigits(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + rune - 0x06F0);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  static int? wholeNumber(String text) => int.tryParse(
    normalizeDigits(text).replaceAll(_separators, '').trim(),
    radix: 10,
  );

  static String grouped(String text) {
    final digits = normalizeDigits(text).replaceAll(_separators, '');
    return _integer.hasMatch(digits)
        ? digits.replaceAll(_thousands, ',')
        : text;
  }

  static int _offsetAfter(String text, int digits) {
    var offset = 0;
    for (var seen = 0; seen < digits; offset++) {
      if (text[offset] != ',') seen++;
    }
    return offset;
  }

  String _normalize(String input) {
    final digits = normalizeDigits(input).replaceAll(_separators, '');
    return decimal ? digits.replaceAll('٫', '.') : digits;
  }

  RegExp get _pattern =>
      decimal ? RegExp('^\\d*(\\.\\d{0,$maxDecimals})?\$') : _integer;

  TextEditingValue _deleteThroughSeparator(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cursor = newValue.selection.end;
    final backspacedSeparator =
        cursor > 0 &&
        oldValue.selection.isCollapsed &&
        oldValue.selection.end == cursor + 1 &&
        newValue.text.length == oldValue.text.length - 1 &&
        _normalize(newValue.text) == _normalize(oldValue.text);
    if (!backspacedSeparator) return newValue;
    return TextEditingValue(
      text: newValue.text.replaceRange(cursor - 1, cursor, ''),
      selection: TextSelection.collapsed(offset: cursor - 1),
    );
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final edit = group ? _deleteThroughSeparator(oldValue, newValue) : newValue;
    final text = _normalize(edit.text);
    if (!_pattern.hasMatch(text)) return oldValue;
    final cursor = edit.selection.isValid
        ? edit.selection.end
        : edit.text.length;
    final digits = _normalize(edit.text.substring(0, cursor)).length;
    if (!group) {
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: digits),
      );
    }
    final shown = text.replaceAll(_thousands, ',');
    return TextEditingValue(
      text: shown,
      selection: TextSelection.collapsed(offset: _offsetAfter(shown, digits)),
    );
  }
}
```

How the formatter works:
- `digits` counts the digits before the raw caret. `_offsetAfter` puts the caret straight after that many
  digits in the grouped text, so it sits after the same digit and before any comma that follows it.
- A single-character backspace that keeps the same digits has removed only a comma.
  `_deleteThroughSeparator` then also removes the digit before the comma, and the normal path regroups.
- The collapsed-caret and one-character checks keep a paste over a selection from being taken for a
  backspace.

`lib/core/widgets/custom_numeric_input.dart`. Task 2 did not change this line. Replace

```dart
      inputFormatters: [DigitsInputFormatter(decimal: allowDecimal)],
```

with

```dart
      inputFormatters: [
        DigitsInputFormatter(decimal: allowDecimal, group: !allowDecimal),
      ],
```

`lib/features/products/view_model/new_product_cubit.dart`. Replace

```dart
import '../../../core/error/field_error.dart';
import '../../../core/utils/money.dart';
```

with

```dart
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
```

Then in `whole()`, replace

```dart
      final number = int.tryParse(value);
```

with

```dart
      final number = DigitsInputFormatter.wholeNumber(value);
```

The `number < 0` check stays. `millilitres()` and `NewProductState.sizeMl` keep `double.tryParse`, because
size and loose litres are decimal fields and do not group. 05 writes no controller from the Cubit, so
`new_product_view.dart` does not change.

- [ ] **Step 4: Run the core tests to see them pass**

Run: `flutter test test/core/utils/digits_input_formatter_test.dart test/core/widgets/ test/features/products/`
Expected: all pass, including the existing guideline tests and 05's view tests, which type values below
1,000.

- [ ] **Step 5: Write the sales tests**

Tasks 11, 14 and 16 wrote these files. Each test below uses the helpers and the `setUp` its file already
has, and goes at the end of `main()`.

`test/features/sales/view/widgets/sale_line_sheet_test.dart`. The file's `sampleProduct` lines are priced
below 1,000, so the test builds its own product. Replace

```dart
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/sale_mode.dart';
```

with

```dart
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/sale_mode.dart';
```

The file's `setUp` already registers the `SaleLineCubit` factory.

```dart
  testWidgets('the price shows thousands grouped, seeded, typed or reset', (
    tester,
  ) async {
    const edge = Product(
      id: 3,
      brand: 'Castrol',
      grade: 'Edge 5W-30',
      sizeMl: 4000,
      saleMode: SaleMode.whole,
      cost: Money.pounds(1100),
      wholePrice: Money.pounds(1250),
      sealedQty: 12,
      looseMl: 0,
      minSealed: 3,
    );
    await open(tester, initial: sampleLine(product: edge, qty: 1));

    expect(textOf(tester, 'سعر الجركن'), '1,250');

    await tester.enterText(field('سعر الجركن'), '1100');
    await tester.pump();
    expect(textOf(tester, 'سعر الجركن'), '1,100');

    await tester.ensureVisible(find.text('رجوع للأساسي'));
    await tester.tap(find.text('رجوع للأساسي'));
    await tester.pump();
    expect(textOf(tester, 'سعر الجركن'), '1,250');
  });
```

`open` offers Mobil and Castrol GTX in the picker; the price field only reads the `initial` line's product.

`test/features/sales/view/widgets/expense_sheet_test.dart`. No new imports.

```dart
  testWidgets('an amount of a thousand or more shows grouped and saves', (
    tester,
  ) async {
    when(
      () => repository.updateExpense(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    await open(
      tester,
      expense: sampleExpense(amount: const Money.pounds(1500)),
    );

    expect(textOf(tester, 'المبلغ'), '1,500');

    await tester.enterText(_field('المبلغ'), '2500');
    expect(textOf(tester, 'المبلغ'), '2,500');

    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();

    verify(
      () => repository.updateExpense(
        1,
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money.pounds(2500),
          title: 'شاي وقهوة',
        ),
      ),
    ).called(1);
  });
```

`test/features/sales/view/new_sale_view_test.dart`. No new imports.

```dart
  testWidgets('the amount paid now groups as it is typed, the phone does not', (
    tester,
  ) async {
    final cubit = await pump(tester, _ready.copyWith(isDebt: true));

    await tester.ensureVisible(field('المدفوع دلوقتي'));
    await tester.enterText(field('المدفوع دلوقتي'), '1000');
    expect(textOf(tester, 'المدفوع دلوقتي'), '1,000');
    expect(cubit.fields.last, (SaleField.paidNow, '1,000'));

    await tester.ensureVisible(field('رقم التليفون'));
    await tester.enterText(field('رقم التليفون'), '01012345678');
    expect(textOf(tester, 'رقم التليفون'), '01012345678');
    expect(cubit.fields.last, (SaleField.phone, '01012345678'));
  });
```

The fake Cubit logs what each controller sends. Task 15's Cubit tests already read `'1,000'` in
`SaleField.paidNow` as 1,000 pounds, so the view only has to send the grouped text.

- [ ] **Step 6: Run them to see which fail**

Run: `flutter test test/features/sales/view/widgets/sale_line_sheet_test.dart test/features/sales/view/widgets/expense_sheet_test.dart test/features/sales/view/new_sale_view_test.dart`

Expected:
- `the price shows thousands grouped, seeded, typed or reset` fails at its first expectation with
  `Expected: '1,250'`, `Actual: '1250'`. The sheet seeds the controller without grouping.
- `an amount of a thousand or more shows grouped and saves` fails with `Expected: '1,500'`,
  `Actual: '1500'`.
- `the amount paid now groups as it is typed, the phone does not` already passes: Step 3 groups the
  field as it is typed, and the phone is a `CustomTextInput`.

- [ ] **Step 7: Write the Cubit's text grouped**

`lib/features/sales/view/widgets/sale_line_sheet.dart` (Task 14). The State writes `SaleLineState.price`
into `_price` in two places: `initState` seeds it, and `_writePrice`, the `BlocListener` on `price`, writes
it back after `productSelected`, `unitChanged`, `resetPrice` and `productCleared`. The price field already
has `allowDecimal: false`. Three edits. Replace

```dart
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
```

with

```dart
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/utils/money.dart';
```

replace

```dart
    _price = TextEditingController(text: cubit.state.price)
```

with

```dart
    _price = TextEditingController(
      text: DigitsInputFormatter.grouped(cubit.state.price),
    )
```

and in `_writePrice` replace

```dart
    final text = state.price;
```

with

```dart
    final text = DigitsInputFormatter.grouped(state.price);
```

The rest of `_writePrice` stays: it returns when the controller already shows `text`, and otherwise sets
`_price.value` with the caret at the end. Typing does not echo back. Typing `1,100` sends
`priceChanged('1,100')`, and the grouped state price equals the controller, so nothing is written. A seeded
`'1250'` shows as `1,250` while the state keeps `'1250'`; both parse to 1,250. `resetPrice` emits
`'1250'`, `_writePrice` writes `1,250`, the controller's listener sends `priceChanged('1,250')`, and the
next comparison is equal.

`lib/features/sales/view/widgets/expense_sheet.dart` (Task 11). The State seeds `_amount` once in
`initState`; no listener writes it afterwards. Two edits. Replace

```dart
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
```

with

```dart
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
```

and replace

```dart
    _amount = TextEditingController(text: cubit.state.amount)
```

with

```dart
    _amount = TextEditingController(
      text: DigitsInputFormatter.grouped(cubit.state.amount),
    )
```

The state's `amount` stays `'1500'` until the user types, and `submit` reads either form through
`wholeNumber`. Leave every other controller write alone. The description, 03's name, plate and phone are
text.

- [ ] **Step 8: Run the sales tests, then the whole suite**

Run: `flutter test test/features/sales/`
Expected: all pass.

Run: `flutter test`
Expected: all pass. No earlier test types 1,000 or more into a whole-number field; 02's «1064» goes into
the search bar, which does not group.

- [ ] **Step 9: Show grouping in the gallery**

`lib/app/gallery/gallery_view.dart`. These edits apply on top of Task 2's changes. Replace

```dart
  final _expense = TextEditingController(text: '50');
```

with

```dart
  final _expense = TextEditingController(text: '50');
  final _paid = TextEditingController(text: '1,000');
```

Replace

```dart
    _expense.dispose();
```

with

```dart
    _expense.dispose();
    _paid.dispose();
```

In "Inputs", replace

```dart
              CustomNumericInput(
                label: 'المبلغ',
                controller: _expense,
                isRequired: true,
                allowDecimal: false,
                emphasized: true,
                suffix: l10n.currencySymbol,
              ),
```

with

```dart
              CustomNumericInput(
                label: 'المبلغ',
                controller: _expense,
                isRequired: true,
                allowDecimal: false,
                emphasized: true,
                suffix: l10n.currencySymbol,
              ),
              CustomNumericInput(
                label: 'المدفوع دلوقتي',
                controller: _paid,
                allowDecimal: false,
                suffix: l10n.currencySymbol,
              ),
```

The gallery's sample data is exempt from localization, and the initial text is written grouped because
a controller's initial text never runs through a formatter. Task 18 documents the change in
`widgets.md` and `localization.md`.

Run: `flutter test test/app/gallery/`
Expected: all pass, at 320 wide and 1.3× text in both languages.

- [ ] **Step 10: Analyze, format and commit**

Run: `flutter analyze`
Expected: `No issues found!`

```bash
dart format lib/core/utils/digits_input_formatter.dart lib/core/widgets/custom_numeric_input.dart lib/features/products/view_model/new_product_cubit.dart lib/features/sales/view/widgets/sale_line_sheet.dart lib/features/sales/view/widgets/expense_sheet.dart lib/app/gallery/gallery_view.dart test/core/utils/digits_input_formatter_test.dart test/core/widgets/custom_numeric_input_test.dart test/features/products/view_model/new_product_cubit_test.dart test/features/sales/view/widgets/sale_line_sheet_test.dart test/features/sales/view/widgets/expense_sheet_test.dart test/features/sales/view/new_sale_view_test.dart
git add lib/core/utils/digits_input_formatter.dart lib/core/widgets/custom_numeric_input.dart lib/features/products/view_model/new_product_cubit.dart lib/features/sales/view/widgets/sale_line_sheet.dart lib/features/sales/view/widgets/expense_sheet.dart lib/app/gallery/gallery_view.dart test/core/utils/digits_input_formatter_test.dart test/core/widgets/custom_numeric_input_test.dart test/features/products/view_model/new_product_cubit_test.dart test/features/sales
git commit -m "Group whole numbers while typing" -m "A whole-number CustomNumericInput puts a comma every three digits as it is typed and keeps the caret after the same digit; backspace on a comma deletes the digit before it. NewProductCubit reads whole numbers through DigitsInputFormatter.wholeNumber, and the add-item and expense sheets write the Cubit's price or amount through DigitsInputFormatter.grouped. Phone numbers stay ungrouped." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 18: Rules, docs and the device run

**Files:**
- Modify: `CLAUDE.md`, `.claude/rules/architecture.md`, `.claude/rules/state-management-patterns.md`,
  `.claude/rules/widgets.md`, `.claude/rules/localization.md`, `docs/review/2026-10-03-row-7-widget-audit.md`
- Reformat: `test/core/constants/app_locales_test.dart` (it is unformatted on `main` today, and
  `dart format lib test` rewrites it)

**Interfaces:**
- Consumes: the names that Tasks 1–17 built. The docs name `stockAfter`, `shortageFor`, `SalesCubit`,
  `ExpenseCubit`, `SaleLineCubit`, `NewSaleCubit`, `NewSaleStatus.confirmShortage`, `pending`,
  `pendingIndex`, `confirmShortage()`, `cancelShortage()`, `showExpenseSheet`, `showSaleLineSheet`,
  `showStockShortageSheet`, `ProductsRepository.getAll()`, `ProductText` (`sizedTitle`, `countsBottles`,
  `stockLine`), `DigitsInputFormatter.wholeNumber` and `DigitsInputFormatter.grouped`, and the kit
  parameters `emphasized`, `framed`, `inlineMoney`, `caption` and `tone`.
- Produces: documentation only. Nothing in `lib/` or `test/` changes, except the one reformatted test.

- [ ] **Step 1: `CLAUDE.md`**

Replace

```markdown
`oil` is an Arabic-first Flutter application for an Egyptian oil shop. The app shell, theme,
localization and the local database are built; Products is the one feature with data. The architecture below is partly built and partly
the **target** — see "Current state" for which is which before assuming anything is there.
```

with

```markdown
`oil` is an Arabic-first Flutter application for an Egyptian oil shop. The app shell, theme,
localization and the local database are built; Products and Sales are the features with data. The
architecture below is partly built and partly the **target** — see "Current state" for which is
which before assuming anything is there.
```

Replace

```markdown
The app shell, theme, localization, the Drift database and the Products feature are built.
```

with

```markdown
The app shell, theme, localization, the Drift database, Products and Sales are built.
```

Replace

```markdown
- `lib/app/routes/` — the 5-tab shell (Products is live; the other tab views are placeholders
  under `lib/features/*/view/`), `/new-product`, and the debug-only gallery at `/gallery`. See `.claude/rules/routing-and-navigation.md`.
```

with

```markdown
- `lib/app/routes/` — the 5-tab shell (Sales and Products are live; the home, debts and settings
  tab views are placeholders under `lib/features/*/view/`), `/new-product`, `/new-sale`, and the
  debug-only gallery at `/gallery`. See `.claude/rules/routing-and-navigation.md`.
```

Replace

```markdown
- `lib/core/database/` — `AppDatabase` (Drift, schema 1) with the `products` table; code
  generation is limited to this folder by `build.yaml`, and `app_database.g.dart` is committed.
  `guardStream()` sits beside `guard()`.
```

with

```markdown
- `lib/core/database/` — `AppDatabase` (Drift, schema 1) with seven tables: `products`,
  `customers`, `sales`, `sale_lines`, `payments`, `payment_allocations` and `expenses`. Code
  generation is limited to this folder by `build.yaml`, and `app_database.g.dart` is committed.
  `guardStream()` sits beside `guard()`. The schema stays at version 1 until the first release, so a
  phone that ran an older build needs its app data cleared once.
```

Replace

```markdown
  `docs/superpowers/specs/2026-10-04-data-layer-and-products-design.md` and the matching plan.
```

with

```markdown
  `docs/superpowers/specs/2026-10-04-data-layer-and-products-design.md` and the matching plan.
- `lib/features/sales/` — the Sales tab (02), the expense sheet (02b), new sale (03), the add-item
  sheet (03b) and the shortage sheet (03c) end to end: models with `stockAfter` and `shortageFor`,
  one local data source whose `add()` is one transaction, one repository, `SalesCubit`,
  `ExpenseCubit`, `SaleLineCubit`, `NewSaleCubit`, views. Sales imports Products' model,
  `ProductsRepository` and `ProductText`; Products never imports Sales. Spec and plan:
  `docs/superpowers/specs/2026-10-08-sales-and-expenses-design.md` and the matching plan.
```

Replace

```markdown
**Not built yet:** `core/network/` — so `ApiClient` and `ApiConstants` are still names the docs
use that the code has not defined. Home, sales, debts and settings have no data yet; each adds its
tables to `AppDatabase` (issue #3 built the kit and the shell, issue #6 the database and Products).
```

with

```markdown
**Not built yet:** `core/network/` — so `ApiClient` and `ApiConstants` are still names the docs
use that the code has not defined. The invoice (08) is next: it reads a saved sale, and until it
lands 03 saves with «حفظ الفاتورة» and 02's invoice rows open nothing. Debts adds collections on
the `payments` and `payment_allocations` tables Sales created; home and settings have no data yet
and add their own tables to `AppDatabase`. Issue #3 built the kit and the shell, issue #6 the
database and Products, issue #12 Sales.

No screen restocks, recounts or edits a product, because no frame draws one, so stock only goes
down. That gap is with the design owner.
```

Replace

```markdown
- `/new-feature` — scaffold a full feature (model, data, view, view_model, DI) (still
  remote-first; rewritten once sales gives a second local-database feature — do not use yet)
```

with

```markdown
- `/new-feature` — scaffold a full feature (model, data, view, view_model, DI) (still
  remote-first; Products and Sales are the two local-database features to rewrite it from, and
  that rewrite is not done — do not use yet)
```

- [ ] **Step 2: `.claude/rules/architecture.md`**

Replace

```markdown
Dependencies point one direction only: `view → view_model → data → model`. Nothing below
ever imports something above it.
```

with

```markdown
Dependencies point one direction only: `view → view_model → data → model`. Nothing below
ever imports something above it.

## Imports across features

A feature may import another feature's `model/`, its repository and its view text helpers
(`view/widgets/<name>_text.dart`), never its screens, sheets or ViewModels, and only one way:
sales imports products, products never imports sales. `NewSaleCubit` takes `ProductsRepository`
and reads `getAll()`; the sales views use `Product`, `SaleMode` and `ProductText` (`sizedTitle`,
`countsBottles`, `stockLine`), so no product wording is copied into sales. Wording a second feature
needs goes into the owner's text helper. The layer rules still hold across the line: a sales view
never imports `ProductsRepository`.
```

Replace

```markdown
- Route builders and shell branch builders are the `BlocProvider` boundary where `sl<T>()` may
  be called.
```

with

```markdown
- Route builders, shell branch builders and sheet launchers are the `BlocProvider` boundary where
  `sl<T>()` may be called. A sheet launcher (`showExpenseSheet`, `showSaleLineSheet`) creates its
  sheet's Cubit from `sl` in a `BlocProvider` and returns what the sheet pops with; the caller acts
  on that result. Its test registers the factory itself (`sl.registerFactory`) or calls
  `initTestDependencies()`.
```

Replace

```markdown
| View | noun + `View` | `WellsView`, `WellDetailsView` |
```

with

```markdown
| View | noun + `View` | `WellsView`, `WellDetailsView` |
| Sheet launcher | `show` + noun + `Sheet`, returns the outcome | `showExpenseSheet`, `showSaleLineSheet` |
```

- [ ] **Step 3: `.claude/rules/state-management-patterns.md`**

Replace

```markdown
cancel first leaves a gap in which `close()` or a second `watch()` strands a live subscription
that nothing ever cancels.
```

with

```markdown
cancel first leaves a gap in which `close()` or a second `watch()` strands a live subscription
that nothing ever cancels.

`SalesCubit` watches two streams, the day's sales and its expenses, the same way. A day change
swaps both subscriptions and emits `SalesLoading` for the new day. `SalesLoaded` waits until both
streams have delivered for that day, and `close()` cancels both.
```

Replace

```markdown
`NeedsConfirmation` is dropped by `emit`'s equality check and the sheet never reopens.
`buildWhen` keeps the form rendered under the sheet.
```

with

```markdown
`NeedsConfirmation` is dropped by `emit`'s equality check and the sheet never reopens.
`buildWhen` keeps the form rendered under the sheet.

A form Cubit, whose state is one class, makes the confirmation a status that carries the pending
value instead of a variant. `NewSaleCubit.addLine` and `updateLine` check `shortageFor`; a shortage
emits `status: NewSaleStatus.confirmShortage` with `pending`, plus `pendingIndex` for an edited
line. The listener opens 03c with `showStockShortageSheet`; `true` calls `confirmShortage()`, which
applies the pending line and returns to `editing`. For anything else, the View keeps its own copy of
`pending` and `pendingIndex` and calls `cancelShortage()`, which clears both and returns to `editing`,
so an equal confirmation fires again. The View then reopens 03b with the pending line. `buildWhen` keeps the form under the
sheet here too.
```

Replace

```markdown
- A `NeedsConfirmation` state with no cancel path
```

with

```markdown
- A `NeedsConfirmation` state or a confirmation status with no cancel path
```

- [ ] **Step 4: `.claude/rules/widgets.md` and `.claude/rules/localization.md`**

Tasks 2 and 3 wrote the catalogue lines for `emphasized`, `framed`, `inlineMoney`, `caption`, the
text-button tone and the outlined icon tone. Run this command to list the kit files the branch changed:

Run: `git diff --stat main -- lib/core/widgets`
Expected: `custom_elevated_button.dart`, `custom_icon_button.dart`, `custom_numeric_input.dart`,
`custom_text_input.dart`, `form_footer.dart`, `metric_tile.dart`, `quantity_stepper.dart`, and nothing
else.

Each listed file's catalogue line in `widgets.md` must name its change. If the diff lists any other
file, a later task changed the kit: add its parameter to that widget's catalogue line in the same
style.

If Task 17 landed, document grouping as well. In `.claude/rules/widgets.md`, replace Task 2's line

```markdown
- **CustomNumericInput** — normalises Arabic-Indic digits; a comma groups thousands, never a decimal point; the number lays out left-to-right, aligned to the start (`label, controller, allowDecimal, prefix, suffix, suffixIcon, emphasized, …`)
```

with

```markdown
- **CustomNumericInput** — normalises Arabic-Indic digits; a comma groups thousands, never a decimal point; a whole-number field (`allowDecimal: false`) groups thousands while it is typed and keeps the caret after the same digit; the number lays out left-to-right, aligned to the start (`label, controller, allowDecimal, prefix, suffix, suffixIcon, emphasized, …`)
```

In `.claude/rules/localization.md`, replace

```markdown
- On input a comma groups thousands, exactly as `AppFormat` displays it; only `٫` and `.` mark
  a decimal. Mapping `,` to a decimal point turns a typed `1,300` into `1.30`.
```

with

```markdown
- On input a comma groups thousands, exactly as `AppFormat` displays it; only `٫` and `.` mark
  a decimal. Mapping `,` to a decimal point turns a typed `1,300` into `1.30`.
- A whole-number field groups thousands while it is typed («1,000»); a decimal field does not. A
  Cubit reads the text with `DigitsInputFormatter.wholeNumber`, never `int.tryParse`. An input
  formatter only sees typing, so a value a Cubit writes into a controller goes in through
  `DigitsInputFormatter.grouped`. A phone number is text and is never grouped.
```

If Task 17 was dropped, leave both lines unchanged. In Step 5, the grouping row then reads "Still open:
dropped from issue #12, the first in its drop order".

- [ ] **Step 5: `docs/review/2026-10-03-row-7-widget-audit.md`**

In "Deferred to the feature that first needs it", ten rows change. Each new row below starts with the
same first two cells as the row it replaces, and only the last cell changes. Replace each of those ten
rows with its new version:

```markdown
| `CustomNumericInput` emphasized value (~bold22, taller) | sales (02b, 03b) | Built in issue #12: `CustomTextInput`/`CustomNumericInput(emphasized:)` |
| `FormFooter` caption above the primary ("وفّر 100 ج.م") | sales (03) | Built in issue #12: `FormFooter(caption:)` |
| `QuantityStepper` field style (bordered, full width) | sales (03b) | Built in issue #12: `QuantityStepper(framed:)`. Litres step by whole units and are stored in millilitres (sales spec D4) |
| `CustomIconButton` outlined style takes a tone (blue pencil) | sales (03) | Built in issue #12; without a tone the icon stays `onSurface`, so the app bar's back button keeps its look |
| `CustomElevatedButton` text/ghost honour `tone` (grey "إلغاء", red "حذف") | sales (03) | Built in issue #12 for the text variant (grey «إلغاء»). «حذف» is an untoned outlined button (sales spec D10), so ghost still ignores `tone` |
| `AppListTile(showChevron:)` | sales (02) | Still open: 02's invoice rows open nothing until the invoice (08) lands (sales spec D1) |
| `MetricTile` inline money (full-size bold ج.م) | sales (02) | Built in issue #12: `MetricTile(inlineMoney:)` |
| Group thousands while typing ("1,000") | sales (03), debts (07b) | Built in issue #12: a whole-number `CustomNumericInput` groups while typing and keeps the caret after the same digit; `DigitsInputFormatter.wholeNumber` reads it and `DigitsInputFormatter.grouped` writes a Cubit's value; debts reuses it |
| `AppFormat`: time, short date, relative day, numeric date | all | Spec P1: build with the first caller. `AppFormat.time` built in issue #12; 02's «النهارده» and «امبارح» are strings in `DayNavigator`; the short and numeric dates wait for their callers |
| Stock line with ICU plurals ("12 جركن · 2.5 لتر سايب") | home, sales, products | Built for products in issue #6 (`ProductText.stockLine`); sales reuses it in issue #12 over a given stock (`stockLine(l10n, [stock])`), and home will. 01 and 04 word it differently |
```

In "Feature-local, not yet in the spec's table", replace

```markdown
| `StruckPrice` | sales (03, 03b) | List price struck through, no symbol, read as "كان 950" |
| `DeferredRemainderField` | sales (03) | "الباقي آجل": `FieldLabel` over a danger-tinted, field-shaped box with `MoneyText` |
```

with

```markdown
| `StruckPrice` (built, issue #12) | sales (03, 03b) | List price struck through, no symbol, read as "كان 950" |
| `DeferredRemainderField` (built, issue #12) | sales (03) | "الباقي آجل": `FieldLabel` over a danger-tinted, field-shaped box, the amount at its start and «ج.م» at its end, read as one stop |
```

Then replace

```markdown
`SaleLineCard` also gains a danger-tinted shortage variant (03's Castrol line).
```

with

```markdown
`SaleLineCard` and its danger-tinted shortage variant (03's Castrol line) are built (issue #12).
```

In "Questions row 7 opens", replace

```markdown
- `profit_entries` stores per-sale cost and price sums that `sale_lines` already carries
  (`cost_snapshot`, `unit_price`).
```

with

```markdown
- `profit_entries` stores per-sale cost and price sums that `sale_lines` already carries
  (`cost_snapshot`, `unit_price`). Settled in issue #12 (sales spec D2): there is no
  `profit_entries`; 12 computes profit from `sale_lines`.
```

The «AppListTile title emphasis» and tonal-icon rows stay as they are: one is a design question, the
other belongs to settings.

- [ ] **Step 6: Verify everything**

Do not build an APK or the web target. The disk is nearly full, and CI builds neither.

```bash
dart format lib test
git status --short
flutter analyze
flutter test
```

Expected:
- `dart format` changes `test/core/constants/app_locales_test.dart` (a stray from `main`) and nothing
  else, so `git status --short` lists that file and the docs from Steps 1–5.
- `flutter analyze` prints `No issues found!`
- `flutter test` ends with `All tests passed!`

If `dart format` changes any other file, an earlier task skipped its format step. Commit that change
with this task.

- [ ] **Step 7: Commit**

```bash
git add CLAUDE.md .claude/rules docs/review/2026-10-03-row-7-widget-audit.md test/core/constants/app_locales_test.dart
git commit -m "Document sales, sheet launchers and the confirmation status" -m "CLAUDE.md lists sales and the six tables and names the invoice as next; architecture.md lets a feature import another's model, repository and text helpers and makes sheet launchers a BlocProvider boundary; state-management-patterns.md adds confirm-then-continue as a status; the row 7 audit marks the sales rows built. Also formats app_locales_test.dart, which main left unformatted." -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 8: Review reports (with the user)**

Once the branch is green, run `/code-review` and then `/simplify` on the branch. Save both reports under
`docs/review/`, named for the day they run and the issue, the way `2026-10-08-issue-10-code-review.md`
is: `<date>-issue-12-code-review.md` and `<date>-issue-12-simplify.md`. Commit them with the fixes the
user accepts. Then push, open the PR against `main` with the user, and squash-merge it only when the
user says so.

- [ ] **Step 9: Device run (the user)**

First, clear the app's data. The schema is still version 1, so a phone that ran #6 has a database
without the new tables (spec D11). Run `adb shell pm clear com.flutterknights.oil`, or open Settings →
Apps → الجنزوري → Storage → Clear storage. Then start the app with `flutter run` and the phone attached.
Run the list below in Arabic, then repeat it in English (Settings → language). Check the layout once
more with the phone's largest font size.

1. **Products (05):**
   - Add Mobil 5W-30, 4 L, sold both ways: cost 820, jerrycan 950, litre 260, 12 sealed, 2.5 L loose.
   - In «التكلفة», type 1250 first. It reads «1,250» as you type. Put the caret right after the comma
     and press backspace: the 1 goes and «250» is left. Then type 820.
   - Add Castrol GTX 20W-50, 4 L, «لتر بس»: litre 215, 0 sealed, 4 L loose.
2. **Empty day (02):** the sales tab shows «النهارده» with today's date, zero metrics and «مفيش فواتير
   في اليوم ده». The next-day arrow is disabled.
3. **Cash sale (03):**
   - Tap «+ بيع جديد». Customer «كريم». «+ إضافة صنف»: pick Mobil (helper «متاح: 12 جركن · 2.5 لتر
     سايب»), جركن, quantity 2, and change the price to 900. The sheet shows «السعر الأساسي» with a
     struck 950, «رجوع للأساسي», «خصم 50 على الجركن» and «وفّر 100».
   - Tap «إضافة للفاتورة». The card reads «2 جركن × 900» with a struck «950» and «خصم 50». The footer
     shows «الأصناف 1,900 قبل الخصم», 1,800 and «وفّر 100 ج.م».
   - Tap «حفظ الفاتورة». You see «اتحفظت الفاتورة» and return to 02, where a «كاش» row reads «فاتورة 1
     · <time>», «صنف واحد», 1,800.
   - Products shows Mobil at «10 جركن · 2.5 لتر سايب».
4. **Part-paid آجل sale with a confirmed shortage:**
   - Customer «محمد فتحي». Add Mobil by لتر, 3: no shortage.
   - Add Castrol by لتر, 6: 03c shows «المطلوب 6 لتر», «المتاح 4 لتر» and «بعد البيع سالب 2 لتر». Tap
     «أضِف برضه». The card turns red with «المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر».
   - Choose آجل. Type 1000 in «المدفوع دلوقتي»: it reads «1,000» as you type, and «الباقي آجل» shows
     1,070 (780 + 1,290 − 1,000).
   - Plate «ن ص ق 7310». Leave the phone empty, and the amber «من غير تليفون هيبقى صعب تتابع الدين»
     line shows.
   - Tap «حفظ الفاتورة» twice, fast. Exactly one invoice is added: «آجل جزئي», «مدفوع 1,000 · باقي
     1,070», «صنفين», 2,070. The «آجل» metric counts one invoice.
   - Products shows Mobil at «9 جركن · 3.5 لتر سايب» (one jerrycan opened) and Castrol at «0 جركن ·
     سالب 2 لتر · راجع العدّ».
5. **A shortage edited, and a line edited:**
   - New sale «كريم». Add Mobil, جركن, 12: 03c shows 12 requested, 9 available and minus 3 after
     the sale. Tap «عدّل الكمية». 03b reopens with 12. Set 5 and tap «إضافة للفاتورة». The card is normal.
   - Tap its pencil. «تعديل الصنف» opens. Make it 4 and tap «حفظ التعديل».
   - Save. Products shows Mobil at «5 جركن · 3.5 لتر سايب».
6. **Phone fill:**
   - New sale «محمد فتحي». Choose آجل and type phone 01012345678. It stays as typed, with no commas.
     Add Mobil 1 جركن, plate «ن ص ق 7310», and save.
   - Start another sale and type «محمد فتحي»: the phone fills with 01012345678. Change the name to
     «محمد»: the phone clears. Tap «إلغاء»: back on 02, nothing is saved.
7. **Expenses (02b):**
   - Tap «+ مصروف», enter 50 and «شاي وقهوة», then «حفظ المصروف». You see «اتسجل المصروف». The row
     and «مصروفات اليوم · 1» show, and the «مصروفات» metric reads 50.
   - Tap the row. «تعديل المصروف» opens with 50. Type 1500: it reads «1,500». Tap «حفظ التعديل».
   - Tap the row again and «حذف». You see «اتمسح المصروف», and the section hides.
8. **Days and search:**
   - Tap the previous-day arrow: «امبارح», with nothing on it. Add an expense there. It shows on
     yesterday only.
   - Tap the next-day arrow to get back to «النهارده».
   - Search «7310», «فتحي» and «2». Each finds its invoice, and the metrics keep the whole day.
9. **Large text:** at the largest system font, 02 with expenses, 03 with the آجل panel and an error, 03b
   and 03c fit, with no overflow stripes in the debug build.

Note anything that differs in the PR description.

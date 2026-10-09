# Debts and Collections Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** See who owes what and record a payment against it: the debts tab (06), the customer statement (07/07c), the
payment sheet (07b) and 02's «خالصة».

**Architecture:** MVVM per `.claude/rules/architecture.md`, in a new `lib/features/debts/` over the tables sales created.
One Drift join (`_ledger`) folded in Dart feeds two streams (`watchDebtors`, `watchStatement`); one transaction
(`addCollection`) writes a collection; one pure `allocate` makes the 07b preview and the saved rows agree. Three
Cubits: `DebtsCubit` (06), `StatementCubit` (07), `CollectionCubit` (07b).

**Tech Stack:** Flutter 3.44.6, Dart 3.12.2, flutter_bloc 9, dartz, get_it, go_router 18, drift 2.35.1, url_launcher
6.3.x, intl, mocktail 1.0.5.

**Spec:** `docs/superpowers/specs/2026-10-09-debts-and-collections-design.md`

## Global Constraints

- No comments and no doc comments in any file you write (global CLAUDE.md). Leave existing comments alone.
- No redundant type annotations; annotate fields, return types and parameters only.
- Add only `url_launcher: ^6.3.2` (Task 1); raise no other package. No schema change: `AppDatabase` stays at version 1
  and no table changes.
- Imports run one way, debts → sales → products: debts may import sales' `Customer`, `AppRoutes.invoicePath` and
  sales' tests' support; sales never imports debts.
- Money is `Money` (integer piasters); every collection amount is whole pounds, read with
  `DigitsInputFormatter.wholeNumber`; a value written into a controller goes through `DigitsInputFormatter.grouped`.
- No «#» before an invoice number anywhere («فاتورة 1042», «على 1042»).
- Counts use ICU plurals with all six Arabic categories.
- Kit only in features; tokens only (`context.colorScheme`/`AppTone`, `TS`, `AppSpacing`, `AppRadii`, `AppIcons`).
- Every user-facing string is in `lib/l10n/arb/app_ar.arb` (with an `@` description) and `app_en.arb`; run
  `flutter gen-l10n` after editing; the generated `lib/l10n/gen/` is committed. Only Tasks 1 and 5 edit the ARB files;
  their edits are exact old → new anchored on the file's last entry as the previous task left it.
- `if (isClosed) return;` after every `await` and first in a stream listener; a `watch()` swaps its subscription
  synchronously and cancels the old one afterwards (`ProductsCubit.watch()`); `close()` cancels.
- Every write emits `inProgress` first; a second submit while busy does nothing.
- Run `dart format` on touched files before each commit; commit messages end with "Refs #16" and the Co-Authored-By
  trailer for the model that wrote the code.
- Do not copy the repo. Task 13 is the only task that builds an APK.

## Review Focus

1. An amount equal to the customer's remaining (the «كل المتبقي» pill) is valid, closes every open invoice, and the
   snackbar uses the plural; afterwards 07 shows 0 with no «تسجيل دفعة», 06 drops the customer and 02 reads «خالصة» —
   pinned in Tasks 4, 6, 10, 11 and 12.
2. A customer with no phone shows «بدون تليفون» on 06, no subtitle and no dial button on 07, and searching by a phone
   skips them without error — pinned in Tasks 7, 8 and 12.
3. A payment that reaches several invoices allocates oldest first by `(created_at, id)`, two sales saved in the same
   second are ordered by id, and history shows one row listing every split — pinned in Tasks 2, 3 and 4.
4. A statement whose remaining reaches 0 while it is open keeps its stream alive, hides the button, the caption and
   «الفواتير المفتوحة», and shows «فواتير خالصة» — pinned in Tasks 4 and 12.
5. A search typed with another spelling («احمد», «٠١٠١٢») finds the customer by folded name, phone or open plate,
   while the summary keeps every debtor — pinned in Task 7.

---

## File map

| File | Responsibility |
|---|---|
| `lib/core/utils/app_format.dart` | `dayMonthYear()` |
| `lib/core/presentation/utils/relative_day.dart`, `lib/features/sales/view/widgets/day_navigator.dart` | `relativeDay()`, used by 02's navigator and debts |
| `lib/core/error/field_error.dart`, `lib/core/presentation/utils/enum_localization.dart` | `FieldError.aboveRemaining` |
| `lib/core/presentation/utils/url_launching.dart`, `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml` | `launchExternalUri()`, `url_launcher`, the `tel` query |
| `lib/features/debts/model/debt_invoice.dart`, `allocation.dart`, `payment.dart`, `statement.dart` | models and `allocate()` |
| `lib/features/debts/data/debts_local_data_source.dart`, `debts_repository.dart`, `lib/features/debts/debts_di.dart` | the ledger, the streams, `addCollection`, DI |
| `lib/features/debts/view/widgets/debt_text.dart` | every composed debts string |
| `lib/features/sales/view/widgets/sale_text.dart`, `sale_tile.dart` | `SaleBadge.paidOff` |
| `lib/features/debts/view_model/debts_{state,cubit}.dart`, `view/debts_view.dart`, `view/widgets/debtor_tile.dart` | 06 |
| `lib/features/debts/view_model/statement_{state,cubit}.dart` | 07's ViewModel |
| `lib/features/debts/view_model/collection_{state,cubit}.dart`, `view/widgets/collection_sheet.dart`, `payment_allocation_preview.dart` | 07b |
| `lib/features/debts/view/statement_view.dart`, `view/widgets/deferred_invoice_card.dart` | 07 and 07c |
| `lib/app/routes/{app_routes,app_router}.dart` | the debts branch, `/customer-statement` |
| `test/support/debts.dart` | samples and `MockDebtsRepository` |

---

### Task 1: Base — dates, the relative day, `aboveRemaining`, `launchExternalUri`

**Files:**
- Modify: `pubspec.yaml`, `pubspec.lock` (through `flutter pub add`), `android/app/src/main/AndroidManifest.xml`
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`; the generated `lib/l10n/gen/` is committed)
- Modify: `lib/core/utils/app_format.dart`, `lib/core/error/field_error.dart`,
  `lib/core/presentation/utils/enum_localization.dart`, `lib/features/sales/view/widgets/day_navigator.dart`
- Create: `lib/core/presentation/utils/relative_day.dart`, `lib/core/presentation/utils/url_launching.dart`
- Test: `test/core/utils/app_format_test.dart` and `test/core/presentation/utils/enum_localization_test.dart`
  (extend); `test/core/presentation/utils/relative_day_test.dart` and
  `test/core/presentation/utils/url_launching_test.dart` (new);
  `test/features/sales/view/widgets/day_navigator_test.dart` passes unchanged

**Interfaces:**
- Consumes: `AppFormat._resolve` and `AppFormat.dayMonth`; `DateUtils.isSameDay` and `DateUtils.addDaysToDate`
  (material); the l10n keys `dayToday`, `dayYesterday` and `genericError`; `context.l10n`;
  `CustomSnackBar.showError`; the test helpers `testApp`, `launcherApp` and `settleSnackBar` from
  `test/support/pump_app.dart`.
- Produces:
  - `url_launcher: ^6.3.2` in `pubspec.yaml`, and a `tel` VIEW intent in the manifest's one `<queries>`.
  - `static String AppFormat.dayMonthYear(DateTime value, String languageCode)`: `'d MMMM y'` through `_resolve`,
    like `dayMonth`, so «12 سبتمبر 2026» and "12 September 2026". It builds its `DateFormat` per call, so a test
    that formats with it calls `initializeDateFormatting()` in `setUpAll`.
  - `String relativeDay(AppLocalizations l10n, String languageCode, DateTime day, {required DateTime today})` in
    `lib/core/presentation/utils/relative_day.dart`: `l10n.dayToday` on today's calendar day, `l10n.dayYesterday`
    on the day before, else `AppFormat.dayMonth`. `DayNavigator`'s title calls it; its forward arrow still reads
    its own `isToday`.
  - `FieldError.aboveRemaining`, last in the enum, localized to `l10n.fieldAboveRemaining` («أكبر من المتبقي
    عليه», "More than the customer owes"). After this task `fieldAboveRemaining` is the last entry of both ARB
    files; Task 5 anchors on it.
  - `Future<void> launchExternalUri(BuildContext context, Uri uri)` in
    `lib/core/presentation/utils/url_launching.dart`: `launchUrl(uri, mode: LaunchMode.externalApplication)`; a
    `false` result or a throw shows `CustomSnackBar.showError(context, message: context.l10n.genericError)` when
    `context.mounted`, and nothing otherwise.

What this rests on, read in the sources and run in a worktree at `a235e69` before this plan was written:

- **The package.** `flutter pub add 'url_launcher:^6.3.2'` resolved `url_launcher` 6.3.3 and added eight packages
  to the lock (`url_launcher` 6.3.3, `url_launcher_android` 6.3.33, `url_launcher_ios` 6.4.2,
  `url_launcher_linux` 3.2.3, `url_launcher_macos` 3.2.6, `url_launcher_platform_interface` 2.3.2,
  `url_launcher_web` 2.4.3, `url_launcher_windows` 3.1.6), printing `Changed 8 dependencies!`; it moved no
  existing package. A later online resolution may pick a newer patch of one of the eight; it must still move
  nothing else.
- **minSdk.** `android/app/build.gradle.kts` sets `minSdk = flutter.minSdkVersion`. Flutter 3.44.6 sets that to 24
  (`packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt:26`, `val minSdkVersion: Int = 24`), and
  `url_launcher_android` 6.3.33 needs 24 (`android/build.gradle.kts:43`). No Gradle change.
- **What Android does when nothing dials.** `url_launcher_android` 6.3.33's `launchUrl`
  (`lib/url_launcher_android.dart`) throws `PlatformException(code: 'ACTIVITY_NOT_FOUND')` when no activity takes
  the intent; it does not return `false`, as spec D8 says. `launchExternalUri` treats a throw and a `false` alike,
  so the behaviour is the spec's, and the test covers both.
- **The test path.** `UrlLauncherPlatform.instance` defaults to `MethodChannelUrlLauncher`
  (`url_launcher_platform_interface-2.3.2/lib/src/url_launcher_platform.dart`), which sends `launch` on
  `plugins.flutter.io/url_launcher` with `{url, useSafariVC, useWebView, enableJavaScript, enableDomStorage,
  universalLinksOnly, headers}` and reads a `bool` reply, `null` as `false`
  (`lib/method_channel_url_launcher.dart`). `flutter test` does generate
  `.dart_tool/flutter_build/dart_plugin_registrant.dart` with every platform's `dartPluginClass`
  (`UrlLauncherMacOS`, `UrlLauncherLinux`, …) under `Platform.isX`, but on the macOS host the test runner did not
  call it: a throwaway test printing `UrlLauncherPlatform.instance.runtimeType` on the macOS host printed
  `MethodChannelUrlLauncher`, and a mock on `plugins.flutter.io/url_launcher` received `launch {url: tel:0101,
  useSafariVC: false, useWebView: false, enableJavaScript: true, enableDomStorage: true, universalLinksOnly: false,
  headers: {}}` for `LaunchMode.externalApplication`. So a test mocks that channel through
  `TestDefaultBinaryMessengerBinding` and imports nothing from the platform interface, which
  `depend_on_referenced_packages` would flag in `test/` without a dev dependency. `externalApplication` and
  `platformDefault` send the same arguments for a `tel:` URI, so no test can tell the two modes apart; review
  reads the mode.

- [ ] **Step 1: Add `url_launcher` and the `tel` query**

Run: `git status --short pubspec.lock`
Expected: no output. The checks below compare against the committed lock; a locally modified lock is the user's to
settle before this step.

Run: `flutter pub add 'url_launcher:^6.3.2'`
Expected: `Changed 8 dependencies!`, and `pubspec.yaml` gains exactly one line, in alphabetical place:

```yaml
  sqlite3: ^3.5.2
  url_launcher: ^6.3.2
```

Run: `git diff pubspec.lock | grep '^-[^-]'`
Expected: no output (the lock only gains the eight packages).

Run: `git diff --stat pubspec.yaml`
Expected: `pubspec.yaml | 1 +`

`android/app/src/main/AndroidManifest.xml`: the existing `<queries>` gains the dial intent (Android 11+ package
visibility, as the url_launcher README gives it). The comment above `<queries>` stays. Replace

```xml
            <data android:mimeType="text/plain"/>
        </intent>
    </queries>
```

with

```xml
            <data android:mimeType="text/plain"/>
        </intent>
        <intent>
            <action android:name="android.intent.action.VIEW"/>
            <data android:scheme="tel"/>
        </intent>
    </queries>
```

- [ ] **Step 2: Add the string**

`lib/l10n/arb/app_ar.arb`: `invoiceThanks` is the last entry. Replace

```json
  "@invoiceThanks": { "description": "Thank-you line at the foot of the printed invoice" }
}
```

with

```json
  "@invoiceThanks": { "description": "Thank-you line at the foot of the printed invoice" },
  "fieldAboveRemaining": "أكبر من المتبقي عليه",
  "@fieldAboveRemaining": { "description": "Field error when a payment is more than the customer owes" }
}
```

`lib/l10n/arb/app_en.arb`: replace

```json
  "invoiceThanks": "Thank you for your business"
}
```

with

```json
  "invoiceThanks": "Thank you for your business",
  "fieldAboveRemaining": "More than the customer owes"
}
```

Run: `flutter gen-l10n`
Expected: regenerates `lib/l10n/gen/app_localizations.dart`, `app_localizations_ar.dart` and
`app_localizations_en.dart` with the getter `fieldAboveRemaining`; it prints only the usual note that the options
in `l10n.yaml` are used.

- [ ] **Step 3: Write the failing tests**

`test/core/utils/app_format_test.dart`: add a test after `dayMonth`'s. Replace

```dart
  test('dayMonth gives the day and month name', () {
    expect(AppFormat.dayMonth(DateTime(2026, 9, 10), 'ar'), '10 سبتمبر');
    expect(AppFormat.dayMonth(DateTime(2026, 9, 10), 'en'), '10 September');
  });
```

with

```dart
  test('dayMonth gives the day and month name', () {
    expect(AppFormat.dayMonth(DateTime(2026, 9, 10), 'ar'), '10 سبتمبر');
    expect(AppFormat.dayMonth(DateTime(2026, 9, 10), 'en'), '10 September');
  });

  test('dayMonthYear adds the year, with no weekday and no comma', () {
    final sale = DateTime(2026, 9, 12, 10);

    expect(AppFormat.dayMonthYear(sale, 'ar'), '12 سبتمبر 2026');
    expect(AppFormat.dayMonthYear(sale, 'en'), '12 September 2026');
    expect(AppFormat.dayMonthYear(sale, 'fr'), '12 سبتمبر 2026');
  });
```

The file already calls `initializeDateFormatting()` in `setUpAll`.

`test/core/presentation/utils/enum_localization_test.dart`: replace

```dart
    expect(FieldError.tooLarge.localized(l10n), 'لازم يكون أقل من الإجمالي');
```

with

```dart
    expect(FieldError.tooLarge.localized(l10n), 'لازم يكون أقل من الإجمالي');
    expect(FieldError.aboveRemaining.localized(l10n), 'أكبر من المتبقي عليه');
```

and replace

```dart
    expect(FieldError.tooLarge.localized(l10n), 'Must be less than the total');
```

with

```dart
    expect(FieldError.tooLarge.localized(l10n), 'Must be less than the total');
    expect(
      FieldError.aboveRemaining.localized(l10n),
      'More than the customer owes',
    );
```

`test/core/presentation/utils/relative_day_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/presentation/utils/relative_day.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));
  final today = DateTime(2026, 9, 25);

  setUpAll(() async {
    await initializeDateFormatting();
  });

  test('any time today reads «النهارده»', () {
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 25), today: today),
      'النهارده',
    );
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 25, 23, 59), today: today),
      'النهارده',
    );
    expect(
      relativeDay(en, 'en', DateTime(2026, 9, 25, 11), today: today),
      'Today',
    );
  });

  test('any time the day before reads «امبارح»', () {
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 24, 0, 1), today: today),
      'امبارح',
    );
    expect(
      relativeDay(en, 'en', DateTime(2026, 9, 24, 18), today: today),
      'Yesterday',
    );
  });

  test('an older day reads its day and month', () {
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 15, 11), today: today),
      '15 سبتمبر',
    );
    expect(
      relativeDay(en, 'en', DateTime(2026, 9, 23), today: today),
      '23 September',
    );
  });

  test('yesterday crosses a month and a year', () {
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 30), today: DateTime(2026, 10)),
      'امبارح',
    );
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 12, 31), today: DateTime(2027)),
      'امبارح',
    );
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 12, 30), today: DateTime(2027)),
      '30 ديسمبر',
    );
  });
}
```

The month and year cases put yesterday in another month and another year, so comparing day numbers alone
(`day.day == today.day - 1`) would fail them.

`test/core/presentation/utils/url_launching_test.dart`:

```dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/presentation/utils/url_launching.dart';

import '../../../support/pump_app.dart';

const _channel = MethodChannel('plugins.flutter.io/url_launcher');
final _dial = Uri(scheme: 'tel', path: '01012345678');

void main() {
  List<MethodCall> stubLauncher(Future<Object?> Function() reply) {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (call) {
      calls.add(call);
      return reply();
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
    return calls;
  }

  Future<void> launch(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
  }) async {
    await tester.pumpWidget(
      launcherApp(
        (context) => launchExternalUri(context, _dial),
        label: 'اتصال',
        locale: locale,
      ),
    );
    await tester.tap(find.text('اتصال'));
    await tester.pumpAndSettle();
  }

  testWidgets('hands the dialer the number outside the app', (tester) async {
    final calls = stubLauncher(() async => true);

    await launch(tester);

    expect(calls, hasLength(1));
    expect(calls.single.method, 'launch');
    expect(
      calls.single.arguments,
      allOf(
        containsPair('url', 'tel:01012345678'),
        containsPair('useWebView', false),
        containsPair('universalLinksOnly', false),
      ),
    );
    expect(find.text('حصلت مشكلة، حاول تاني'), findsNothing);
  });

  testWidgets('a refused launch shows the generic error', (tester) async {
    stubLauncher(() async => false);

    await launch(tester);

    expect(find.text('حصلت مشكلة، حاول تاني'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('no app to dial with shows the generic error', (tester) async {
    stubLauncher(
      () async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
    );

    await launch(tester, locale: AppLocales.english);

    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await settleSnackBar(tester);
  });

  testWidgets('a screen closed before the answer shows nothing', (
    tester,
  ) async {
    final answer = Completer<Object?>();
    stubLauncher(() => answer.future);

    await launch(tester);
    await tester.pumpWidget(testApp(const SizedBox()));
    answer.complete(false);
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة، حاول تاني'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
```

The first test pins the number and the external launch (`useWebView: false`). A refused launch (`false`) and a
throw (`ACTIVITY_NOT_FOUND`, Android's answer when nothing dials) both show the error. The last test answers only after the button's screen is gone:
dropping the `context.mounted` check makes it fail, because the snackbar would show on a screen that closed.

- [ ] **Step 4: Run them to see them fail**

Run: `flutter test test/core/utils/app_format_test.dart test/core/presentation/utils`
Expected: none of the four files compiles: `Member not found: 'AppFormat.dayMonthYear'`, `Member not found:
'aboveRemaining'`, and `Error when reading 'lib/core/presentation/utils/relative_day.dart': No such file or
directory` (the same for `url_launching.dart`).

- [ ] **Step 5: Implement**

`lib/core/utils/app_format.dart`: replace

```dart
  static const _dayMonthPattern = 'd MMMM';
```

with

```dart
  static const _dayMonthPattern = 'd MMMM';
  static const _dayMonthYearPattern = 'd MMMM y';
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

  static String dayMonthYear(DateTime value, String languageCode) =>
      DateFormat(_dayMonthYearPattern, _resolve(languageCode)).format(value);
```

`lib/core/error/field_error.dart`: replace

```dart
enum FieldError { required, invalidNumber, tooLarge }
```

with

```dart
enum FieldError { required, invalidNumber, tooLarge, aboveRemaining }
```

`lib/core/presentation/utils/enum_localization.dart`: replace

```dart
    FieldError.tooLarge => l10n.fieldTooLarge,
```

with

```dart
    FieldError.tooLarge => l10n.fieldTooLarge,
    FieldError.aboveRemaining => l10n.fieldAboveRemaining,
```

The switch is exhaustive, so the analyzer would refuse the enum value without this line; no other code switches
over `FieldError`.

`lib/core/presentation/utils/relative_day.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../utils/app_format.dart';

String relativeDay(
  AppLocalizations l10n,
  String languageCode,
  DateTime day, {
  required DateTime today,
}) => DateUtils.isSameDay(day, today)
    ? l10n.dayToday
    : DateUtils.isSameDay(day, DateUtils.addDaysToDate(today, -1))
    ? l10n.dayYesterday
    : AppFormat.dayMonth(day, languageCode);
```

This is `DayNavigator`'s title expression, moved unchanged. `DateUtils.addDaysToDate` builds the day before from
the calendar (`DateTime(year, month, day - 1)`), so it crosses a month, a year and a clock change. The file sits
in `core/presentation/utils/` beside `enum_localization.dart` because it reads `AppLocalizations`; `core/utils/`
imports no l10n.

`lib/core/presentation/utils/url_launching.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/locale_info.dart';
import '../../widgets/custom_snackbar.dart';

Future<void> launchExternalUri(BuildContext context, Uri uri) async {
  final launched = await launchUrl(
    uri,
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (launched || !context.mounted) return;
  CustomSnackBar.showError(context, message: context.l10n.genericError);
}
```

`catchError` folds a throw (`ACTIVITY_NOT_FOUND` on Android) into `false`, so one branch shows the error. The early
return names `context.mounted` before the snackbar reads `context`, which `use_build_context_synchronously`
accepts. It is wakil's `launchExternalUri`, with oil's `context.l10n` in place of a global string and one error
branch instead of two.

`lib/features/sales/view/widgets/day_navigator.dart`: replace

```dart
import '../../../../core/constants/locale_info.dart';
```

with

```dart
import '../../../../core/constants/locale_info.dart';
import '../../../../core/presentation/utils/relative_day.dart';
```

and replace

```dart
    final title = isToday
        ? l10n.dayToday
        : DateUtils.isSameDay(day, DateUtils.addDaysToDate(today, -1))
        ? l10n.dayYesterday
        : AppFormat.dayMonth(day, context.locale);
```

with

```dart
    final title = relativeDay(l10n, context.locale, day, today: today);
```

`isToday` stays for the forward arrow, and `AppFormat` stays imported for the full date under the title.

- [ ] **Step 6: Run the tests to see them pass**

Run: `flutter test test/core/utils/app_format_test.dart test/core/presentation/utils test/features/sales/view/widgets/day_navigator_test.dart`
Expected: `+36: All tests passed!` (19 in `app_format_test.dart`, 4 each in `enum_localization_test.dart`,
`relative_day_test.dart` and `url_launching_test.dart`, and `DayNavigator`'s 5, unchanged).

- [ ] **Step 7: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+757: All tests passed!`

- [ ] **Step 8: Format and commit**

```bash
dart format lib/core lib/features/sales/view/widgets/day_navigator.dart test/core
git add pubspec.yaml pubspec.lock android/app/src/main/AndroidManifest.xml lib/l10n lib/core lib/features/sales/view/widgets/day_navigator.dart test/core
git commit -m "Add dayMonthYear, relativeDay, aboveRemaining and launchExternalUri" -m "The statement dates a sale with its year and a payment as today, yesterday or its day and month, the day navigator's wording now shared from core. The payment sheet gets its above-the-remaining error, and url_launcher opens the dialer, showing the generic error when nothing can dial." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 2: Debts models and `allocate`

**Files:**
- Create: `lib/features/debts/model/debt_invoice.dart`, `lib/features/debts/model/allocation.dart`,
  `lib/features/debts/model/payment.dart`, `lib/features/debts/model/statement.dart`, `test/support/debts.dart`
- Test: `test/features/debts/model/allocation_test.dart`, `test/features/debts/model/statement_test.dart` (new)

**Interfaces:**
- Consumes: `Money` (`+`, `-`, `compareTo`, `isZero`, `piasters`, `Money.zero`, `Money.pounds`); sales'
  `Customer`; `sampleCustomer` from `test/support/sales.dart`. Nothing from Task 1.
- Produces:
  - `debt_invoice.dart`: `typedef LatestAllocation = ({Money amount, DateTime paidAt});` and
    `class DebtInvoice extends Equatable` with `const DebtInvoice({required int id, required DateTime createdAt, required String plate, required Money total, required Money paid, LatestAllocation? latest})`
    and `Money get remaining => total - paid;`. `props` holds all six fields.
  - `allocation.dart`: `class Allocation extends Equatable` with `const Allocation({required int saleId, required Money amount})`,
    and `List<Allocation> allocate(Money amount, List<DebtInvoice> open)` (the spec's four rules).
  - `payment.dart`: `class Payment extends Equatable` with `const Payment({required int id, required DateTime createdAt, required Money amount, required List<Allocation> allocations})`.
  - `statement.dart`: `class Statement extends Equatable` with `const Statement({required Customer customer, required List<DebtInvoice> open, required List<DebtInvoice> paidOff, required List<Payment> payments})`,
    `Money get remaining` (Σ `open`'s remaining) and `DateTime? get lastPaymentAt => payments.firstOrNull?.createdAt`
    (payments come newest first).
  - `test/support/debts.dart`: `final sampleToday = DateTime(2026, 9, 25);`;
    `sampleDebtInvoice({int id = 1042, DateTime? createdAt, String plate = 'س ب ع 2190', Money total = const Money.pounds(500), Money paid = const Money.pounds(200), LatestAllocation? latest})`
    (12 September 2026 10:00, no `latest`); `samplePayment({int id = 7, DateTime? createdAt, Money amount = const Money.pounds(200), List<Allocation>? allocations})`
    (15 September 2026 11:00, 200 on 1042); `sampleStatement({Customer? customer, List<DebtInvoice>? open, List<DebtInvoice> paidOff = const [], List<Payment>? payments})`,
    frame 07's Ahmed: customer 12 «أحمد سعيد» «01012345678»; open #1042 (500, 200 paid by that payment, 300 left)
    and #1057 (20 September 10:00, «ط م ر 441», 1,000, nothing paid); remaining 1,300; payments
    `[samplePayment()]`. `sampleToday` is the one "today" every test that renders a relative day uses (Tasks 5, 8,
    9, 11 and 12): 15 September reads «15 سبتمبر», 25 September «النهارده», 24 September «امبارح».

`Money` has no `<` or `>`; `allocate` compares with `compareTo` and `piasters`, as `NewSaleCubit` checks the
paid-now limit. `firstOrNull` is `dart:core`'s, so no `package:collection` import. `allocate` trusts the order it
is given (rule 1): it never sorts, so the fold's `(created_at, id)` order is the allocation order; the test with
two invoices from the same second pins that it keeps the order it receives. It sums `open`'s remaining itself
because the contract hands it `open`, not a `Statement`.

- [ ] **Step 1: Write the failing tests and the samples**

`test/support/debts.dart`:

```dart
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/model/debt_invoice.dart';
import 'package:oil/features/debts/model/payment.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/sales/model/customer.dart';

import 'sales.dart';

final sampleToday = DateTime(2026, 9, 25);

DebtInvoice sampleDebtInvoice({
  int id = 1042,
  DateTime? createdAt,
  String plate = 'س ب ع 2190',
  Money total = const Money.pounds(500),
  Money paid = const Money.pounds(200),
  LatestAllocation? latest,
}) => DebtInvoice(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 9, 12, 10),
  plate: plate,
  total: total,
  paid: paid,
  latest: latest,
);

Payment samplePayment({
  int id = 7,
  DateTime? createdAt,
  Money amount = const Money.pounds(200),
  List<Allocation>? allocations,
}) => Payment(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 9, 15, 11),
  amount: amount,
  allocations:
      allocations ??
      const [Allocation(saleId: 1042, amount: Money.pounds(200))],
);

Statement sampleStatement({
  Customer? customer,
  List<DebtInvoice>? open,
  List<DebtInvoice> paidOff = const [],
  List<Payment>? payments,
}) => Statement(
  customer:
      customer ??
      sampleCustomer(id: 12, name: 'أحمد سعيد', phone: '01012345678'),
  open:
      open ??
      [
        sampleDebtInvoice(
          latest: (
            amount: const Money.pounds(200),
            paidAt: DateTime(2026, 9, 15, 11),
          ),
        ),
        sampleDebtInvoice(
          id: 1057,
          createdAt: DateTime(2026, 9, 20, 10),
          plate: 'ط م ر 441',
          total: const Money.pounds(1000),
          paid: Money.zero,
        ),
      ],
  paidOff: paidOff,
  payments: payments ?? [samplePayment()],
);
```

Task 4 adds `MockDebtsRepository` and its two imports to this file; it has no mocktail import until then.

`test/features/debts/model/allocation_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/allocation.dart';

import '../../../support/debts.dart';

final _open = sampleStatement().open;

void main() {
  test('a payment below the oldest invoice stays on it', () {
    expect(allocate(const Money.pounds(100), _open), const [
      Allocation(saleId: 1042, amount: Money.pounds(100)),
    ]);
  });

  test('a payment equal to the oldest remaining closes it and stops', () {
    expect(allocate(const Money.pounds(300), _open), const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
    ]);
  });

  test('07b: 1,000 closes 1042 with 300 and puts 700 on 1057', () {
    expect(allocate(const Money.pounds(1000), _open), const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
      Allocation(saleId: 1057, amount: Money.pounds(700)),
    ]);
  });

  test('the whole remaining closes every open invoice', () {
    expect(allocate(const Money.pounds(1300), _open), const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
      Allocation(saleId: 1057, amount: Money.pounds(1000)),
    ]);
  });

  test('the result is a prefix of open: all but the last close', () {
    final open = [
      sampleDebtInvoice(
        id: 1,
        total: const Money.pounds(100),
        paid: Money.zero,
      ),
      sampleDebtInvoice(
        id: 2,
        total: const Money.pounds(200),
        paid: const Money.pounds(50),
      ),
      sampleDebtInvoice(
        id: 3,
        total: const Money.pounds(300),
        paid: Money.zero,
      ),
      sampleDebtInvoice(
        id: 4,
        total: const Money.pounds(400),
        paid: Money.zero,
      ),
    ];

    for (final pounds in [1, 100, 101, 250, 251, 549, 550, 950]) {
      final allocations = allocate(Money.pounds(pounds), open);

      expect(allocations.length, lessThanOrEqualTo(open.length));
      for (final (i, allocation) in allocations.indexed) {
        expect(allocation.saleId, open[i].id, reason: '$pounds');
        if (i < allocations.length - 1) {
          expect(allocation.amount, open[i].remaining, reason: '$pounds');
        }
      }
      expect(allocations.last.amount.piasters, greaterThan(0));
      expect(
        allocations.fold(Money.zero, (sum, next) => sum + next.amount),
        Money.pounds(pounds),
      );
    }
  });

  test('two invoices from the same second go in the order given', () {
    final saved = DateTime(2026, 9, 20, 10);
    final first = sampleDebtInvoice(id: 5, createdAt: saved, paid: Money.zero);
    final second = sampleDebtInvoice(id: 6, createdAt: saved, paid: Money.zero);

    expect(allocate(const Money.pounds(600), [first, second]), const [
      Allocation(saleId: 5, amount: Money.pounds(500)),
      Allocation(saleId: 6, amount: Money.pounds(100)),
    ]);
  });

  test('nothing, a negative or more than is owed throws', () {
    expect(() => allocate(Money.zero, _open), throwsArgumentError);
    expect(
      () => allocate(const Money.pounds(-100), _open),
      throwsArgumentError,
    );
    expect(() => allocate(const Money(130001), _open), throwsArgumentError);
    expect(
      () => allocate(const Money.pounds(100), const []),
      throwsArgumentError,
    );
  });
}
```

`_open` is 07's two invoices: 300 left on 1042, 1,000 on 1057. The first four tests are the spec's cases on frame
data; 1,300 is the «كل المتبقي» pill (Review Focus 1). The prefix test walks amounts on both sides of each
invoice's edge and pins rule 3: allocation *i* belongs to `open[i]`, every one but the last closes its invoice, the
last is above 0, and the shares add up to the payment. The last test pins rule 4: zero, a negative, one piaster
over 1,300, and anything at all with nothing open.

`test/features/debts/model/statement_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/allocation.dart';

import '../../../support/debts.dart';

void main() {
  test('an invoice owes its total less what was paid', () {
    expect(sampleDebtInvoice().remaining, const Money.pounds(300));
    expect(
      sampleDebtInvoice(paid: const Money.pounds(500)).remaining,
      Money.zero,
    );
  });

  test('a statement owes what its open invoices still owe', () {
    final paidOff = sampleDebtInvoice(id: 1001, paid: const Money.pounds(500));

    expect(sampleStatement().remaining, const Money.pounds(1300));
    expect(
      sampleStatement(paidOff: [paidOff]).remaining,
      const Money.pounds(1300),
    );
    expect(
      sampleStatement(open: const [], paidOff: [paidOff]).remaining,
      Money.zero,
    );
  });

  test('the last payment is the first in the list, newest first', () {
    final collection = samplePayment(
      id: 9,
      createdAt: DateTime(2026, 9, 25, 9),
      amount: const Money.pounds(1000),
      allocations: const [
        Allocation(saleId: 1042, amount: Money.pounds(300)),
        Allocation(saleId: 1057, amount: Money.pounds(700)),
      ],
    );

    expect(sampleStatement(payments: const []).lastPaymentAt, isNull);
    expect(sampleStatement().lastPaymentAt, DateTime(2026, 9, 15, 11));
    expect(
      sampleStatement(payments: [collection, samplePayment()]).lastPaymentAt,
      DateTime(2026, 9, 25, 9),
    );
  });

  test('every model compares by value', () {
    expect(sampleStatement(), sampleStatement());
    expect(sampleDebtInvoice(), isNot(sampleStatement().open.first));
    expect(
      samplePayment(),
      isNot(
        samplePayment(
          allocations: const [
            Allocation(saleId: 1057, amount: Money.pounds(200)),
          ],
        ),
      ),
    );
    expect(sampleStatement(payments: const []), isNot(sampleStatement()));
  });
}
```

A paid-off invoice never adds to what a statement owes. The value test fails if `latest` or `allocations` were
left out of `props`, which the Cubits' `Equatable` states rely on to emit a changed statement.

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/debts/model`
Expected: neither file compiles: `Error when reading 'lib/features/debts/model/allocation.dart': No such file or
directory`, and the same for `debt_invoice.dart`, `payment.dart` and `statement.dart` from
`test/support/debts.dart`.

- [ ] **Step 3: Create the models**

`lib/features/debts/model/debt_invoice.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

typedef LatestAllocation = ({Money amount, DateTime paidAt});

class DebtInvoice extends Equatable {
  final int id;
  final DateTime createdAt;
  final String plate;
  final Money total;
  final Money paid;
  final LatestAllocation? latest;

  const DebtInvoice({
    required this.id,
    required this.createdAt,
    required this.plate,
    required this.total,
    required this.paid,
    this.latest,
  });

  Money get remaining => total - paid;

  @override
  List<Object?> get props => [id, createdAt, plate, total, paid, latest];
}
```

`lib/features/debts/model/allocation.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'debt_invoice.dart';

class Allocation extends Equatable {
  final int saleId;
  final Money amount;

  const Allocation({required this.saleId, required this.amount});

  @override
  List<Object?> get props => [saleId, amount];
}

List<Allocation> allocate(Money amount, List<DebtInvoice> open) {
  final owed = open.fold(Money.zero, (sum, invoice) => sum + invoice.remaining);
  if (amount.piasters <= 0 || amount.compareTo(owed) > 0) {
    throw ArgumentError.value(amount, 'amount');
  }
  final allocations = <Allocation>[];
  var left = amount;
  for (final invoice in open) {
    if (left.isZero) break;
    final share = left.compareTo(invoice.remaining) < 0
        ? left
        : invoice.remaining;
    allocations.add(Allocation(saleId: invoice.id, amount: share));
    left -= share;
  }
  return allocations;
}
```

`lib/features/debts/model/payment.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'allocation.dart';

class Payment extends Equatable {
  final int id;
  final DateTime createdAt;
  final Money amount;
  final List<Allocation> allocations;

  const Payment({
    required this.id,
    required this.createdAt,
    required this.amount,
    required this.allocations,
  });

  @override
  List<Object?> get props => [id, createdAt, amount, allocations];
}
```

`lib/features/debts/model/statement.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../sales/model/customer.dart';
import 'debt_invoice.dart';
import 'payment.dart';

class Statement extends Equatable {
  final Customer customer;
  final List<DebtInvoice> open;
  final List<DebtInvoice> paidOff;
  final List<Payment> payments;

  const Statement({
    required this.customer,
    required this.open,
    required this.paidOff,
    required this.payments,
  });

  Money get remaining =>
      open.fold(Money.zero, (sum, invoice) => sum + invoice.remaining);

  DateTime? get lastPaymentAt => payments.firstOrNull?.createdAt;

  @override
  List<Object?> get props => [customer, open, paidOff, payments];
}
```

Notes for the reviewer:
- `allocate` checks `open`'s total before it walks, so the throw (rule 4) leaves nothing half-built; inside
  `addCollection`'s transaction (Task 4) it aborts before any insert. `guard()`'s bare catch turns that
  `ArgumentError` into `UnknownFailure`, as the spec's Risks accept.
- The loop stops once nothing is left, so no allocation is 0 (rule 3): with rule 1's every-entry-above-0, each
  share is `min(left, remaining)` and above 0.
- `Statement` imports sales' `Customer`: debts → sales, the one way the spec allows (D2).

- [ ] **Step 4: Run them to see them pass**

Run: `flutter test test/features/debts/model`
Expected: `+11: All tests passed!` (7 in `allocation_test.dart`, 4 in `statement_test.dart`).

- [ ] **Step 5: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+768: All tests passed!`

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/debts test/support/debts.dart test/features/debts
git add lib/features/debts test/support/debts.dart test/features/debts
git commit -m "Add the debts models and allocate" -m "A statement is a customer with their open and paid-off deferred invoices and their payments, newest first; the debts tab's rows are statements too. allocate spreads a payment over the open invoices oldest first, never leaves a zero share, and refuses an amount that is not above 0 or is more than is owed." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 3: `DebtsLocalDataSource` — the ledger and its two streams

**Files:**
- Create: `lib/features/debts/data/debts_local_data_source.dart`
- Test: `test/features/debts/data/debts_local_data_source_test.dart` (new)

**Interfaces:**
- Consumes: Task 2's `DebtInvoice` (with `remaining` and the `LatestAllocation` record), `Allocation`, `Payment` and
  `Statement` (with `remaining`); in tests, `sampleStatement()`, `sampleDebtInvoice()` and `samplePayment()` from
  `test/support/debts.dart` (Task 2), `sampleCustomer()` from `test/support/sales.dart` and `testDatabase()` from
  `test/support/dependencies.dart`; sales' `Customer`; the `AppDatabase` tables `customers`, `sales`, `payments` and
  `paymentAllocations` with their companions.
- Produces: `class DebtsLocalDataSource` with `final AppDatabase db;` and `const DebtsLocalDataSource({required this.db})`;
  `Stream<List<Statement>> watchDebtors()`; `Stream<Statement> watchStatement(int customerId)`; and three private
  members that Task 4's `addCollection` reuses: `_ledger()`, `_ledgerOf(int customerId)` (the ledger filtered to one
  customer) and `_fold(List<TypedResult> rows)`.

How it reads (spec "Debts data", D3, D5, D6):
- `_ledger()` is the spec's join: every customer, left-joined to their آجل sales (`is_debt` sits in the join
  condition, so a customer with no آجل sale still yields one row with the sale columns null), to those sales'
  allocations and to each allocation's payment, ordered by `sales.created_at, sales.id, allocations.id`. Nothing is
  summed in SQL.
- The ORDER BY sorts by sale time across all customers, so one customer's rows are not adjacent: Ahmed's sale of 1
  September and his sale of 3 September sit on either side of Mohamed's sale of 2 September. `_fold` therefore groups
  by customer id in a `Map` (one private `_Ledger` per customer, in first-seen order) and, inside a ledger, payments by
  payment id in a second `Map`. It never starts a new statement when the customer changes from the row before.
- Inside a ledger, sales keep row order, which is oldest first by `(created_at, id)`. `paid` sums each sale's
  allocation amounts. `latest` keeps the allocation whose payment is latest by `(created_at, id)`. It is not the last
  row: the rows run by `allocations.id`, and a payment entered later can carry an earlier date. Each payment keeps its
  allocations in row order, which is oldest invoice first, and the payments are then sorted `created_at DESC, id DESC`.
  `open` is the sales with remaining above 0, in row order. `paidOff` is the rest in reverse row order, which is
  already newest first by `(created_at, id)`, so it needs no second sort.
- `watchDebtors()` keeps the statements whose remaining is above 0 and sorts them by remaining, highest first, then by
  name.
- `watchStatement(id)` filters on `customers.id` and takes `List.single` of the fold on each emission. A cash-only
  customer folds to one statement with empty lists, so remaining is 0 and nothing errors. An id with no customer row
  folds to nothing, and `.single` throws `StateError` inside `Stream.map`. `map` sends that to the listener as an error
  event and keeps the subscription. Task 4's repository turns it into `Left(UnknownFailure)` through `guardStream`.
- The join names all four tables, so Drift re-runs both streams after any write to `customers`, `sales`, `payments`
  or `payment_allocations`. A sale or a collection then shows on 06 and 07 with no pop result.

Notes on Drift 2.35.1, checked in a worktree:
- `SimpleSelectStatement.join` returns a raw `JoinedSelectStatement` (`select.dart:117`), so `_ledger()` returns
  `JoinedSelectStatement`. The spec's `JoinedSelectStatement<$CustomersTable, CustomerRow>` does not compile: "A value
  of type 'JoinedSelectStatement<HasResultSet, dynamic>' can't be returned from a function with return type
  'JoinedSelectStatement<$CustomersTable, CustomerRow>'".
- `readTableOrNull` reads the three outer-joined tables. A row with an allocation always has its payment, because the
  foreign key guarantees it. The fold still reads both and skips the row if either is null.
- Drift stores a `DateTime` as whole seconds, so the fixtures use whole-second times and read them back equal.
- Dropping `OrderingTerm.asc(sales.id)` passes all nine tests. SQLite scans `sales` in rowid order, and the rowid is
  the id, so sales saved in the same second come back by id even without the clause. The clause makes that order part
  of the query's contract instead of a side effect of SQLite's query plan, as the invoice's line order does.

The test inserts rows through the Drift companions, with set times. Frame 07's Ahmed gets set ids as well: customer
12, sales 1042 and 1057, payment 7. That lets the first test assert that the whole fold equals `sampleStatement()`, so
the shape Tasks 7–12 render is the shape the database produces. `pay` writes a payment and its allocations in one
transaction, so each stream sees one update. No sale lines are inserted, because the ledger never reads them and no
foreign key needs them. A projection that holds a list is itself a list, not a record, because a record compares a
nested list by identity.

Each of these changes, made to the implementation below, fails at least one test:
- taking the last allocation row as `latest` (one test);
- dropping `.reversed` from `paidOff` (two tests);
- dropping the payments sort (three tests);
- dropping the debtor filter (one test);
- dropping `is_debt` from the join condition (two tests).

A fold that starts a new statement whenever the customer changes from the row before fails two tests, one of them
the interleaving test.

- [ ] **Step 1: Write the failing test** — `test/features/debts/data/debts_local_data_source_test.dart`

```dart
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
import 'package:oil/features/debts/model/allocation.dart';

import '../../../support/debts.dart';
import '../../../support/dependencies.dart';
import '../../../support/sales.dart';

void main() {
  late AppDatabase db;
  late DebtsLocalDataSource source;

  setUp(() {
    db = testDatabase();
    source = DebtsLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  Future<int> addCustomer(String name, {int? id, String? phone}) {
    return db
        .into(db.customers)
        .insert(
          CustomersCompanion.insert(
            id: Value.absentIfNull(id),
            name: name,
            phone: Value(phone),
          ),
        );
  }

  Future<int> addSale(
    int customerId,
    DateTime createdAt, {
    int? id,
    int pounds = 500,
    bool isDebt = true,
    String plate = 'س ب ع 2190',
  }) {
    return db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            id: Value.absentIfNull(id),
            customerId: customerId,
            createdAt: createdAt,
            total: pounds * 100,
            isDebt: isDebt,
            plate: Value(isDebt ? plate : null),
          ),
        );
  }

  Future<int> pay(
    int customerId,
    DateTime createdAt,
    Map<int, int> poundsBySale, {
    int? id,
    bool atSale = false,
  }) {
    final pounds = poundsBySale.values.fold(0, (sum, each) => sum + each);
    return db.transaction(() async {
      final paymentId = await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              id: Value.absentIfNull(id),
              customerId: customerId,
              amount: pounds * 100,
              createdAt: createdAt,
              source: atSale ? 'sale' : 'collection',
            ),
          );
      for (final MapEntry(key: saleId, value: share) in poundsBySale.entries) {
        await db
            .into(db.paymentAllocations)
            .insert(
              PaymentAllocationsCompanion.insert(
                paymentId: paymentId,
                saleId: saleId,
                amount: share * 100,
              ),
            );
      }
      return paymentId;
    });
  }

  Future<void> addAhmed() async {
    await addCustomer('أحمد سعيد', id: 12, phone: '01012345678');
    await addSale(12, DateTime(2026, 9, 12, 10), id: 1042);
    await addSale(
      12,
      DateTime(2026, 9, 20, 10),
      id: 1057,
      pounds: 1000,
      plate: 'ط م ر 441',
    );
    await pay(12, DateTime(2026, 9, 15, 11), {1042: 200}, id: 7);
  }

  test(
    'a statement folds frame 07: two open invoices and one payment',
    () async {
      await addAhmed();

      expect(await source.watchStatement(12).first, sampleStatement());
    },
  );

  test(
    'debtors leave out cash-only and paid-off customers and sort by debt, then name',
    () async {
      await addAhmed();
      final mohamed = await addCustomer('محمد فتحي');
      final mahmoud = await addCustomer('محمود');
      final karim = await addCustomer('كريم');
      final sami = await addCustomer('سامي');
      final cleared = await addSale(mohamed, DateTime(2026, 9, 1, 9));
      await pay(mohamed, DateTime(2026, 9, 2, 9), {cleared: 500});
      await addSale(
        mohamed,
        DateTime(2026, 9, 14, 9),
        pounds: 300,
        plate: 'ن ص ق 7310',
      );
      await addSale(
        mahmoud,
        DateTime(2026, 9, 16, 9),
        pounds: 300,
        plate: 'م ص ر 55',
      );
      await addSale(karim, DateTime(2026, 9, 17, 9), isDebt: false);
      final paidOff = await addSale(sami, DateTime(2026, 9, 18, 9));
      await pay(sami, DateTime(2026, 9, 18, 9), {paidOff: 500}, atSale: true);

      final debtors = await source.watchDebtors().first;

      expect(
        [
          for (final debtor in debtors)
            [
              debtor.customer.name,
              debtor.remaining,
              for (final invoice in debtor.open) invoice.plate,
            ],
        ],
        [
          ['أحمد سعيد', const Money.pounds(1300), 'س ب ع 2190', 'ط م ر 441'],
          ['محمد فتحي', const Money.pounds(300), 'ن ص ق 7310'],
          ['محمود', const Money.pounds(300), 'م ص ر 55'],
        ],
      );
      expect(debtors.first, sampleStatement());
    },
  );

  test(
    'a statement splits open invoices, oldest first, from paid-off ones, newest first',
    () async {
      final id = await addCustomer('محمود حسن');
      final first = await addSale(id, DateTime(2026, 9, 1, 9), pounds: 400);
      final second = await addSale(
        id,
        DateTime(2026, 9, 3, 10),
        pounds: 200,
        plate: 'ن ص ق 7310',
      );
      final third = await addSale(
        id,
        DateTime(2026, 9, 8, 10),
        pounds: 600,
        plate: 'م ص ر 55',
      );
      final fourth = await addSale(id, DateTime(2026, 9, 9, 10), pounds: 300);
      final atSale = await pay(id, DateTime(2026, 9, 1, 9), {
        first: 100,
      }, atSale: true);
      final collection = await pay(id, DateTime(2026, 9, 5, 12), {
        first: 300,
        second: 200,
      });
      final atThird = await pay(id, DateTime(2026, 9, 8, 10), {
        third: 100,
      }, atSale: true);

      final statement = await source.watchStatement(id).first;

      expect(
        statement,
        sampleStatement(
          customer: sampleCustomer(id: id, name: 'محمود حسن'),
          open: [
            sampleDebtInvoice(
              id: third,
              createdAt: DateTime(2026, 9, 8, 10),
              plate: 'م ص ر 55',
              total: const Money.pounds(600),
              paid: const Money.pounds(100),
              latest: (
                amount: const Money.pounds(100),
                paidAt: DateTime(2026, 9, 8, 10),
              ),
            ),
            sampleDebtInvoice(
              id: fourth,
              createdAt: DateTime(2026, 9, 9, 10),
              total: const Money.pounds(300),
              paid: Money.zero,
            ),
          ],
          paidOff: [
            sampleDebtInvoice(
              id: second,
              createdAt: DateTime(2026, 9, 3, 10),
              plate: 'ن ص ق 7310',
              total: const Money.pounds(200),
              paid: const Money.pounds(200),
              latest: (
                amount: const Money.pounds(200),
                paidAt: DateTime(2026, 9, 5, 12),
              ),
            ),
            sampleDebtInvoice(
              id: first,
              createdAt: DateTime(2026, 9, 1, 9),
              total: const Money.pounds(400),
              paid: const Money.pounds(400),
              latest: (
                amount: const Money.pounds(300),
                paidAt: DateTime(2026, 9, 5, 12),
              ),
            ),
          ],
          payments: [
            samplePayment(
              id: atThird,
              createdAt: DateTime(2026, 9, 8, 10),
              amount: const Money.pounds(100),
              allocations: [
                Allocation(saleId: third, amount: const Money.pounds(100)),
              ],
            ),
            samplePayment(
              id: collection,
              createdAt: DateTime(2026, 9, 5, 12),
              amount: const Money.pounds(500),
              allocations: [
                Allocation(saleId: first, amount: const Money.pounds(300)),
                Allocation(saleId: second, amount: const Money.pounds(200)),
              ],
            ),
            samplePayment(
              id: atSale,
              createdAt: DateTime(2026, 9, 1, 9),
              amount: const Money.pounds(100),
              allocations: [
                Allocation(saleId: first, amount: const Money.pounds(100)),
              ],
            ),
          ],
        ),
      );
    },
  );

  test(
    'latest and history follow the payment time, then its id, not the insert order',
    () async {
      final id = await addCustomer('محمود حسن');
      final sale = await addSale(id, DateTime(2026, 9, 1, 9), pounds: 900);
      final later = await pay(id, DateTime(2026, 9, 20, 9), {sale: 100});
      final earlier = await pay(id, DateTime(2026, 9, 10, 9), {sale: 50});

      final before = await source.watchStatement(id).first;

      expect(before.open.single.latest, (
        amount: const Money.pounds(100),
        paidAt: DateTime(2026, 9, 20, 9),
      ));
      expect(
        [for (final payment in before.payments) payment.id],
        [later, earlier],
      );

      final sameSecond = await pay(id, DateTime(2026, 9, 20, 9), {sale: 30});

      final after = await source.watchStatement(id).first;

      expect(after.open.single.paid, const Money.pounds(180));
      expect(after.open.single.latest, (
        amount: const Money.pounds(30),
        paidAt: DateTime(2026, 9, 20, 9),
      ));
      expect(
        [for (final payment in after.payments) payment.id],
        [sameSecond, later, earlier],
      );
    },
  );

  test(
    'a collection over two invoices is one history entry and adds to each paid',
    () async {
      await addAhmed();
      final collection = await pay(12, DateTime(2026, 9, 25, 12), {
        1042: 300,
        1057: 700,
      });

      final statement = await source.watchStatement(12).first;

      expect(
        statement,
        sampleStatement(
          open: [
            sampleDebtInvoice(
              id: 1057,
              createdAt: DateTime(2026, 9, 20, 10),
              plate: 'ط م ر 441',
              total: const Money.pounds(1000),
              paid: const Money.pounds(700),
              latest: (
                amount: const Money.pounds(700),
                paidAt: DateTime(2026, 9, 25, 12),
              ),
            ),
          ],
          paidOff: [
            sampleDebtInvoice(
              paid: const Money.pounds(500),
              latest: (
                amount: const Money.pounds(300),
                paidAt: DateTime(2026, 9, 25, 12),
              ),
            ),
          ],
          payments: [
            samplePayment(
              id: collection,
              createdAt: DateTime(2026, 9, 25, 12),
              amount: const Money.pounds(1000),
              allocations: const [
                Allocation(saleId: 1042, amount: Money.pounds(300)),
                Allocation(saleId: 1057, amount: Money.pounds(700)),
              ],
            ),
            samplePayment(),
          ],
        ),
      );
      expect(statement.remaining, const Money.pounds(300));
    },
  );

  test(
    'debtors whose sales interleave in time stay one statement each',
    () async {
      final ahmed = await addCustomer('أحمد سعيد');
      final mohamed = await addCustomer('محمد فتحي');
      final a1 = await addSale(ahmed, DateTime(2026, 9, 1, 9), pounds: 100);
      final m1 = await addSale(mohamed, DateTime(2026, 9, 2, 9), pounds: 200);
      final a2 = await addSale(ahmed, DateTime(2026, 9, 3, 9), pounds: 300);
      final m2 = await addSale(mohamed, DateTime(2026, 9, 4, 9), pounds: 400);
      await pay(ahmed, DateTime(2026, 9, 5, 9), {a1: 50, a2: 50});
      await pay(mohamed, DateTime(2026, 9, 5, 10), {m1: 20, m2: 20});

      final debtors = await source.watchDebtors().first;

      expect(
        [
          for (final debtor in debtors)
            [
              debtor.customer.name,
              debtor.remaining,
              for (final invoice in debtor.open) invoice.id,
              for (final payment in debtor.payments) payment.amount,
            ],
        ],
        [
          [
            'محمد فتحي',
            const Money.pounds(560),
            m1,
            m2,
            const Money.pounds(40),
          ],
          [
            'أحمد سعيد',
            const Money.pounds(300),
            a1,
            a2,
            const Money.pounds(100),
          ],
        ],
      );
    },
  );

  test('two debt sales saved in the same second list by id', () async {
    final id = await addCustomer('محمود حسن');
    final at = DateTime(2026, 9, 1, 9);
    await addSale(id, at, id: 2001);
    await addSale(id, at, id: 2000);
    await addSale(id, at, id: 2003);
    await addSale(id, at, id: 2002);
    await pay(id, at, {2002: 500, 2003: 500});

    final statement = await source.watchStatement(id).first;

    expect([for (final invoice in statement.open) invoice.id], [2000, 2001]);
    expect([for (final invoice in statement.paidOff) invoice.id], [2003, 2002]);
  });

  test(
    'a cash-only customer has an empty statement; an unknown id is an error',
    () async {
      final karim = await addCustomer('كريم');
      await addSale(karim, DateTime(2026, 9, 1, 9), isDebt: false);

      expect(
        await source.watchStatement(karim).first,
        sampleStatement(
          customer: sampleCustomer(id: karim, name: 'كريم'),
          open: const [],
          payments: const [],
        ),
      );
      expect(source.watchStatement(karim + 1), emitsError(isA<StateError>()));
    },
  );

  test('both streams follow new sales and payments', () async {
    await addAhmed();
    final debtors = StreamIterator(source.watchDebtors());
    final statement = StreamIterator(source.watchStatement(12));
    addTearDown(debtors.cancel);
    addTearDown(statement.cancel);

    expect(await debtors.moveNext(), isTrue);
    expect(await statement.moveNext(), isTrue);
    expect(statement.current.remaining, const Money.pounds(1300));

    final sale = await addSale(12, DateTime(2026, 9, 25, 9), pounds: 200);

    expect(await debtors.moveNext(), isTrue);
    expect(await statement.moveNext(), isTrue);
    expect(debtors.current.single.remaining, const Money.pounds(1500));
    expect(statement.current.open.last.id, sale);

    await pay(12, DateTime(2026, 9, 25, 10), {1042: 300});

    expect(await debtors.moveNext(), isTrue);
    expect(await statement.moveNext(), isTrue);
    expect(debtors.current.single.remaining, const Money.pounds(1200));
    expect(statement.current.paidOff.single.id, 1042);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/debts/data/debts_local_data_source_test.dart`
Expected: the test does not compile: "Error when reading 'lib/features/debts/data/debts_local_data_source.dart': No
such file or directory" and "'DebtsLocalDataSource' isn't a type".

- [ ] **Step 3: Implement** — `lib/features/debts/data/debts_local_data_source.dart`

```dart
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../sales/model/customer.dart';
import '../model/allocation.dart';
import '../model/debt_invoice.dart';
import '../model/payment.dart';
import '../model/statement.dart';

class DebtsLocalDataSource {
  final AppDatabase db;

  const DebtsLocalDataSource({required this.db});

  Stream<List<Statement>> watchDebtors() {
    return _ledger().watch().map(
      (rows) => [
        for (final statement in _fold(rows))
          if (statement.remaining.piasters > 0) statement,
      ]..sort(_byDebtThenName),
    );
  }

  Stream<Statement> watchStatement(int customerId) {
    return _ledgerOf(customerId).watch().map((rows) => _fold(rows).single);
  }

  JoinedSelectStatement _ledger() {
    final customers = db.customers;
    final sales = db.sales;
    final allocations = db.paymentAllocations;
    final payments = db.payments;
    return db.select(customers).join([
      leftOuterJoin(
        sales,
        sales.customerId.equalsExp(customers.id) & sales.isDebt.equals(true),
      ),
      leftOuterJoin(allocations, allocations.saleId.equalsExp(sales.id)),
      leftOuterJoin(payments, payments.id.equalsExp(allocations.paymentId)),
    ])..orderBy([
      OrderingTerm.asc(sales.createdAt),
      OrderingTerm.asc(sales.id),
      OrderingTerm.asc(allocations.id),
    ]);
  }

  JoinedSelectStatement _ledgerOf(int customerId) =>
      _ledger()..where(db.customers.id.equals(customerId));

  List<Statement> _fold(List<TypedResult> rows) {
    final ledgers = <int, _Ledger>{};
    for (final row in rows) {
      final customer = row.readTable(db.customers);
      final ledger = ledgers.putIfAbsent(
        customer.id,
        () => _Ledger(
          Customer(id: customer.id, name: customer.name, phone: customer.phone),
        ),
      );
      final sale = row.readTableOrNull(db.sales);
      if (sale == null) continue;
      ledger.sales[sale.id] = sale;
      final allocation = row.readTableOrNull(db.paymentAllocations);
      final payment = row.readTableOrNull(db.payments);
      if (allocation == null || payment == null) continue;
      ledger.add(sale.id, Money(allocation.amount), payment);
    }
    return [for (final ledger in ledgers.values) ledger.statement()];
  }
}

class _Ledger {
  final Customer customer;
  final sales = <int, SaleRow>{};
  final paid = <int, Money>{};
  final latest = <int, ({Money amount, PaymentRow payment})>{};
  final payments = <int, PaymentRow>{};
  final splits = <int, List<Allocation>>{};

  _Ledger(this.customer);

  void add(int saleId, Money amount, PaymentRow payment) {
    paid.update(saleId, (sum) => sum + amount, ifAbsent: () => amount);
    final current = latest[saleId];
    if (current == null || _byTime(payment, current.payment) > 0) {
      latest[saleId] = (amount: amount, payment: payment);
    }
    payments[payment.id] = payment;
    splits
        .putIfAbsent(payment.id, () => [])
        .add(Allocation(saleId: saleId, amount: amount));
  }

  Statement statement() {
    final invoices = sales.values.map(_invoice).toList();
    final history = payments.values.toList()..sort((a, b) => _byTime(b, a));
    return Statement(
      customer: customer,
      open: [
        for (final invoice in invoices)
          if (invoice.remaining.piasters > 0) invoice,
      ],
      paidOff: [
        for (final invoice in invoices.reversed)
          if (invoice.remaining.piasters <= 0) invoice,
      ],
      payments: [
        for (final payment in history)
          Payment(
            id: payment.id,
            createdAt: payment.createdAt,
            amount: Money(payment.amount),
            allocations: splits[payment.id]!,
          ),
      ],
    );
  }

  DebtInvoice _invoice(SaleRow sale) {
    final last = latest[sale.id];
    return DebtInvoice(
      id: sale.id,
      createdAt: sale.createdAt,
      plate: sale.plate!,
      total: Money(sale.total),
      paid: paid[sale.id] ?? Money.zero,
      latest: last == null
          ? null
          : (amount: last.amount, paidAt: last.payment.createdAt),
    );
  }
}

int _byTime(PaymentRow a, PaymentRow b) {
  final byTime = a.createdAt.compareTo(b.createdAt);
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}

int _byDebtThenName(Statement a, Statement b) {
  final byDebt = b.remaining.compareTo(a.remaining);
  return byDebt != 0 ? byDebt : a.customer.name.compareTo(b.customer.name);
}
```

`_Ledger` is private to this file and mutable only while one fold runs. The models it builds are the immutable
`Equatable` ones from Task 2. `sale.plate!` holds because the `sales` CHECK makes a آجل sale's plate non-null, and only
آجل sales join.

- [ ] **Step 4: Run it to see it pass**

Run: `flutter test test/features/debts/data/debts_local_data_source_test.dart`
Expected: `+9: All tests passed!`

- [ ] **Step 5: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!`

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/debts/data/debts_local_data_source.dart test/features/debts/data/debts_local_data_source_test.dart
git add lib/features/debts/data/debts_local_data_source.dart test/features/debts/data/debts_local_data_source_test.dart
git commit -m "Read the debts ledger: debtors and a customer's statement" -m "One join of customers, their debt sales, those sales' allocations and the payments behind them is folded in Dart, grouped by customer id and payment id. watchDebtors keeps the customers who owe, by debt then name; watchStatement splits one customer's open invoices from the paid-off ones and lists their payments newest first. An unknown customer errors inside the stream, which stays open." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 4: `addCollection`, `DebtsRepository` and DI

**Files:**
- Create: `lib/features/debts/data/debts_repository.dart`, `lib/features/debts/debts_di.dart`
- Modify: `lib/features/debts/data/debts_local_data_source.dart`, `lib/core/di/dependency_injection.dart`,
  `test/support/debts.dart`
- Test: `test/features/debts/data/debts_local_data_source_test.dart` (extend),
  `test/features/debts/data/debts_repository_test.dart` (new), `test/features/debts/debts_di_test.dart` (new)

**Interfaces:**
- Consumes: Task 3's `DebtsLocalDataSource` (`db`, `watchDebtors`, `watchStatement`, `_ledgerOf`, `_fold`) and its
  test helpers `addCustomer`, `addSale`, `pay` and `addAhmed`; Task 2's `allocate(Money amount, List<DebtInvoice> open)`,
  which throws `ArgumentError` when `amount` is not above 0 or is above the sum of the remainings; Task 2's
  `Allocation` and `sampleStatement()`; `guard` and `guardStream` (`lib/core/utils/guard.dart`); `Failure.fromException`
  (`SqliteException` → `DatabaseFailure`, anything else → `UnknownFailure`); `initTestDependencies()`.
- Produces:
  - `Future<List<int>> DebtsLocalDataSource.addCollection(int customerId, Money amount)`.
  - `class DebtsRepository` with `final DebtsLocalDataSource local;` and `const DebtsRepository({required this.local})`:
    `Stream<Either<Failure, List<Statement>>> watchDebtors()`,
    `Stream<Either<Failure, Statement>> watchStatement(int customerId)` and
    `Future<Either<Failure, List<int>>> addCollection(int customerId, Money amount)`.
  - `void initDebts()` in `lib/features/debts/debts_di.dart`, which registers the data source and the repository with
    `registerLazySingleton`. `initializeDependencies()` calls it after `initSales()`. Tasks 7, 9 and 10 each add one
    `registerFactory` line before its closing brace.
  - `class MockDebtsRepository extends Mock implements DebtsRepository {}` in `test/support/debts.dart`.

How it writes (spec "Debts data", D4, D10):
- `addCollection` runs in one `db.transaction`:
  1. It re-reads the customer's ledger with `_ledgerOf(customerId).get()` and folds it. `allocate` then runs over the
     open invoices exactly as they stand inside the transaction, the same function 07b's preview runs.
  2. It inserts one `payments` row (`source: 'collection'`, `createdAt: DateTime.now()`).
  3. It inserts one `payment_allocations` row per allocation, oldest invoice first.
  4. It returns the ids whose allocation equals their remaining. By rule 3 they are a prefix of `open`, so they come
     oldest first.
- What it throws:
  - An amount that is not above 0, or is above the remaining, gets `ArgumentError` from `allocate`, before any
    insert.
  - An unknown customer gets `StateError` from `.single`.
  - A failed SQLite statement throws `SqliteException`.

  Drift's `transaction` catches any thrown object, rolls back and rethrows it unwrapped (drift-2.35.1
  `connection_user.dart`, `transaction`: `catch (e, s) { await transactionExecutor.rollbackAfterException(e, s);
  rethrow; }`). Tests run `NativeDatabase` in the test isolate, so the trigger's `RAISE(ABORT, 'forced')` reaches the
  test as `SqliteException` from `package:sqlite3/common.dart`, as in sales' `a failed save leaves nothing behind`. On a
  phone, `drift_flutter` runs SQLite on a background isolate, where it arrives as `DriftRemoteException`
  (CLAUDE.md). `guard` gives `UnknownFailure` there, which shows the same "try again" message.
- The rollback test's trigger fires `BEFORE INSERT ON payment_allocations`. So the `payments` row is already written
  when the first allocation aborts, and two empty tables afterwards prove the rollback. The fixture has only unpaid
  sales, so both tables start empty. Running the body outside `db.transaction` fails exactly this test.
- The repository has one `guard` or `guardStream` call per method, as `SalesRepository` does. `guardStream`'s
  `handleError` emits a `Left` and keeps the stream open. An unknown id's `StateError` becomes `Left(UnknownFailure)`,
  and a later emission still arrives. `allocate`'s `ArgumentError` also becomes `UnknownFailure`, because `guard()`
  catches everything (the CLAUDE.md known issue). Task 10's Cubit validates the amount before it calls the repository.
- `Money` has value equality, so `when(() => source.addCollection(12, amount))` matches without a
  `registerFallbackValue`. `Right` compares its value with `==`, and a `List` compares by identity, so the success case
  returns and expects the same list instance.

- [ ] **Step 1: Write the failing tests**

`test/features/debts/data/debts_local_data_source_test.dart`: replace

```dart
import 'package:oil/features/debts/model/allocation.dart';
```

with

```dart
import 'package:oil/features/debts/model/allocation.dart';
import 'package:sqlite3/common.dart' show SqliteException;
```

and append five tests at the end of `main()`. Replace

```dart
    expect(debtors.current.single.remaining, const Money.pounds(1200));
    expect(statement.current.paidOff.single.id, 1042);
  });
}
```

with

```dart
    expect(debtors.current.single.remaining, const Money.pounds(1200));
    expect(statement.current.paidOff.single.id, 1042);
  });

  test(
    'a collection writes one payment, spreads it oldest first and returns the invoices it closed',
    () async {
      await addAhmed();

      final closed = await source.addCollection(12, const Money.pounds(1000));

      expect(closed, [1042]);
      final payment = (await db.select(db.payments).get()).last;
      expect(
        (payment.customerId, payment.amount, payment.source),
        (12, 100000, 'collection'),
      );
      expect(
        DateTime.now().difference(payment.createdAt),
        lessThan(const Duration(minutes: 1)),
      );
      expect(
        [
          for (final row in await db.select(db.paymentAllocations).get())
            (row.paymentId, row.saleId, row.amount),
        ],
        [
          (7, 1042, 20000),
          (payment.id, 1042, 30000),
          (payment.id, 1057, 70000),
        ],
      );
    },
  );

  test('two sales saved in the same second are paid by id', () async {
    final id = await addCustomer('محمود حسن');
    final at = DateTime(2026, 9, 1, 9);
    await addSale(id, at, id: 2001);
    await addSale(id, at, id: 2000);

    expect(await source.addCollection(id, const Money.pounds(600)), [2000]);
    expect(
      [
        for (final row in await db.select(db.paymentAllocations).get())
          (row.saleId, row.amount),
      ],
      [(2000, 50000), (2001, 10000)],
    );
  });

  test(
    'paying the whole remaining closes every invoice and drops the debtor live',
    () async {
      await addAhmed();
      final debtors = StreamIterator(source.watchDebtors());
      final statement = StreamIterator(source.watchStatement(12));
      addTearDown(debtors.cancel);
      addTearDown(statement.cancel);
      expect(await debtors.moveNext(), isTrue);
      expect(debtors.current.single.customer.id, 12);
      expect(await statement.moveNext(), isTrue);

      final closed = await source.addCollection(12, const Money.pounds(1300));

      expect(closed, [1042, 1057]);
      expect(await debtors.moveNext(), isTrue);
      expect(debtors.current, isEmpty);
      expect(await statement.moveNext(), isTrue);
      expect(statement.current.remaining, Money.zero);
      expect(statement.current.open, isEmpty);
      expect(
        [for (final invoice in statement.current.paidOff) invoice.id],
        [1057, 1042],
      );
      expect(statement.current.payments.first.allocations, const [
        Allocation(saleId: 1042, amount: Money.pounds(300)),
        Allocation(saleId: 1057, amount: Money.pounds(1000)),
      ]);
    },
  );

  test('more than the remaining throws and writes nothing', () async {
    await addAhmed();

    await expectLater(
      source.addCollection(12, const Money.pounds(1301)),
      throwsArgumentError,
    );

    expect((await db.select(db.payments).getSingle()).id, 7);
    expect((await db.select(db.paymentAllocations).getSingle()).paymentId, 7);
  });

  test('a failed allocation rolls the payment back', () async {
    final id = await addCustomer('محمود حسن');
    await addSale(id, DateTime(2026, 9, 1, 9));
    await addSale(id, DateTime(2026, 9, 2, 9));
    await db.customStatement(
      'CREATE TEMP TRIGGER fail_allocation BEFORE INSERT ON payment_allocations '
      "BEGIN SELECT RAISE(ABORT, 'forced'); END",
    );

    await expectLater(
      source.addCollection(id, const Money.pounds(700)),
      throwsA(isA<SqliteException>()),
    );

    expect(await db.select(db.payments).get(), isEmpty);
    expect(await db.select(db.paymentAllocations).get(), isEmpty);
  });
}
```

`test/features/debts/data/debts_repository_test.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/debts.dart';

class _MockSource extends Mock implements DebtsLocalDataSource {}

final _sqlite = SqliteException(
  extendedResultCode: 787,
  message: 'FOREIGN KEY constraint failed',
);

Matcher _failed<T, F extends Failure>() => isA<Left<Failure, T>>().having(
  (left) => left.fold((failure) => failure, (_) => null),
  'failure',
  isA<F>(),
);

void main() {
  late _MockSource source;
  late DebtsRepository repository;

  setUp(() {
    source = _MockSource();
    repository = DebtsRepository(local: source);
  });

  test(
    'watchDebtors passes debtors, turns errors into Lefts and stays open',
    () {
      final debtors = [sampleStatement()];
      final rows = StreamController<List<Statement>>();
      when(() => source.watchDebtors()).thenAnswer((_) => rows.stream);
      final guarded = repository.watchDebtors();
      rows
        ..add(debtors)
        ..addError(_sqlite)
        ..add(debtors)
        ..close();

      expect(
        guarded,
        emitsInOrder([
          Right<Failure, List<Statement>>(debtors),
          _failed<List<Statement>, DatabaseFailure>(),
          Right<Failure, List<Statement>>(debtors),
          emitsDone,
        ]),
      );
    },
  );

  test(
    'watchStatement turns an unknown id into an UnknownFailure and stays open',
    () {
      final statement = sampleStatement();
      final rows = StreamController<Statement>();
      when(() => source.watchStatement(12)).thenAnswer((_) => rows.stream);
      final guarded = repository.watchStatement(12);
      rows
        ..addError(StateError('No element'))
        ..add(statement)
        ..close();

      expect(
        guarded,
        emitsInOrder([
          _failed<Statement, UnknownFailure>(),
          Right<Failure, Statement>(statement),
          emitsDone,
        ]),
      );
    },
  );

  test('addCollection returns the closed ids or a failure', () async {
    const amount = Money.pounds(1000);
    final closed = [1042];
    when(
      () => source.addCollection(12, amount),
    ).thenAnswer((_) async => closed);

    expect(
      await repository.addCollection(12, amount),
      Right<Failure, List<int>>(closed),
    );

    when(() => source.addCollection(12, amount)).thenThrow(_sqlite);

    expect(
      await repository.addCollection(12, amount),
      _failed<List<int>, DatabaseFailure>(),
    );

    when(() => source.addCollection(12, amount)).thenThrow(ArgumentError());

    expect(
      await repository.addCollection(12, amount),
      _failed<List<int>, UnknownFailure>(),
    );
  });
}
```

`test/features/debts/debts_di_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
import 'package:oil/features/debts/data/debts_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one debts repository and data source share the app database', () {
    expect(sl<DebtsRepository>(), same(sl<DebtsRepository>()));
    expect(sl<DebtsRepository>().local, same(sl<DebtsLocalDataSource>()));
    expect(sl<DebtsLocalDataSource>().db, same(sl<AppDatabase>()));
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/debts/data test/features/debts/debts_di_test.dart`
Expected: none of the three files compiles. The data-source test reports "The method 'addCollection' isn't defined
for the type 'DebtsLocalDataSource'". The repository and DI tests report "Error when reading
'lib/features/debts/data/debts_repository.dart': No such file or directory".

- [ ] **Step 3: Implement `addCollection`**

`lib/features/debts/data/debts_local_data_source.dart`: replace

```dart
  Stream<Statement> watchStatement(int customerId) {
    return _ledgerOf(customerId).watch().map((rows) => _fold(rows).single);
  }
```

with

```dart
  Stream<Statement> watchStatement(int customerId) {
    return _ledgerOf(customerId).watch().map((rows) => _fold(rows).single);
  }

  Future<List<int>> addCollection(int customerId, Money amount) {
    return db.transaction(() async {
      final open = _fold(await _ledgerOf(customerId).get()).single.open;
      final allocations = allocate(amount, open);
      final paymentId = await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              customerId: customerId,
              amount: amount.piasters,
              createdAt: DateTime.now(),
              source: 'collection',
            ),
          );
      for (final allocation in allocations) {
        await db
            .into(db.paymentAllocations)
            .insert(
              PaymentAllocationsCompanion.insert(
                paymentId: paymentId,
                saleId: allocation.saleId,
                amount: allocation.amount.piasters,
              ),
            );
      }
      return [
        for (final (index, allocation) in allocations.indexed)
          if (allocation.amount == open[index].remaining) allocation.saleId,
      ];
    });
  }
```

- [ ] **Step 4: Add the repository and register both**

`lib/features/debts/data/debts_repository.dart`:

```dart
import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../../../core/utils/money.dart';
import '../model/statement.dart';
import 'debts_local_data_source.dart';

class DebtsRepository {
  final DebtsLocalDataSource local;

  const DebtsRepository({required this.local});

  Stream<Either<Failure, List<Statement>>> watchDebtors() =>
      guardStream(local.watchDebtors);

  Stream<Either<Failure, Statement>> watchStatement(int customerId) =>
      guardStream(() => local.watchStatement(customerId));

  Future<Either<Failure, List<int>>> addCollection(
    int customerId,
    Money amount,
  ) => guard(() => local.addCollection(customerId, amount));
}
```

`lib/features/debts/debts_di.dart`:

```dart
import '../../core/di/dependency_injection.dart';
import 'data/debts_local_data_source.dart';
import 'data/debts_repository.dart';

void initDebts() {
  sl.registerLazySingleton(() => DebtsLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => DebtsRepository(local: sl()));
}
```

`lib/core/di/dependency_injection.dart`: replace

```dart
import '../../features/products/products_di.dart';
```

with

```dart
import '../../features/debts/debts_di.dart';
import '../../features/products/products_di.dart';
```

and replace

```dart
  initProducts();
  initSales();
}
```

with

```dart
  initProducts();
  initSales();
  initDebts();
}
```

`test/support/debts.dart`: replace

```dart
import 'package:oil/core/utils/money.dart';
```

with

```dart
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
```

replace

```dart
import 'package:oil/features/debts/model/allocation.dart';
```

with

```dart
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/allocation.dart';
```

and replace

```dart
final sampleToday = DateTime(2026, 9, 25);
```

with

```dart
final sampleToday = DateTime(2026, 9, 25);

class MockDebtsRepository extends Mock implements DebtsRepository {}
```

Tasks 7, 9, 10 and 11 stub `MockDebtsRepository`. No test in this task uses it.

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/debts/data test/features/debts/debts_di_test.dart`
Expected: `+18: All tests passed!` (14 in the data source, 3 in the repository, 1 for DI).

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!` Every test that mounts the app now runs `initDebts()` through `initTestDependencies()`.

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/debts/data lib/features/debts/debts_di.dart lib/core/di/dependency_injection.dart test/support/debts.dart test/features/debts/data test/features/debts/debts_di_test.dart
git add lib/features/debts/data lib/features/debts/debts_di.dart lib/core/di/dependency_injection.dart test/support/debts.dart test/features/debts/data test/features/debts/debts_di_test.dart
git commit -m "Record a collection and add the debts repository" -m "addCollection re-reads the customer's open invoices inside one transaction, spreads the amount oldest first with allocate, writes one collection payment and its allocations, and returns the invoices it closed. A failed write rolls the payment back. DebtsRepository guards the two streams and the write; initDebts registers both as lazy singletons." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 5: Debts strings and `debt_text.dart`

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`; the generated `lib/l10n/gen/` is committed)
- Modify: `lib/features/sales/view/widgets/expense_sheet.dart`
- Create: `lib/features/debts/view/widgets/debt_text.dart`
- Test: `test/features/debts/view/widgets/debt_text_test.dart` (new)

**Interfaces:**
- Consumes: from Task 1, `AppFormat.dayMonthYear(DateTime value, String languageCode)`, `relativeDay(AppLocalizations l10n, String languageCode, DateTime day, {required DateTime today})` in `lib/core/presentation/utils/relative_day.dart`, and the ARB files as Task 1 leaves them (`fieldAboveRemaining` is the last entry of both); from Task 2, `DebtInvoice` (`id`, `createdAt`, `plate`, `remaining`, `latest`), `LatestAllocation`, `Allocation` (`saleId`, `amount`), `Payment` (`createdAt`, `amount`, `allocations`), `Statement` (`customer`, `open`, `remaining`, `lastPaymentAt`) and, in `test/support/debts.dart`, `sampleStatement`, `sampleDebtInvoice`, `samplePayment` and `sampleToday`; sales' `sampleCustomer`; `AppFormat.money`, `AppFormat.isolate`; the existing keys `invoiceCount`, `dayToday` and `dayYesterday`.
- Produces:
  - 37 keys, the spec's "Strings" table less `fieldAboveRemaining` (Task 1), in the table's order. Getters:
    `debtsTotal`, `debtsCustomers`, `debtsSearchHint`, `debtsOrder`, `debtsEmpty`, `noPhone`, `statementTitle`,
    `callCustomer`, `statementOwes`, `recordPayment`, `allocationRule`, `openInvoicesHeader`, `invoiceRemaining`,
    `invoiceNoPayments`, `paidOffHeader`, `paymentsHeader`, `saleBadgePaidOff`, `allocationHeader`,
    `allocationCloses`, `owesAfterPayment`, `confirmPayment`. Methods: `debtorSubtitle(String phone, String invoices)`,
    `openInvoiceCount(int count)`, `lastPayment(String day)`, `plateLabel(String plate)`,
    `invoiceLatestPayment(String amount, String day)`, `paidOffSubtitle(String date, String plate)`,
    `paymentTitle(String amount, String day)`, `paymentAllocation(String amount, int number)`,
    `paymentSingleAllocation(int number)`, `recordPaymentSubtitle(String name, String amount)`,
    `payAll(String amount)`, `allocationSubtitle(String day, String amount)`, `allocationLeft(String amount)`,
    `collectionSaved(String amount)`, `collectionSavedClosedOne(String amount, int number)`,
    `collectionSavedClosedMany(String amount, int count)`. After this task `collectionSavedClosedMany` is the last
    entry of both ARB files; no later task edits them.
  - `expenseAmount` is renamed `amount` (`l10n.amount`, «المبلغ», "Amount"); 07b's field (Task 11) reads it.
  - The `@` descriptions of `invoiceTitle`, `invoicePaid`, `amount`, `dayToday` and `dayYesterday` become generic.
  - `lib/features/debts/view/widgets/debt_text.dart`:
    - `extension StatementText on Statement`: `String debtorSubtitle(AppLocalizations l10n)`,
      `String? lastPaymentText(AppLocalizations l10n, String languageCode, DateTime today)`,
      `String recordSubtitle(AppLocalizations l10n)`;
    - `extension DebtInvoiceText on DebtInvoice`: `String footer(AppLocalizations l10n, String languageCode, DateTime today)`,
      `String paidOffSubtitle(AppLocalizations l10n, String languageCode)`,
      `String allocationSubtitle(AppLocalizations l10n, String languageCode, DateTime today)`;
    - `extension PaymentText on Payment`: `String title(AppLocalizations l10n, String languageCode, DateTime today)`,
      `String allocationsLine(AppLocalizations l10n)`;
    - `String collectionMessage(AppLocalizations l10n, Money amount, List<int> closed)`.

What the strings carry:
- Every amount arrives through `AppFormat.money`; every name, phone and plate inside a sentence arrives through
  `AppFormat.isolate` (U+2068 … U+2069), so the tests write those marks as `\u2068` and `\u2069` escapes, as
  `product_text_test.dart` does. A screen that shows one of these strings finds it by the same text.
- `{number}` is an `int` with no `format`, so gen-l10n interpolates it with `toString()`: «على 10042», never
  «10,042», as `invoiceTitle` already prints «فاتورة 1065». No string puts «#» before a number.
- `paidOffSubtitle`'s `{plate}` receives `plateLabel(isolated plate)` («لوحة س ب ع 2190»), as `debtorSubtitle`'s
  `{invoices}` receives `invoiceCount`. 07c's card badge (Task 12) composes the same
  `l10n.plateLabel(AppFormat.isolate(invoice.plate))` itself; a one-placeholder string with a formatted value is
  composed in the view, as `l10n.saleLineDiscount(AppFormat.money(…))` is, and so are `payAll`, `allocationLeft`
  and `openInvoiceCount` (Tasks 11 and 12). `debt_text.dart` holds what joins two pieces or chooses between
  strings.
- Every day goes through `relativeDay`, except the paid-off row's sale date, which is `AppFormat.dayMonthYear`
  (spec D7). Both build a `DateFormat` per call, so the test calls `initializeDateFormatting()` in `setUpAll`.
- `collectionMessage` picks the sentence by how many invoices the payment closed (spec D9): none →
  `collectionSaved`, one → `collectionSavedClosedOne` with its number, two or more →
  `collectionSavedClosedMany` with the count. Its `=0` and `=1` branches are unreachable but kept: every count
  carries all six Arabic categories.
- `collectionSavedClosedMany` embeds its plural after plain text. `flutter gen-l10n` on Flutter 3.44.6 generates
  it cleanly, as one `Intl.pluralLogic` spliced into the sentence:

  ```dart
  String collectionSavedClosedMany(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة اتقفلت',
      many: '$count فاتورة اتقفلت',
      few: '$count فواتير اتقفلت',
      two: 'فاتورتين اتقفلوا',
      one: 'فاتورة واحدة اتقفلت',
      zero: '0 فاتورة اتقفلت',
    );
    return 'اتسجلت دفعة $amount ج.م · $_temp0';
  }
  ```

- A key named `amount` beside placeholders named `amount` is safe: inside a generated method the parameter shadows
  the getter, as the `brand` and `grade` keys already sit beside `productIdentity`'s `{brand}` and `{grade}`.

- [ ] **Step 1: Add the strings**

`lib/l10n/arb/app_ar.arb`: rename `expenseAmount` in place. Replace

```json
  "expenseAmount": "المبلغ",
  "@expenseAmount": { "description": "Amount field of an expense" },
```

with

```json
  "amount": "المبلغ",
  "@amount": { "description": "Label of a field that takes an amount of money" },
```

Make the reused keys' descriptions generic. Replace

```json
  "@dayToday": { "description": "Day navigator title for today" },
  "dayYesterday": "امبارح",
  "@dayYesterday": { "description": "Day navigator title for yesterday" },
```

with

```json
  "@dayToday": { "description": "Today, written in place of its date" },
  "dayYesterday": "امبارح",
  "@dayYesterday": { "description": "Yesterday, written in place of its date" },
```

replace

```json
  "@invoiceTitle": {
    "description": "Title of the invoice screen: the invoice number, without #",
    "placeholders": { "number": { "type": "int" } }
  },
```

with

```json
  "@invoiceTitle": {
    "description": "An invoice by its number, without #",
    "placeholders": { "number": { "type": "int" } }
  },
```

and replace

```json
  "@invoicePaid": { "description": "What a deferred invoice has paid so far, on the printed invoice" },
```

with

```json
  "@invoicePaid": { "description": "What a deferred invoice has paid so far" },
```

Then append the debts keys after Task 1's last entry. Replace

```json
  "fieldAboveRemaining": "أكبر من المتبقي عليه",
  "@fieldAboveRemaining": { "description": "Field error when a payment is more than the customer owes" }
}
```

with

```json
  "fieldAboveRemaining": "أكبر من المتبقي عليه",
  "@fieldAboveRemaining": { "description": "Field error when a payment is more than the customer owes" },
  "debtsTotal": "إجمالي الديون",
  "@debtsTotal": { "description": "Debts tab summary: what all the debtors owe together" },
  "debtsCustomers": "عدد العملاء",
  "@debtsCustomers": { "description": "Debts tab summary: how many customers owe" },
  "debtsSearchHint": "ابحث بالاسم أو التليفون أو اللوحة",
  "@debtsSearchHint": { "description": "Search field hint on the debts tab" },
  "debtsOrder": "مرتبين من الأعلى مديونية",
  "@debtsOrder": { "description": "Note over the debtors list: the largest debt comes first" },
  "debtsEmpty": "مفيش ديون",
  "@debtsEmpty": { "description": "Debts tab when no customer owes anything" },
  "debtorSubtitle": "{phone} · {invoices}",
  "@debtorSubtitle": {
    "description": "Under a debtor's name: the phone and how many invoices are open",
    "placeholders": { "phone": { "type": "String", "example": "01122334455" }, "invoices": { "type": "String", "example": "فاتورة واحدة" } }
  },
  "noPhone": "بدون تليفون",
  "@noPhone": { "description": "Badge on a debtor saved without a phone" },
  "statementTitle": "كشف حساب",
  "@statementTitle": { "description": "Title of the customer statement until the customer's name loads" },
  "callCustomer": "اتصال",
  "@callCustomer": { "description": "Tooltip of the statement's button that dials the customer" },
  "statementOwes": "المتبقي عليه",
  "@statementOwes": { "description": "Statement summary: what the customer still owes" },
  "openInvoiceCount": "{count, plural, =0{مفيش فواتير مفتوحة} =1{فاتورة واحدة مفتوحة} =2{فاتورتين مفتوحتين} few{{count} فواتير مفتوحة} many{{count} فاتورة مفتوحة} other{{count} فاتورة مفتوحة}}",
  "@openInvoiceCount": {
    "description": "Statement summary: how many of the customer's invoices are still open",
    "placeholders": { "count": { "type": "int" } }
  },
  "lastPayment": "آخر دفعة {day}",
  "@lastPayment": {
    "description": "Statement summary: the day of the customer's latest payment",
    "placeholders": { "day": { "type": "String", "example": "15 سبتمبر" } }
  },
  "recordPayment": "تسجيل دفعة",
  "@recordPayment": { "description": "Statement button that opens the payment sheet, and the sheet's title" },
  "allocationRule": "الدفعة بتتوزع تلقائي على الفواتير من الأقدم للأحدث",
  "@allocationRule": { "description": "Caption under the record-payment button: a payment goes to the oldest open invoice first" },
  "openInvoicesHeader": "الفواتير المفتوحة",
  "@openInvoicesHeader": { "description": "Statement section header over the invoices still owed" },
  "plateLabel": "لوحة {plate}",
  "@plateLabel": {
    "description": "A deferred invoice's car plate",
    "placeholders": { "plate": { "type": "String", "example": "س ب ع 2190" } }
  },
  "invoiceRemaining": "المتبقي",
  "@invoiceRemaining": { "description": "Statement card tile: what the invoice still owes" },
  "invoiceLatestPayment": "دفعة {amount} ج.م · {day}",
  "@invoiceLatestPayment": {
    "description": "Foot of a statement card: the invoice's latest payment and its day",
    "placeholders": { "amount": { "type": "String", "example": "200" }, "day": { "type": "String", "example": "15 سبتمبر" } }
  },
  "invoiceNoPayments": "لسه مفيش دفعات",
  "@invoiceNoPayments": { "description": "Foot of a statement card when nothing is paid on the invoice yet" },
  "paidOffHeader": "فواتير خالصة",
  "@paidOffHeader": { "description": "Statement section header over the paid-off invoices" },
  "paidOffSubtitle": "{date} · {plate}",
  "@paidOffSubtitle": {
    "description": "Under a paid-off invoice: its date and its plate",
    "placeholders": { "date": { "type": "String", "example": "12 سبتمبر 2026" }, "plate": { "type": "String", "example": "لوحة س ب ع 2190" } }
  },
  "paymentsHeader": "سجل الدفعات",
  "@paymentsHeader": { "description": "Statement section header over the payment history" },
  "paymentTitle": "{amount} ج.م · {day}",
  "@paymentTitle": {
    "description": "A payment in the history: its amount and its day",
    "placeholders": { "amount": { "type": "String", "example": "1,000" }, "day": { "type": "String", "example": "النهارده" } }
  },
  "paymentAllocation": "{amount} على {number}",
  "@paymentAllocation": {
    "description": "Part of a payment and the invoice it went to, without #",
    "placeholders": { "amount": { "type": "String", "example": "300" }, "number": { "type": "int" } }
  },
  "paymentSingleAllocation": "على {number}",
  "@paymentSingleAllocation": {
    "description": "Under a payment that went to one invoice: that invoice, without #",
    "placeholders": { "number": { "type": "int" } }
  },
  "saleBadgePaidOff": "خالصة",
  "@saleBadgePaidOff": { "description": "Badge on a deferred invoice that is paid off" },
  "recordPaymentSubtitle": "{name} · عليه {amount} ج.م",
  "@recordPaymentSubtitle": {
    "description": "Subtitle of the payment sheet: the customer and what they owe",
    "placeholders": { "name": { "type": "String", "example": "أحمد سعيد" }, "amount": { "type": "String", "example": "1,300" } }
  },
  "payAll": "كل المتبقي · {amount}",
  "@payAll": {
    "description": "Chip that fills in everything the customer owes",
    "placeholders": { "amount": { "type": "String", "example": "1,300" } }
  },
  "allocationHeader": "التوزيع · الأقدم الأول",
  "@allocationHeader": { "description": "Header of the payment sheet's preview of how the payment is split" },
  "allocationSubtitle": "{day} · متبقي {amount}",
  "@allocationSubtitle": {
    "description": "Under an invoice in the payment preview: its day and what it owes before the payment",
    "placeholders": { "day": { "type": "String", "example": "12 سبتمبر" }, "amount": { "type": "String", "example": "300" } }
  },
  "allocationCloses": "هتتقفل",
  "@allocationCloses": { "description": "Badge in the payment preview: the payment pays this invoice off" },
  "allocationLeft": "يفضل {amount} ج.م",
  "@allocationLeft": {
    "description": "Payment preview: what an invoice still owes after the payment",
    "placeholders": { "amount": { "type": "String", "example": "300" } }
  },
  "owesAfterPayment": "المتبقي عليه بعد الدفعة",
  "@owesAfterPayment": { "description": "Payment sheet: what the customer will owe once the payment is saved" },
  "confirmPayment": "تأكيد الدفعة",
  "@confirmPayment": { "description": "Saves the payment" },
  "collectionSaved": "اتسجلت دفعة {amount} ج.م",
  "@collectionSaved": {
    "description": "Snackbar after a payment that pays off no invoice",
    "placeholders": { "amount": { "type": "String", "example": "200" } }
  },
  "collectionSavedClosedOne": "اتسجلت دفعة {amount} ج.م · فاتورة {number} اتقفلت",
  "@collectionSavedClosedOne": {
    "description": "Snackbar after a payment that pays off one invoice, without #",
    "placeholders": { "amount": { "type": "String", "example": "300" }, "number": { "type": "int" } }
  },
  "collectionSavedClosedMany": "اتسجلت دفعة {amount} ج.م · {count, plural, =0{0 فاتورة اتقفلت} =1{فاتورة واحدة اتقفلت} =2{فاتورتين اتقفلوا} few{{count} فواتير اتقفلت} many{{count} فاتورة اتقفلت} other{{count} فاتورة اتقفلت}}",
  "@collectionSavedClosedMany": {
    "description": "Snackbar after a payment that pays off two or more invoices, with how many",
    "placeholders": { "amount": { "type": "String", "example": "1,300" }, "count": { "type": "int" } }
  }
}
```

`lib/l10n/arb/app_en.arb`: replace

```json
  "expenseAmount": "Amount",
```

with

```json
  "amount": "Amount",
```

and replace

```json
  "fieldAboveRemaining": "More than the customer owes"
}
```

with

```json
  "fieldAboveRemaining": "More than the customer owes",
  "debtsTotal": "Total owed",
  "debtsCustomers": "Customers",
  "debtsSearchHint": "Search by name, phone or plate",
  "debtsOrder": "Highest debt first",
  "debtsEmpty": "No debts",
  "debtorSubtitle": "{phone} · {invoices}",
  "noPhone": "No phone",
  "statementTitle": "Statement",
  "callCustomer": "Call",
  "statementOwes": "Owes",
  "openInvoiceCount": "{count, plural, =0{No open invoices} =1{1 open invoice} other{{count} open invoices}}",
  "lastPayment": "Last payment {day}",
  "recordPayment": "Record payment",
  "allocationRule": "A payment goes to the oldest invoices first",
  "openInvoicesHeader": "Open invoices",
  "plateLabel": "Plate {plate}",
  "invoiceRemaining": "Remaining",
  "invoiceLatestPayment": "Paid {amount} EGP · {day}",
  "invoiceNoPayments": "No payments yet",
  "paidOffHeader": "Paid-off invoices",
  "paidOffSubtitle": "{date} · {plate}",
  "paymentsHeader": "Payments",
  "paymentTitle": "{amount} EGP · {day}",
  "paymentAllocation": "{amount} to {number}",
  "paymentSingleAllocation": "To {number}",
  "saleBadgePaidOff": "Paid off",
  "recordPaymentSubtitle": "{name} · owes {amount} EGP",
  "payAll": "All of it · {amount}",
  "allocationHeader": "Allocation · oldest first",
  "allocationSubtitle": "{day} · {amount} left",
  "allocationCloses": "Closes",
  "allocationLeft": "{amount} EGP left",
  "owesAfterPayment": "Owes after this payment",
  "confirmPayment": "Confirm payment",
  "collectionSaved": "Payment of {amount} EGP recorded",
  "collectionSavedClosedOne": "Payment of {amount} EGP recorded · invoice {number} closed",
  "collectionSavedClosedMany": "Payment of {amount} EGP recorded · {count, plural, =1{1 invoice} other{{count} invoices}} closed"
}
```

Run: `flutter gen-l10n`
Expected: regenerates `lib/l10n/gen/app_localizations.dart`, `app_localizations_ar.dart` and
`app_localizations_en.dart` with the 37 keys and `amount` in place of `expenseAmount`; it prints only the usual
note that `l10n.yaml` supplies the options, and no warning.

- [ ] **Step 2: Rename the amount's one caller**

Run: `flutter analyze`
Expected: exactly one issue, `error • The getter 'expenseAmount' isn't defined for the type 'AppLocalizations'` at
`lib/features/sales/view/widgets/expense_sheet.dart:117:31` (`undefined_getter`).

`lib/features/sales/view/widgets/expense_sheet.dart`: replace

```dart
                CustomNumericInput(
                  label: l10n.expenseAmount,
```

with

```dart
                CustomNumericInput(
                  label: l10n.amount,
```

Run: `grep -rn expenseAmount lib test`
Expected: no output.

Run: `flutter test test/features/sales/view/widgets/expense_sheet_test.dart`
Expected: `+9: All tests passed!` The tests find the field by its label text («المبلغ», "Amount"), which the rename
keeps, so they change nothing. The gallery's «المبلغ» is sample text and stays.

- [ ] **Step 3: Write the failing test**

`test/features/debts/view/widgets/debt_text_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/view/widgets/debt_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/debts.dart';
import '../../../../support/sales.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  setUpAll(() async {
    await initializeDateFormatting();
  });

  group('StatementText', () {
    test('the debtor subtitle isolates the phone before the open count', () {
      final one = sampleStatement(open: [sampleDebtInvoice()]);

      expect(one.debtorSubtitle(ar), '\u206801012345678\u2069 · فاتورة واحدة');
      expect(one.debtorSubtitle(en), '\u206801012345678\u2069 · 1 invoice');
      expect(
        sampleStatement().debtorSubtitle(ar),
        '\u206801012345678\u2069 · فاتورتين',
      );
    });

    test('a debtor without a phone shows the count alone', () {
      final noPhone = sampleStatement(
        customer: sampleCustomer(id: 3, name: 'محمد فتحي'),
      );

      expect(noPhone.debtorSubtitle(ar), 'فاتورتين');
      expect(noPhone.debtorSubtitle(en), '2 invoices');
    });

    test(
      'the last payment reads its relative day, and is null without one',
      () {
        expect(
          sampleStatement().lastPaymentText(ar, 'ar', sampleToday),
          'آخر دفعة 15 سبتمبر',
        );
        expect(
          sampleStatement().lastPaymentText(en, 'en', sampleToday),
          'Last payment 15 September',
        );
        expect(
          sampleStatement(
            payments: [
              samplePayment(id: 9, createdAt: DateTime(2026, 9, 25, 9, 30)),
              samplePayment(),
            ],
          ).lastPaymentText(ar, 'ar', sampleToday),
          'آخر دفعة النهارده',
        );
        expect(
          sampleStatement(
            payments: [samplePayment(createdAt: DateTime(2026, 9, 24, 18))],
          ).lastPaymentText(en, 'en', sampleToday),
          'Last payment Yesterday',
        );
        expect(
          sampleStatement(payments: []).lastPaymentText(ar, 'ar', sampleToday),
          isNull,
        );
      },
    );

    test(
      'the payment sheet subtitle isolates the name before what is owed',
      () {
        expect(
          sampleStatement().recordSubtitle(ar),
          '\u2068أحمد سعيد\u2069 · عليه 1,300 ج.م',
        );
        expect(
          sampleStatement().recordSubtitle(en),
          '\u2068أحمد سعيد\u2069 · owes 1,300 EGP',
        );
      },
    );
  });

  group('DebtInvoiceText', () {
    test('the footer reads the latest payment, or that there is none', () {
      final paid = sampleStatement().open.first;

      expect(paid.footer(ar, 'ar', sampleToday), 'دفعة 200 ج.م · 15 سبتمبر');
      expect(paid.footer(en, 'en', sampleToday), 'Paid 200 EGP · 15 September');
      expect(
        sampleDebtInvoice(
          id: 1057,
          total: const Money.pounds(1000),
          paid: const Money.pounds(700),
          latest: (
            amount: const Money.pounds(700),
            paidAt: DateTime(2026, 9, 25, 12),
          ),
        ).footer(ar, 'ar', sampleToday),
        'دفعة 700 ج.م · النهارده',
      );
      expect(
        sampleDebtInvoice(paid: Money.zero).footer(ar, 'ar', sampleToday),
        'لسه مفيش دفعات',
      );
      expect(
        sampleDebtInvoice(paid: Money.zero).footer(en, 'en', sampleToday),
        'No payments yet',
      );
    });

    test('a paid-off row reads the full date and the isolated plate', () {
      final paidOff = sampleDebtInvoice(paid: const Money.pounds(500));

      expect(
        paidOff.paidOffSubtitle(ar, 'ar'),
        '12 سبتمبر 2026 · لوحة \u2068س ب ع 2190\u2069',
      );
      expect(
        paidOff.paidOffSubtitle(en, 'en'),
        '12 September 2026 · Plate \u2068س ب ع 2190\u2069',
      );
    });

    test('a preview row reads the sale day and what it owes before paying', () {
      final [older, newer] = sampleStatement().open;

      expect(
        older.allocationSubtitle(ar, 'ar', sampleToday),
        '12 سبتمبر · متبقي 300',
      );
      expect(
        older.allocationSubtitle(en, 'en', sampleToday),
        '12 September · 300 left',
      );
      expect(
        newer.allocationSubtitle(ar, 'ar', sampleToday),
        '20 سبتمبر · متبقي 1,000',
      );
      expect(
        sampleDebtInvoice(
          createdAt: DateTime(2026, 9, 24, 16),
        ).allocationSubtitle(ar, 'ar', sampleToday),
        'امبارح · متبقي 300',
      );
    });
  });

  group('PaymentText', () {
    final split = samplePayment(
      id: 8,
      createdAt: DateTime(2026, 9, 25, 12),
      amount: const Money.pounds(1000),
      allocations: const [
        Allocation(saleId: 1042, amount: Money.pounds(300)),
        Allocation(saleId: 1057, amount: Money.pounds(700)),
      ],
    );

    test('the title reads the amount and the relative day', () {
      expect(split.title(ar, 'ar', sampleToday), '1,000 ج.م · النهارده');
      expect(split.title(en, 'en', sampleToday), '1,000 EGP · Today');
      expect(
        samplePayment().title(ar, 'ar', sampleToday),
        '200 ج.م · 15 سبتمبر',
      );
    });

    test('a split lists every invoice it reached, without #', () {
      expect(split.allocationsLine(ar), '300 على 1042 · 700 على 1057');
      expect(split.allocationsLine(en), '300 to 1042 · 700 to 1057');
    });

    test('a payment to one invoice names only the invoice', () {
      expect(samplePayment().allocationsLine(ar), 'على 1042');
      expect(samplePayment().allocationsLine(en), 'To 1042');
      expect(
        samplePayment(
          allocations: const [
            Allocation(saleId: 10042, amount: Money.pounds(200)),
          ],
        ).allocationsLine(ar),
        'على 10042',
      );
    });
  });

  group('collectionMessage', () {
    test('a payment that closes nothing reads the amount alone', () {
      expect(
        collectionMessage(ar, const Money.pounds(200), const []),
        'اتسجلت دفعة 200 ج.م',
      );
      expect(
        collectionMessage(en, const Money.pounds(200), const []),
        'Payment of 200 EGP recorded',
      );
    });

    test('one closed invoice is named by its number', () {
      expect(
        collectionMessage(ar, const Money.pounds(300), const [1042]),
        'اتسجلت دفعة 300 ج.م · فاتورة 1042 اتقفلت',
      );
      expect(
        collectionMessage(en, const Money.pounds(300), const [1042]),
        'Payment of 300 EGP recorded · invoice 1042 closed',
      );
    });

    test('several closed invoices take the Arabic plural forms', () {
      String closed(int count) => collectionMessage(
        ar,
        const Money.pounds(1300),
        List.generate(count, (index) => 1042 + index),
      );

      expect(closed(2), 'اتسجلت دفعة 1,300 ج.م · فاتورتين اتقفلوا');
      expect(closed(3), 'اتسجلت دفعة 1,300 ج.م · 3 فواتير اتقفلت');
      expect(closed(11), 'اتسجلت دفعة 1,300 ج.م · 11 فاتورة اتقفلت');
      expect(
        collectionMessage(en, const Money.pounds(1300), const [1042, 1057]),
        'Payment of 1,300 EGP recorded · 2 invoices closed',
      );
    });
  });
}
```

The samples are 07's Ahmed (Task 2): invoice 1042 (500, 200 paid on 15 Sep, 300 left) and 1057 (1,000, nothing paid), so
he owes 1,300. 07b's 1,000 splits 300 and 700, the split payment here. `sampleToday` is 25 September 2026, so a
payment on the 25th reads «النهارده», on the 24th «امبارح» and on the 15th «15 سبتمبر».

- [ ] **Step 4: Run it to see it fail**

Run: `flutter test test/features/debts/view/widgets/debt_text_test.dart`
Expected: the file fails to load with `Error when reading 'lib/features/debts/view/widgets/debt_text.dart': No such
file or directory`, then `Method not found: 'collectionMessage'`.

- [ ] **Step 5: Implement** — `lib/features/debts/view/widgets/debt_text.dart`

```dart
import '../../../../core/presentation/utils/relative_day.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/debt_invoice.dart';
import '../../model/payment.dart';
import '../../model/statement.dart';

extension StatementText on Statement {
  String debtorSubtitle(AppLocalizations l10n) {
    final invoices = l10n.invoiceCount(open.length);
    final phone = customer.phone;
    return phone == null
        ? invoices
        : l10n.debtorSubtitle(AppFormat.isolate(phone), invoices);
  }

  String? lastPaymentText(
    AppLocalizations l10n,
    String languageCode,
    DateTime today,
  ) {
    final paidAt = lastPaymentAt;
    return paidAt == null
        ? null
        : l10n.lastPayment(
            relativeDay(l10n, languageCode, paidAt, today: today),
          );
  }

  String recordSubtitle(AppLocalizations l10n) => l10n.recordPaymentSubtitle(
    AppFormat.isolate(customer.name),
    AppFormat.money(remaining),
  );
}

extension DebtInvoiceText on DebtInvoice {
  String footer(AppLocalizations l10n, String languageCode, DateTime today) {
    final latest = this.latest;
    return latest == null
        ? l10n.invoiceNoPayments
        : l10n.invoiceLatestPayment(
            AppFormat.money(latest.amount),
            relativeDay(l10n, languageCode, latest.paidAt, today: today),
          );
  }

  String paidOffSubtitle(AppLocalizations l10n, String languageCode) =>
      l10n.paidOffSubtitle(
        AppFormat.dayMonthYear(createdAt, languageCode),
        l10n.plateLabel(AppFormat.isolate(plate)),
      );

  String allocationSubtitle(
    AppLocalizations l10n,
    String languageCode,
    DateTime today,
  ) => l10n.allocationSubtitle(
    relativeDay(l10n, languageCode, createdAt, today: today),
    AppFormat.money(remaining),
  );
}

extension PaymentText on Payment {
  String title(AppLocalizations l10n, String languageCode, DateTime today) =>
      l10n.paymentTitle(
        AppFormat.money(amount),
        relativeDay(l10n, languageCode, createdAt, today: today),
      );

  String allocationsLine(AppLocalizations l10n) => switch (allocations) {
    [final only] => l10n.paymentSingleAllocation(only.saleId),
    _ =>
      allocations
          .map(
            (allocation) => l10n.paymentAllocation(
              AppFormat.money(allocation.amount),
              allocation.saleId,
            ),
          )
          .join(' · '),
  };
}

String collectionMessage(
  AppLocalizations l10n,
  Money amount,
  List<int> closed,
) {
  final paid = AppFormat.money(amount);
  return switch (closed) {
    [] => l10n.collectionSaved(paid),
    [final id] => l10n.collectionSavedClosedOne(paid, id),
    _ => l10n.collectionSavedClosedMany(paid, closed.length),
  };
}
```

`allocationsLine` and `collectionMessage` switch on list patterns: `[final only]` is exactly one element, and `[]` is
empty. A payment always has at least one allocation (spec D3), so the `_` branch of `allocationsLine` always joins
two or more.

Keep the test's escapes as written: some editing tools turn a `\u` escape into the character itself, and the
analyzer then reports `text_direction_code_point_in_literal` on every such line. Check:

Run: `grep -c '\\u' test/features/debts/view/widgets/debt_text_test.dart`
Expected: `7`

A `0` means the escapes were turned into characters; put them back as shown.

- [ ] **Step 6: Run the test to see it pass**

Run: `flutter test test/features/debts/view/widgets/debt_text_test.dart`
Expected: `+13: All tests passed!`

- [ ] **Step 7: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!`

- [ ] **Step 8: Format and commit**

```bash
dart format lib/features/debts/view/widgets/debt_text.dart lib/features/sales/view/widgets/expense_sheet.dart test/features/debts/view/widgets/debt_text_test.dart
git add lib/l10n lib/features/debts/view/widgets/debt_text.dart lib/features/sales/view/widgets/expense_sheet.dart test/features/debts/view/widgets/debt_text_test.dart
git commit -m "Add the debts strings and their wording" -m "Thirty-seven keys in Arabic and English cover the debts tab, the statement, the payment sheet and the snackbar after a payment, with ICU plurals for every count and no # before an invoice number. debt_text.dart composes them: isolated names, phones and plates, relative days and the snackbar that names the invoices a payment closed. expenseAmount becomes amount, shared by the expense and payment sheets, and the reused keys' descriptions become generic." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 6: 02's «خالصة»

**Files:**
- Modify: `lib/features/sales/view/widgets/sale_text.dart`, `lib/features/sales/view/widgets/sale_tile.dart`
- Test (both exist; extend them): `test/features/sales/view/widgets/sale_text_test.dart`,
  `test/features/sales/view/widgets/sale_tile_test.dart`

**Interfaces:**
- Consumes: `l10n.saleBadgePaidOff` (Task 5); `SaleSummary.paid` and `remaining` (`isDebt ? total − paid : 0`),
  `Money.isZero`; `AppTone.success`; `sampleSummary` (`test/support/sales.dart`, unchanged: a paid-off sale is
  `sampleSummary(isDebt: true, plate: 'ن ص ق 7310', paid: const Money.pounds(3090))`).
- Produces: `enum SaleBadge { cash, debt, partial, paidOff }`. `badge`: not a debt → `cash`; nothing paid → `debt`;
  nothing remaining → `paidOff`; else `partial`. `badgeLabel` maps `paidOff` to `saleBadgePaidOff`. `SaleTile`'s badge
  tone is a switch: `cash` → `info`, `debt` and `partial` → `warning`, `paidOff` → `success`. `paidLine` is unchanged:
  it is already null for every badge but `partial`. 07's paid-off rows (Task 12) are `DebtInvoice`s, not
  `SaleSummary`s, so they write `CustomBadge(text: l10n.saleBadgePaidOff, tone: AppTone.success)` themselves.

A sale-time payment is always below the total (`fieldTooLarge`), so only a collection turns a sale «خالصة»; the
sales tab's stream re-reads `payment_allocations` (it is in `watchDay`'s subquery), so 02 turns the badge as soon as
Task 4's `addCollection` commits. The badge's text is `AppTone.success.colors.onContainer`, `AppColors.grey950` on
`green050` (spec D12: the kit's dark text on the green tint, not the frame's green text), so the tile test pins the
tone on the `CustomBadge` itself and the grey text.

- [ ] **Step 1: Write the failing tests**

`test/features/sales/view/widgets/sale_text_test.dart`: replace

```dart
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
```

with

```dart
  final partial = sampleSummary(
    isDebt: true,
    plate: 'ن ص ق 7310',
    paid: const Money.pounds(1000),
  );
  final paidOff = sampleSummary(
    isDebt: true,
    plate: 'ن ص ق 7310',
    paid: const Money.pounds(3090),
  );
  final sales = [cash, debt, partial, paidOff];

  test('the badge follows how the invoice was paid', () {
    expect(
      [for (final sale in sales) sale.badge],
      [SaleBadge.cash, SaleBadge.debt, SaleBadge.partial, SaleBadge.paidOff],
    );
    expect(
      [for (final sale in sales) sale.badgeLabel(ar)],
      ['كاش', 'آجل', 'آجل جزئي', 'خالصة'],
    );
    expect(
      [for (final sale in sales) sale.badgeLabel(en)],
      ['Cash', 'Deferred', 'Part paid', 'Paid off'],
    );
  });
```

and replace

```dart
    expect(cash.paidLine(ar), isNull);
    expect(debt.paidLine(ar), isNull);
  });
```

with

```dart
    expect(cash.paidLine(ar), isNull);
    expect(debt.paidLine(ar), isNull);
    expect(paidOff.paidLine(ar), isNull);
  });
```

`test/features/sales/view/widgets/sale_tile_test.dart`: replace

```dart
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
```

with

```dart
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_badge.dart';
```

and add the paid-off test after the cash one. Replace

```dart
    expect(find.text('صنف واحد'), findsOneWidget);
    expect(find.text('950 ج.م'), findsOneWidget);
  });
```

with

```dart
    expect(find.text('صنف واحد'), findsOneWidget);
    expect(find.text('950 ج.م'), findsOneWidget);
  });

  testWidgets('a paid-off invoice has a green «خالصة» badge and no paid line', (
    tester,
  ) async {
    await tester.pumpWidget(
      tile(
        sampleSummary(
          isDebt: true,
          plate: 'ن ص ق 7310',
          paid: const Money.pounds(3090),
        ),
      ),
    );

    final badge = tester.widget<CustomBadge>(find.byType(CustomBadge));
    expect((badge.text, badge.tone), ('خالصة', AppTone.success));
    expect(colorOf(tester, 'خالصة'), AppColors.grey950);
    expect(find.textContaining('مدفوع'), findsNothing);
    expect(find.text('صنفين'), findsOneWidget);
    expect(find.text('3,090 ج.م'), findsOneWidget);
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/sales/view/widgets/sale_text_test.dart test/features/sales/view/widgets/sale_tile_test.dart`
Expected: `sale_text_test.dart` fails to load with `Error: Member not found: 'paidOff'.`; in `sale_tile_test.dart`
the new test fails with `Expected: (String, AppTone):<(خالصة, AppTone.success)>` and
`Actual: (String, AppTone):<(آجل جزئي, AppTone.warning)>`, and its other five tests pass.

- [ ] **Step 3: Implement**

`lib/features/sales/view/widgets/sale_text.dart`: replace

```dart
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
```

with

```dart
enum SaleBadge { cash, debt, partial, paidOff }

extension SaleSummaryText on SaleSummary {
  SaleBadge get badge {
    if (!isDebt) return SaleBadge.cash;
    if (paid.isZero) return SaleBadge.debt;
    return remaining.isZero ? SaleBadge.paidOff : SaleBadge.partial;
  }

  String badgeLabel(AppLocalizations l10n) => switch (badge) {
    SaleBadge.cash => l10n.saleBadgeCash,
    SaleBadge.debt => l10n.saleBadgeDebt,
    SaleBadge.partial => l10n.saleBadgePartial,
    SaleBadge.paidOff => l10n.saleBadgePaidOff,
  };
```

`lib/features/sales/view/widgets/sale_tile.dart`: replace

```dart
      badge: CustomBadge(
        text: sale.badgeLabel(l10n),
        tone: sale.badge == SaleBadge.cash ? AppTone.info : AppTone.warning,
      ),
```

with

```dart
      badge: CustomBadge(
        text: sale.badgeLabel(l10n),
        tone: switch (sale.badge) {
          SaleBadge.cash => AppTone.info,
          SaleBadge.debt || SaleBadge.partial => AppTone.warning,
          SaleBadge.paidOff => AppTone.success,
        },
      ),
```

`badge` reads `remaining` only after `paid.isZero` has sent an unpaid sale to `debt`, so an unpaid آجل sale never
reads «خالصة», and a total is never 0 (prices and quantities are above 0).

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/features/sales/view/widgets/sale_text_test.dart test/features/sales/view/widgets/sale_tile_test.dart`
Expected: `+17: All tests passed!` (11 in `sale_text_test.dart`, 6 in `sale_tile_test.dart`).

- [ ] **Step 5: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!`

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/sales/view/widgets/sale_text.dart lib/features/sales/view/widgets/sale_tile.dart test/features/sales/view/widgets/sale_text_test.dart test/features/sales/view/widgets/sale_tile_test.dart
git add lib/features/sales/view/widgets/sale_text.dart lib/features/sales/view/widgets/sale_tile.dart test/features/sales/view/widgets/sale_text_test.dart test/features/sales/view/widgets/sale_tile_test.dart
git commit -m "Mark a paid-off deferred sale «خالصة» on the sales tab" -m "A deferred sale with something paid and nothing remaining gets the paidOff badge in the success tone; cash stays info, and unpaid and part-paid stay warning. Its paid line stays hidden, as for every badge but part-paid." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 7: `DebtsCubit`

**Files:**
- Create: `lib/features/debts/view_model/debts_state.dart`, `lib/features/debts/view_model/debts_cubit.dart`
- Modify: `lib/features/debts/debts_di.dart`, `test/features/debts/debts_di_test.dart`
- Test: `test/features/debts/view_model/debts_cubit_test.dart` (new)

No strings change in Task 7, and the ARB files are not touched.

**Interfaces:**
- Consumes: `Stream<Either<Failure, List<Statement>>> DebtsRepository.watchDebtors()` (Task 4), which already
  sorts the debtors by remaining, highest first, then by name; `Statement` (`customer`, `open`, `remaining`) and
  `DebtInvoice.plate` (Task 2); sales' `Customer` (`name`, `phone`); `SearchText.fold`; `initDebts()` in
  `lib/features/debts/debts_di.dart` and `test/features/debts/debts_di_test.dart` as Task 4 leaves them;
  `sampleStatement`, `sampleDebtInvoice` and `MockDebtsRepository` from `test/support/debts.dart` (Tasks 2 and 4)
  and `sampleCustomer` from `test/support/sales.dart`.
- Produces:
  - `sealed class DebtsState extends Equatable`; `final class DebtsLoading` (`const DebtsLoading()`);
    `final class DebtsLoaded` (`const DebtsLoaded({required List<Statement> debtors, required List<Statement> matches, String query = ''})`,
    `Money get total` (Σ `debtors`' remaining), `int get count` (`debtors.length`), `props: [debtors, matches, query]`);
    `final class DebtsError` (`const DebtsError({required Failure failure})`, `props: [failure]`);
  - `class DebtsCubit extends Cubit<DebtsState>` with `final DebtsRepository repository;`,
    `DebtsCubit({required this.repository}) : super(const DebtsLoading())`, `void watch()`,
    `void search(String query)` and `Future<void> close()`;
  - `sl.registerFactory(() => DebtsCubit(repository: sl()))`, the last line of `initDebts()`.

How it behaves:
- `watch()` is `ProductsCubit.watch()`: it swaps the subscription synchronously and cancels the old one afterwards,
  and the listener returns first if the Cubit has closed. It emits no `DebtsLoading` itself, so a retry from
  `DebtsError` keeps the error view until the new subscription delivers. `close()` cancels.
- The data source sorts (D5). The Cubit keeps the order it receives and never sorts again.
- `search(query)` stores the raw query and re-emits only once loaded, so a query typed while loading applies to the
  first list. A debtor matches when the folded query sits inside the folded name, the phone or the plate of an open
  invoice. `SearchText.fold` normalises digits, drops spaces and dashes and folds Arabic spelling on both sides:
  «احمد» finds «أحمد سعيد», «٠١٠١٢» finds 01012345678 and «ط م ر» finds «ط م ر 441» (Review Focus 5). A null phone
  drops out of the list through `?debtor.customer.phone`, so a phone search skips a customer without one and throws
  nothing (Review Focus 2). Paid-off plates are not searched: 06 is about what is still open, and 07 lists the paid-off
  invoices.
- `total` and `count` read `debtors`, never `matches`, so the summary covers every debtor whatever the search (D5, as
  02's metrics do).
- The query is cleared when the list comes back empty and when the stream fails. 06 keeps its search bar inside the
  loaded list (spec "Debts tab (06)"), so «مفيش ديون» and the error view unmount the bar and its text. Without the
  reset, a customer who owes again later (say the last debtor paid off while a search was typed) would be filtered by
  a query the new, empty bar no longer shows, and 06 would read «مفيش نتايج» with nothing typed. Task 8 keeps the bar
  mounted between the list and «مفيش نتايج», so a search that matches nothing keeps both its text and its query.

- [ ] **Step 1: Write the failing test** — `test/features/debts/view_model/debts_cubit_test.dart`

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view_model/debts_cubit.dart';
import 'package:oil/features/debts/view_model/debts_state.dart';

import '../../../support/debts.dart';
import '../../../support/sales.dart';

final _ahmed = sampleStatement();
final _mohamed = sampleStatement(
  customer: sampleCustomer(id: 3),
  open: [
    sampleDebtInvoice(
      id: 1065,
      plate: 'ن ص ق 7310',
      total: const Money.pounds(3090),
      paid: const Money.pounds(1000),
    ),
  ],
  paidOff: [
    sampleDebtInvoice(
      id: 1001,
      plate: 'ق ط ر 1234',
      paid: const Money.pounds(500),
    ),
  ],
  payments: const [],
);

void main() {
  late MockDebtsRepository repository;
  late List<StreamController<Either<Failure, List<Statement>>>> opened;
  late DebtsCubit cubit;
  late List<DebtsState> states;

  setUp(() {
    repository = MockDebtsRepository();
    opened = [];
    when(() => repository.watchDebtors()).thenAnswer((_) {
      final controller = StreamController<Either<Failure, List<Statement>>>();
      opened.add(controller);
      return controller.stream;
    });
    cubit = DebtsCubit(repository: repository);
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

  Future<void> deliver(Either<Failure, List<Statement>> result) async {
    opened.last.add(result);
    await settle();
  }

  DebtsLoaded loaded() => cubit.state as DebtsLoaded;

  test(
    'starts loading, then lists every debtor in the order it came',
    () async {
      expect(cubit.state, const DebtsLoading());

      cubit.watch();
      await deliver(Right([_mohamed, _ahmed]));

      expect(states, [
        DebtsLoaded(debtors: [_mohamed, _ahmed], matches: [_mohamed, _ahmed]),
      ]);
      expect(loaded().total, const Money.pounds(3390));
      expect(loaded().count, 2);
    },
  );

  test(
    'search folds the name and matches the phone and the open plates only',
    () async {
      cubit.watch();
      await deliver(Right([_mohamed, _ahmed]));

      List<Statement> matches(String query) {
        cubit.search(query);
        return loaded().matches;
      }

      expect(matches('احمد'), [_ahmed]);
      expect(matches('محمد  فتحى'), [_mohamed]);
      expect(matches('٠١٠١٢'), [_ahmed]);
      expect(matches('010'), [_ahmed]);
      expect(matches('ط م ر'), [_ahmed]);
      expect(matches('7310'), [_mohamed]);
      expect(matches('ق ط ر'), isEmpty);
      expect(matches(''), [_mohamed, _ahmed]);
    },
  );

  test(
    'the total and the count cover every debtor whatever the search',
    () async {
      cubit.watch();
      await deliver(Right([_mohamed, _ahmed]));

      cubit.search('احمد');

      expect(loaded().matches, [_ahmed]);
      expect(loaded().query, 'احمد');
      expect(loaded().total, const Money.pounds(3390));
      expect(loaded().count, 2);
    },
  );

  test('a search typed while loading applies to the first list', () async {
    cubit.watch();
    cubit.search('7310');
    expect(cubit.state, const DebtsLoading());

    await deliver(Right([_mohamed, _ahmed]));

    expect(loaded().matches, [_mohamed]);
  });

  test('a new list keeps the search, and an empty one clears it', () async {
    cubit.watch();
    await deliver(Right([_mohamed, _ahmed]));
    cubit.search('احمد');

    await deliver(Right([_ahmed]));
    expect(loaded().matches, [_ahmed]);
    expect(loaded().query, 'احمد');

    await deliver(const Right([]));
    expect(states.last, const DebtsLoaded(debtors: [], matches: []));

    await deliver(Right([_mohamed]));
    expect(loaded().matches, [_mohamed]);
  });

  test('a failing stream shows the error and clears the search', () async {
    cubit.watch();
    await deliver(Right([_mohamed, _ahmed]));
    cubit.search('احمد');

    await deliver(const Left(DatabaseFailure('x')));
    expect(cubit.state, const DebtsError(failure: DatabaseFailure('x')));

    await deliver(Right([_mohamed, _ahmed]));
    expect(loaded().matches, [_mohamed, _ahmed]);
  });

  test('retry swaps the subscription and cancels the failed one', () async {
    cubit.watch();
    await deliver(const Left(DatabaseFailure('x')));
    final failed = opened.single;

    cubit.watch();

    expect(failed.hasListener, isFalse);
    await deliver(Right([_ahmed]));
    expect(loaded().debtors, [_ahmed]);
  });

  test('close cancels the subscription', () async {
    cubit.watch();
    await cubit.close();

    expect(opened.single.hasListener, isFalse);
  });
}
```

`_ahmed` is Task 2's `sampleStatement()`, 07's Ahmed: «أحمد سعيد», 01012345678, #1042 «س ب ع 2190» and #1057
«ط م ر 441» open, 1,300 owed. `_mohamed` is «محمد فتحي» with no phone (`sampleCustomer`'s default): #1065
«ن ص ق 7310» open with 2,090 left and #1001 «ق ط ر 1234» paid off. Together they owe 3,390. `opened` keeps every
stream the mock hands out, so the retry test can check that the failed one lost its listener; `deliver` feeds the
newest one and lets the Cubit's broadcast stream reach `states`.

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/debts/view_model/debts_cubit_test.dart`
Expected: compilation error — `lib/features/debts/view_model/debts_cubit.dart` and `debts_state.dart` do not exist,
so `DebtsCubit` is not a type.

- [ ] **Step 3: Implement**

`lib/features/debts/view_model/debts_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/money.dart';
import '../model/statement.dart';

sealed class DebtsState extends Equatable {
  const DebtsState();

  @override
  List<Object?> get props => const [];
}

final class DebtsLoading extends DebtsState {
  const DebtsLoading();
}

final class DebtsLoaded extends DebtsState {
  final List<Statement> debtors;
  final List<Statement> matches;
  final String query;

  const DebtsLoaded({
    required this.debtors,
    required this.matches,
    this.query = '',
  });

  Money get total =>
      debtors.fold(Money.zero, (sum, debtor) => sum + debtor.remaining);

  int get count => debtors.length;

  @override
  List<Object?> get props => [debtors, matches, query];
}

final class DebtsError extends DebtsState {
  final Failure failure;

  const DebtsError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
```

`lib/features/debts/view_model/debts_cubit.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/search_text.dart';
import '../data/debts_repository.dart';
import '../model/statement.dart';
import 'debts_state.dart';

class DebtsCubit extends Cubit<DebtsState> {
  final DebtsRepository repository;
  StreamSubscription<Either<Failure, List<Statement>>>? _subscription;
  List<Statement> _debtors = const [];
  String _query = '';

  DebtsCubit({required this.repository}) : super(const DebtsLoading());

  void watch() {
    final previous = _subscription;
    _subscription = repository.watchDebtors().listen((result) {
      if (isClosed) return;
      result.fold(
        (failure) {
          _query = '';
          emit(DebtsError(failure: failure));
        },
        (debtors) {
          _debtors = debtors;
          if (debtors.isEmpty) _query = '';
          _emitLoaded();
        },
      );
    });
    previous?.cancel();
  }

  void search(String query) {
    _query = query;
    if (state is DebtsLoaded) _emitLoaded();
  }

  void _emitLoaded() {
    final query = SearchText.fold(_query);
    emit(
      DebtsLoaded(
        debtors: _debtors,
        matches: query.isEmpty
            ? _debtors
            : [
                for (final debtor in _debtors)
                  if (_matches(debtor, query)) debtor,
              ],
        query: _query,
      ),
    );
  }

  bool _matches(Statement debtor, String query) => [
    debtor.customer.name,
    ?debtor.customer.phone,
    for (final invoice in debtor.open) invoice.plate,
  ].any((field) => SearchText.fold(field).contains(query));

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
```

`Failure` has no value equality; `DebtsError`'s `props` compare it by identity, which holds for the
`const DatabaseFailure('x')` the tests use. `watchDebtors` takes no argument, so mocktail needs no fallback value.

- [ ] **Step 4: Register the factory**

`lib/features/debts/debts_di.dart`: replace

```dart
import 'data/debts_repository.dart';
```

with

```dart
import 'data/debts_repository.dart';
import 'view_model/debts_cubit.dart';
```

and replace

```dart
  sl.registerLazySingleton(() => DebtsRepository(local: sl()));
}
```

with

```dart
  sl.registerLazySingleton(() => DebtsRepository(local: sl()));
  sl.registerFactory(() => DebtsCubit(repository: sl()));
}
```

`test/features/debts/debts_di_test.dart`: replace

```dart
import 'package:oil/features/debts/data/debts_repository.dart';
```

with

```dart
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/view_model/debts_cubit.dart';
```

and replace the end of the file

```dart
    expect(sl<DebtsLocalDataSource>().db, same(sl<AppDatabase>()));
  });
}
```

with

```dart
    expect(sl<DebtsLocalDataSource>().db, same(sl<AppDatabase>()));
  });

  test('every debts tab gets its own DebtsCubit on the shared repository', () {
    final first = sl<DebtsCubit>();
    final second = sl<DebtsCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
    expect(first.repository, same(sl<DebtsRepository>()));
  });
}
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/debts/view_model/debts_cubit_test.dart test/features/debts/debts_di_test.dart`
Expected: `+10: All tests passed!` (8 Cubit tests; 2 DI tests, Task 4's and this one).

Run: `flutter analyze`
Expected: No issues found.

Run: `flutter test`
Expected: All tests passed.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/debts/view_model/debts_state.dart lib/features/debts/view_model/debts_cubit.dart lib/features/debts/debts_di.dart test/features/debts/view_model/debts_cubit_test.dart test/features/debts/debts_di_test.dart
git add lib/features/debts/view_model/debts_state.dart lib/features/debts/view_model/debts_cubit.dart lib/features/debts/debts_di.dart test/features/debts/view_model/debts_cubit_test.dart test/features/debts/debts_di_test.dart
git commit -m "Add DebtsCubit: every debtor, live, with a folded search" -m "watch() follows the debtors stream as ProductsCubit does. search(query) folds the name, the phone and the open plates with SearchText.fold, while the total and the count keep every debtor. An empty list or a failure clears the query, since 06 drops its search bar with them." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 8: The debts tab (06)

**Files:**
- Create: `lib/features/debts/view/widgets/debtor_tile.dart`
- Modify: `lib/features/debts/view/debts_view.dart` (the placeholder, replaced whole), `lib/app/routes/app_routes.dart`,
  `lib/app/routes/app_router.dart`
- Test: `test/features/debts/view/widgets/debtor_tile_test.dart`, `test/features/debts/view/debts_view_test.dart`
  (new), `test/app/routes/app_router_test.dart` (extend)

No strings change in Task 8: Task 5 added `debtsTotal`, `debtsCustomers`, `debtsSearchHint`, `debtsOrder`,
`debtsEmpty`, `noPhone` and `debtorSubtitle`, and `navDebts`, `noResults` and `retry` already exist. The placeholder's
`emptyTitle` stays for home and the gallery.

**Interfaces:**
- Consumes: `DebtsCubit` (`repository`, `watch`, `search`), `DebtsLoading`, `DebtsLoaded` (`debtors`, `matches`,
  `query`, `total`, `count`) and `DebtsError` (Task 7); `Statement` (`customer`, `open`, `remaining`) (Task 2);
  `String StatementText.debtorSubtitle(AppLocalizations l10n)` from `lib/features/debts/view/widgets/debt_text.dart`
  (Task 5); the kit's `AppScaffold`, `SectionCard`, `MoneyText`, `AppSearchBar`, `DividedList`, `AppListTile`,
  `CustomBadge`, `CustomEmptyView`, `CustomErrorView` and `ScrollableCenter`, and `AppIcons.debts` and
  `AppIcons.search`; `sampleStatement` and `sampleDebtInvoice` (Task 2), the existing `sampleCustomer`,
  `sampleSaleDraft`, `sampleLine` and `sampleDraft`; `testApp`, `testRouterApp`, `loadAppFonts`, `testLocales`,
  `navLabel`, `expectMeetsGuidelines` and `initTestDependencies` from `test/support/`.
- Produces: `class DebtorTile extends StatelessWidget` (`const DebtorTile({Key? key, required Statement statement, required VoidCallback onTap})`);
  `class DebtsView extends StatelessWidget` (`const DebtsView({Key? key})`, reads `DebtsCubit` from context);
  `static const customerStatementPath = '/customer-statement';` on `AppRoutes`, after `invoicePath`; the debts branch
  builds `BlocProvider(create: (_) => sl<DebtsCubit>()..watch(), child: const DebtsView())`.

Layout (frame 06, spec "Debts tab (06)"):
- `AppScaffold(title: «المديونيات»)` in every state, with no actions. Loading: a spinner. Error: `CustomErrorView` with
  the localized failure in a `ScrollableCenter`; retry calls `watch()`. No debtors:
  `CustomEmptyView(title: «مفيش ديون», icon: AppIcons.debts)` alone in a `ScrollableCenter`, matched by the pattern
  `DebtsLoaded(debtors: [])` ahead of the general `DebtsLoaded()`.
- Debtors: one `SingleChildScrollView` padded `AppSpacing.s16`, its column stretched with `AppSpacing.s12` between
  blocks:
  1. the summary `SectionCard`, a `Wrap(alignment: WrapAlignment.spaceBetween)` of «إجمالي الديون» over
     `MoneyText(total, size: MoneySize.xl, tone: AppTone.danger)` in a `FittedBox(fit: BoxFit.scaleDown)`, and an
     end-aligned column of «عدد العملاء» over the count in `TS.bold28`, `onSurface`. Both labels are `TS.regular12`,
     `onSurfaceVariant`. Large text moves the count to its own run;
  2. `AppSearchBar(hintText: «ابحث بالاسم أو التليفون أو اللوحة», onChanged: cubit.search)`;
  3. «مرتبين من الأعلى مديونية» over a `DividedList` of `DebtorTile`s for `matches`, `AppSpacing.s8` apart as 02's
     sections are. With no match, `CustomEmptyView(title: «مفيش نتايج», icon: AppIcons.search)` takes the place of both.
- The search bar is the column's second child in the list and in «مفيش نتايج» alike, so its `State`, and the text
  typed into it, survives a search that matches nothing. Task 7 clears the query whenever the layout unmounts it.
- `DebtorTile` is `AppListTile(title: name, badge:, subtitle:, trailing:, onTap:)` and keeps the chevron. The badge is
  `CustomBadge(text: «بدون تليفون», tone: AppTone.neutral)` only without a phone, on the title line (D12). The subtitle
  is Task 5's `debtorSubtitle`: the isolated phone and `invoiceCount(open.length)` («01012345678 · فاتورتين»), or the
  count alone. The trailing is `MoneyText(remaining, size: MoneySize.sm, tone: AppTone.danger)`.
- A row pushes `AppRoutes.customerStatementPath` with `extra: customer.id`.
- No `buildWhen`: the builder draws every field of `DebtsLoaded`, and `emit` already drops an equal state, so a filter
  would let every emission through.

`/customer-statement` is registered in Task 12. Between Tasks 8 and 12 a tap on a row in the running app opens the
router's error page; nothing else is affected. The view test pushes on a throwaway `GoRouter` with a stub page at
`AppRoutes.customerStatementPath`, as `sales_view_test.dart` does for `/invoice`, and the router test does not tap a
row. The router test proves the branch builds the real Cubit over the database: «مفيش ديون» on an empty database,
then «كريم» live once a آجل sale is saved. The sale's customer has no phone, so the badge shows, and 950 shows twice,
as the total and on the row.

`debtorSubtitle` wraps the phone in U+2068/U+2069 (`AppFormat.isolate`), so the tests build that subtitle with
`AppFormat.isolate('01012345678')`. `MoneyText` draws the amount and «ج.م» as two `Text`s, so the tests find
`'3,390'`, not `'3,390 ج.م'`.

- [ ] **Step 1: Write the failing tests**

`test/features/debts/view/widgets/debtor_tile_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/widgets/debtor_tile.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

final _mohamed = sampleStatement(
  customer: sampleCustomer(id: 3),
  open: [
    sampleDebtInvoice(
      id: 1065,
      plate: 'ن ص ق 7310',
      total: const Money.pounds(3090),
      paid: const Money.pounds(1000),
    ),
  ],
  payments: const [],
);

void main() {
  setUpAll(loadAppFonts);

  Widget tile(
    Statement statement, {
    VoidCallback? onTap,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(
      width: 288,
      child: DebtorTile(statement: statement, onTap: onTap ?? () {}),
    ),
    locale: locale,
    textScale: textScale,
  );

  testWidgets(
    'a debtor with a phone shows it beside the open count, and what they owe in red',
    (tester) async {
      await tester.pumpWidget(tile(sampleStatement()));

      expect(find.text('أحمد سعيد'), findsOneWidget);
      expect(
        find.text('${AppFormat.isolate('01012345678')} · فاتورتين'),
        findsOneWidget,
      );
      expect(find.text('بدون تليفون'), findsNothing);
      expect(
        tester.widget<Text>(find.text('1,300')).style!.color,
        AppColors.red700,
      );
      expect(find.byIcon(AppIcons.forward), findsOneWidget);
      await expectMeetsGuidelines(tester);
    },
  );

  testWidgets('a debtor without a phone shows the badge and the count alone', (
    tester,
  ) async {
    await tester.pumpWidget(tile(_mohamed));

    expect(find.text('محمد فتحي'), findsOneWidget);
    expect(find.text('بدون تليفون'), findsOneWidget);
    expect(find.text('فاتورة واحدة'), findsOneWidget);
    expect(find.text('2,090'), findsOneWidget);
  });

  testWidgets('a tap opens the statement, as one button', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(tile(sampleStatement(), onTap: () => taps++));

    await tester.tap(find.text('أحمد سعيد'));

    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(DebtorTile)),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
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
          sampleStatement(
            customer: sampleCustomer(
              id: 4,
              name: 'شركة النيل للنقل والتوريدات العامة',
            ),
            open: [
              sampleDebtInvoice(
                total: const Money.pounds(123450),
                paid: const Money.pounds(450),
              ),
            ],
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

`test/features/debts/view/debts_view_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_search_bar.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/debts_view.dart';
import 'package:oil/features/debts/view/widgets/debtor_tile.dart';
import 'package:oil/features/debts/view_model/debts_cubit.dart';
import 'package:oil/features/debts/view_model/debts_state.dart';

import '../../../support/debts.dart';
import '../../../support/pump_app.dart';
import '../../../support/sales.dart';

class _FakeDebtsCubit extends Cubit<DebtsState> implements DebtsCubit {
  _FakeDebtsCubit(super.initialState);

  final calls = <String>[];

  @override
  DebtsRepository get repository => throw UnimplementedError();

  @override
  void watch() => calls.add('watch');

  @override
  void search(String query) => calls.add('search $query');

  void push(DebtsState state) => emit(state);
}

final _ahmed = sampleStatement();
final _mohamed = sampleStatement(
  customer: sampleCustomer(id: 3),
  open: [
    sampleDebtInvoice(
      id: 1065,
      plate: 'ن ص ق 7310',
      total: const Money.pounds(3090),
      paid: const Money.pounds(1000),
    ),
  ],
  payments: const [],
);

DebtsLoaded _loaded({List<Statement>? matches, String query = ''}) {
  final debtors = [_mohamed, _ahmed];
  return DebtsLoaded(
    debtors: debtors,
    matches: matches ?? debtors,
    query: query,
  );
}

void main() {
  setUpAll(loadAppFonts);

  Future<_FakeDebtsCubit> pump(
    WidgetTester tester,
    DebtsState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeDebtsCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        BlocProvider<DebtsCubit>.value(value: cubit, child: const DebtsView()),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  testWidgets('loading shows the title over a spinner', (tester) async {
    await pump(tester, const DebtsLoading());

    expect(find.text('المديونيات'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(AppSearchBar), findsNothing);
  });

  testWidgets('an error shows the localized message and retries', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      const DebtsError(failure: DatabaseFailure('x')),
    );

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);

    await tester.tap(find.text('حاول تاني'));
    expect(cubit.calls, ['watch']);
  });

  testWidgets(
    'the summary, the order and one row per debtor, highest debt first',
    (tester) async {
      await pump(tester, _loaded());

      expect(find.text('إجمالي الديون'), findsOneWidget);
      expect(find.text('3,390'), findsOneWidget);
      expect(find.text('عدد العملاء'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('ابحث بالاسم أو التليفون أو اللوحة'), findsOneWidget);
      expect(find.text('مرتبين من الأعلى مديونية'), findsOneWidget);
      expect(find.byType(DebtorTile), findsNWidgets(2));
      expect(
        tester.getTopLeft(find.text('محمد فتحي')).dy,
        lessThan(tester.getTopLeft(find.text('أحمد سعيد')).dy),
      );
      expect(find.text('بدون تليفون'), findsOneWidget);
      expect(find.text('فاتورة واحدة'), findsOneWidget);
      expect(
        find.text('${AppFormat.isolate('01012345678')} · فاتورتين'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a search with no match says so, and the summary and the typed text stay',
    (tester) async {
      final cubit = await pump(tester, _loaded());

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(const Duration(milliseconds: 400));
      expect(cubit.calls, ['search zzz']);

      cubit.push(_loaded(matches: const [], query: 'zzz'));
      await tester.pump();

      expect(find.text('مفيش نتايج'), findsOneWidget);
      expect(find.text('مرتبين من الأعلى مديونية'), findsNothing);
      expect(find.byType(DebtorTile), findsNothing);
      expect(find.text('3,390'), findsOneWidget);
      expect(find.text('zzz'), findsOneWidget);
    },
  );

  testWidgets('no debtors shows «مفيش ديون» alone', (tester) async {
    final cubit = await pump(tester, _loaded());

    cubit.push(const DebtsLoaded(debtors: [], matches: []));
    await tester.pump();

    expect(find.text('مفيش ديون'), findsOneWidget);
    expect(find.text('إجمالي الديون'), findsNothing);
    expect(find.byType(AppSearchBar), findsNothing);
  });

  testWidgets('a row opens its customer\'s statement', (tester) async {
    final cubit = _FakeDebtsCubit(_loaded());
    addTearDown(cubit.close);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => BlocProvider<DebtsCubit>.value(
            value: cubit,
            child: const DebtsView(),
          ),
        ),
        GoRoute(
          path: AppRoutes.customerStatementPath,
          builder: (context, state) => Text('statement ${state.extra}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router));

    await tester.tap(find.text('أحمد سعيد'));
    await tester.pumpAndSettle();

    expect(find.text('statement 12'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(DebtsView), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final nile = sampleStatement(
        customer: sampleCustomer(
          id: 4,
          name: 'شركة النيل للنقل والتوريدات العامة',
          phone: '01122334455',
        ),
        open: [
          sampleDebtInvoice(
            total: const Money.pounds(1234500),
            paid: const Money.pounds(450),
          ),
        ],
      );
      await pump(
        tester,
        DebtsLoaded(
          debtors: [nile, _mohamed, _ahmed],
          matches: [nile, _mohamed, _ahmed],
        ),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  }
}
```

The fake Cubit records `watch` and `search` and pushes states, as `sales_view_test.dart`'s does. The no-match test
types into the real search bar, lets its 400 ms debounce reach the fake, pushes the matching state and checks that
«zzz» is still in the field: it fails if the bar sits at a different place in the list and in «مفيش نتايج». The
320-wide test adds a long company name, a phone and a seven-figure debt, the widest a summary and a row get, in both
languages.

`test/app/routes/app_router_test.dart`: replace

```dart
    expect(find.text('مفيش فواتير في اليوم ده'), findsOneWidget);

    await tester.tap(find.text('بيع جديد'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(NewSaleView), findsOneWidget);
  });
```

with

```dart
    expect(find.text('مفيش فواتير في اليوم ده'), findsOneWidget);

    await tester.tap(find.text('بيع جديد'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(NewSaleView), findsOneWidget);
  });

  testWidgets('the debts tab reads the database and follows a deferred sale', (
    tester,
  ) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('المديونيات'));
    await tester.pumpAndSettle();

    expect(find.text('مفيش ديون'), findsOneWidget);

    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft());
    final product = (await products.getAll()).single;
    await sl<SalesLocalDataSource>().add(
      sampleSaleDraft(
        customerName: 'كريم',
        isDebt: true,
        plate: 'ن ص ق 7310',
        lines: [sampleLine(product: product, qty: 1)],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('كريم'), findsOneWidget);
    expect(find.text('بدون تليفون'), findsOneWidget);
    expect(find.text('فاتورة واحدة'), findsOneWidget);
    expect(find.text('950'), findsNWidgets(2));
  });
```

The file already imports `sl`, `ProductsLocalDataSource`, `SalesLocalDataSource`, `sampleDraft`, `sampleSaleDraft`,
`sampleLine` and `navLabel`, so its imports do not change.

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/debts/view/debts_view_test.dart test/features/debts/view/widgets/debtor_tile_test.dart test/app/routes/app_router_test.dart`
Expected: both new files fail to compile — `lib/features/debts/view/widgets/debtor_tile.dart` does not exist and
`AppRoutes` has no `customerStatementPath`. In the router test the existing tests pass and the new one fails with
`Found 0 widgets with text "مفيش ديون"`: the branch still builds the placeholder, which shows «لسه مفيش حاجة هنا».

- [ ] **Step 3: Create the tile** — `lib/features/debts/view/widgets/debtor_tile.dart`

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/money_text.dart';
import '../../model/statement.dart';
import 'debt_text.dart';

class DebtorTile extends StatelessWidget {
  final Statement statement;
  final VoidCallback onTap;

  const DebtorTile({super.key, required this.statement, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppListTile(
      title: statement.customer.name,
      badge: statement.customer.phone == null
          ? CustomBadge(text: l10n.noPhone, tone: AppTone.neutral)
          : null,
      subtitle: statement.debtorSubtitle(l10n),
      trailing: MoneyText(
        statement.remaining,
        size: MoneySize.sm,
        tone: AppTone.danger,
      ),
      onTap: onTap,
    );
  }
}
```

- [ ] **Step 4: Replace the placeholder** — the whole of `lib/features/debts/view/debts_view.dart` becomes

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
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../view_model/debts_cubit.dart';
import '../view_model/debts_state.dart';
import 'widgets/debtor_tile.dart';

class DebtsView extends StatelessWidget {
  const DebtsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppScaffold(
      title: l10n.navDebts,
      body: BlocBuilder<DebtsCubit, DebtsState>(
        builder: (context, state) => switch (state) {
          DebtsLoading() => const Center(child: CircularProgressIndicator()),
          DebtsError(:final failure) => ScrollableCenter(
            child: CustomErrorView(
              message: failure.localized(l10n),
              onRetry: context.read<DebtsCubit>().watch,
            ),
          ),
          DebtsLoaded(debtors: []) => ScrollableCenter(
            child: CustomEmptyView(
              title: l10n.debtsEmpty,
              icon: AppIcons.debts,
            ),
          ),
          DebtsLoaded() => _Debtors(state: state),
        },
      ),
    );
  }
}

class _Debtors extends StatelessWidget {
  final DebtsLoaded state;

  const _Debtors({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final label = TS.regular12.copyWith(color: scheme.onSurfaceVariant);
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          SectionCard(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.debtsTotal, style: label),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: MoneyText(
                        state.total,
                        size: MoneySize.xl,
                        tone: AppTone.danger,
                      ),
                    ),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(l10n.debtsCustomers, style: label),
                    Text(
                      '${state.count}',
                      style: TS.bold28.copyWith(color: scheme.onSurface),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AppSearchBar(
            hintText: l10n.debtsSearchHint,
            onChanged: context.read<DebtsCubit>().search,
          ),
          if (state.matches.isEmpty)
            CustomEmptyView(title: l10n.noResults, icon: AppIcons.search)
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s8,
              children: [
                Text(l10n.debtsOrder, style: label),
                DividedList(
                  children: [
                    for (final debtor in state.matches)
                      DebtorTile(
                        statement: debtor,
                        onTap: () => context.push(
                          AppRoutes.customerStatementPath,
                          extra: debtor.customer.id,
                        ),
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Add the path and build the branch**

`lib/app/routes/app_routes.dart`: replace

```dart
  static const invoicePath = '/invoice';
```

with

```dart
  static const invoicePath = '/invoice';
  static const customerStatementPath = '/customer-statement';
```

`lib/app/routes/app_router.dart`: replace

```dart
import '../../features/debts/view/debts_view.dart';
```

with

```dart
import '../../features/debts/view/debts_view.dart';
import '../../features/debts/view_model/debts_cubit.dart';
```

and replace

```dart
          _branch('debts', AppRoutes.debtsPath, const DebtsView()),
```

with

```dart
          _branch(
            'debts',
            AppRoutes.debtsPath,
            BlocProvider(
              create: (_) => sl<DebtsCubit>()..watch(),
              child: const DebtsView(),
            ),
          ),
```

- [ ] **Step 6: Run the tests to see them pass**

Run: `flutter test test/features/debts/view/debts_view_test.dart test/features/debts/view/widgets/debtor_tile_test.dart test/app/routes/app_router_test.dart`
Expected: `+29: All tests passed!` (5 tile tests, 8 view tests, 16 router tests, 1 of them new).

Run: `flutter analyze`
Expected: No issues found.

Run: `flutter test`
Expected: All tests passed.

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/debts/view/debts_view.dart lib/features/debts/view/widgets/debtor_tile.dart lib/app/routes test/features/debts/view/debts_view_test.dart test/features/debts/view/widgets/debtor_tile_test.dart test/app/routes/app_router_test.dart
git add lib/features/debts/view/debts_view.dart lib/features/debts/view/widgets/debtor_tile.dart lib/app/routes test/features/debts/view/debts_view_test.dart test/features/debts/view/widgets/debtor_tile_test.dart test/app/routes/app_router_test.dart
git commit -m "Show who owes on the debts tab (06)" -m "The tab lists every debtor by debt under the total and the count, searches by name, phone or open plate, and says «مفيش ديون» or «مفيش نتايج». A customer without a phone carries «بدون تليفون». A row pushes /customer-statement with the customer id; the route arrives with the statement screen." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 9: `StatementCubit`

**Files:**
- Create: `lib/features/debts/view_model/statement_state.dart`, `lib/features/debts/view_model/statement_cubit.dart`
- Modify: `lib/features/debts/debts_di.dart`, `test/features/debts/debts_di_test.dart`
- Test: `test/features/debts/view_model/statement_cubit_test.dart`

No strings change in Tasks 9 and 10: a ViewModel emits states and `Failure`s, never text. The ARB files are not
touched here.

**Interfaces:**
- Consumes: `Stream<Either<Failure, Statement>> DebtsRepository.watchStatement(int customerId)` (Task 4) and
  `Statement` (Task 2); `sampleStatement()` (07's Ahmed, customer 12, remaining 1,300), `sampleToday`
  (`DateTime(2026, 9, 25)`) and `MockDebtsRepository` from `test/support/debts.dart` (Tasks 2 and 4); `initDebts()` as
  Task 7 leaves it, ending in `sl.registerFactory(() => DebtsCubit(repository: sl()));`, and `debts_di_test.dart` as
  Task 7 leaves it, ending in its `DebtsCubit` test.
- Produces:
  - `sealed class StatementState extends Equatable`; `final class StatementLoading` (`const StatementLoading()`);
    `final class StatementLoaded` (`const StatementLoaded({required Statement statement, required DateTime today})`,
    `props: [statement, today]`); `final class StatementError` (`const StatementError({required Failure failure})`,
    `props: [failure]`);
  - `class StatementCubit extends Cubit<StatementState>` with `final DebtsRepository repository;`,
    `final DateTime Function() now;`, `StatementCubit({required this.repository, this.now = DateTime.now}) :
    super(const StatementLoading())`, `void watch(int customerId)` and `close()`;
  - `sl.registerFactory(() => StatementCubit(repository: sl()))` in `initDebts()`.

How it behaves:
- `watch(customerId)` is `ProductsCubit.watch()`: it subscribes to `watchStatement(customerId)`, swaps the
  subscription synchronously and cancels the old one afterwards. The listener returns first when the Cubit closed,
  then emits `StatementLoaded` for a `Right` and `StatementError` for a `Left`. `close()` cancels the subscription.
- `watch` does not emit `StatementLoading` itself, as `ProductsCubit.watch()` does not: a
  retry from `StatementError` (the view's `CustomErrorView` calls `watch(id)` again) keeps the error up until the new
  stream's first event, which Drift sends as soon as it is listened to.
- `today` is read from `now()` inside the listener, on every emission, and cut to the date
  (`DateTime(clock.year, clock.month, clock.day)`, as `SalesCubit._today()` does; `DateUtils.dateOnly` lives in
  `material.dart`, which a ViewModel never imports). A statement left open past midnight keeps yesterday's
  «النهارده» until its next emission (spec D7).
- A `Left` does not end the stream (`guardStream` turns an error into a `Left` and stays subscribed), so the Cubit
  keeps listening after an error, and a later statement on the same stream replaces it.
- `Failure` has no value equality; `StatementError`'s `props` compare it by identity, which is enough for the
  `const DatabaseFailure('x')` the tests use (const instances are canonical).

- [ ] **Step 1: Write the failing test** — `test/features/debts/view_model/statement_cubit_test.dart`

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view_model/statement_cubit.dart';
import 'package:oil/features/debts/view_model/statement_state.dart';

import '../../../support/debts.dart';

void main() {
  late MockDebtsRepository repository;
  late StreamController<Either<Failure, Statement>> statement;
  late DateTime clock;
  late StatementCubit cubit;
  late List<StatementState> states;

  setUp(() {
    repository = MockDebtsRepository();
    statement = StreamController();
    when(
      () => repository.watchStatement(12),
    ).thenAnswer((_) => statement.stream);
    clock = DateTime(2026, 9, 25, 15, 40);
    cubit = StatementCubit(repository: repository, now: () => clock);
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await cubit.close();
    await statement.close();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('starts loading, then shows the statement dated by the clock', () async {
    expect(cubit.state, const StatementLoading());

    cubit.watch(12);
    statement.add(Right(sampleStatement()));
    await settle();

    expect(states, [
      StatementLoaded(statement: sampleStatement(), today: sampleToday),
    ]);
    verify(() => repository.watchStatement(12)).called(1);
  });

  test('a failing stream shows the error', () async {
    cubit.watch(12);
    statement.add(const Left(DatabaseFailure('x')));
    await settle();

    expect(states, [const StatementError(failure: DatabaseFailure('x'))]);
  });

  test('a later statement replaces the error on the same stream', () async {
    cubit.watch(12);
    statement.add(const Left(DatabaseFailure('x')));
    statement.add(Right(sampleStatement()));
    await settle();

    expect(states, [
      const StatementError(failure: DatabaseFailure('x')),
      StatementLoaded(statement: sampleStatement(), today: sampleToday),
    ]);
  });

  test('each emission reads the clock, so a later one moves today', () async {
    cubit.watch(12);
    statement.add(Right(sampleStatement()));
    await settle();

    clock = DateTime(2026, 9, 26, 0, 5);
    final paidOff = sampleStatement(open: const []);
    statement.add(Right(paidOff));
    await settle();

    expect(
      states.last,
      StatementLoaded(statement: paidOff, today: DateTime(2026, 9, 26)),
    );
  });

  test('retry swaps the subscription and drops the old stream', () async {
    final retried = StreamController<Either<Failure, Statement>>();
    addTearDown(retried.close);
    cubit.watch(12);
    statement.add(const Left(DatabaseFailure('x')));
    await settle();
    when(() => repository.watchStatement(12)).thenAnswer((_) => retried.stream);

    cubit.watch(12);
    retried.add(Right(sampleStatement()));
    await settle();

    expect(statement.hasListener, isFalse);
    expect(states, [
      const StatementError(failure: DatabaseFailure('x')),
      StatementLoaded(statement: sampleStatement(), today: sampleToday),
    ]);
  });

  test('close cancels the subscription', () async {
    cubit.watch(12);
    await cubit.close();

    expect(statement.hasListener, isFalse);
  });
}
```

`settle()` lets the Cubit's broadcast stream deliver to `states` (`Future.delayed` is a real timer in a plain
`test`). `states` never holds the initial `StatementLoading`: a Cubit's stream only carries emissions. The clock test
moves `clock` past midnight between two events and passes a statement with nothing open, so a statement that drops to
0 still arrives as `StatementLoaded` with the new day. The retry test re-stubs `watchStatement` before the second
`watch(12)`; `statement.hasListener` turning false proves the first subscription was cancelled.

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/debts/view_model/statement_cubit_test.dart`
Expected: compilation error — `statement_cubit.dart` and `statement_state.dart` do not exist.

- [ ] **Step 3: Implement**

`lib/features/debts/view_model/statement_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/statement.dart';

sealed class StatementState extends Equatable {
  const StatementState();

  @override
  List<Object?> get props => const [];
}

final class StatementLoading extends StatementState {
  const StatementLoading();
}

final class StatementLoaded extends StatementState {
  final Statement statement;
  final DateTime today;

  const StatementLoaded({required this.statement, required this.today});

  @override
  List<Object?> get props => [statement, today];
}

final class StatementError extends StatementState {
  final Failure failure;

  const StatementError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
```

`lib/features/debts/view_model/statement_cubit.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../data/debts_repository.dart';
import '../model/statement.dart';
import 'statement_state.dart';

class StatementCubit extends Cubit<StatementState> {
  final DebtsRepository repository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, Statement>>? _subscription;

  StatementCubit({required this.repository, this.now = DateTime.now})
    : super(const StatementLoading());

  void watch(int customerId) {
    final previous = _subscription;
    _subscription = repository.watchStatement(customerId).listen((result) {
      if (isClosed) return;
      emit(
        result.fold(
          (failure) => StatementError(failure: failure),
          (statement) => StatementLoaded(statement: statement, today: _today()),
        ),
      );
    });
    previous?.cancel();
  }

  DateTime _today() {
    final clock = now();
    return DateTime(clock.year, clock.month, clock.day);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
```

- [ ] **Step 4: Register the factory**

`lib/features/debts/debts_di.dart`: replace

```dart
import 'view_model/debts_cubit.dart';
```

with

```dart
import 'view_model/debts_cubit.dart';
import 'view_model/statement_cubit.dart';
```

and replace the end of the file

```dart
  sl.registerFactory(() => DebtsCubit(repository: sl()));
}
```

with

```dart
  sl.registerFactory(() => DebtsCubit(repository: sl()));
  sl.registerFactory(() => StatementCubit(repository: sl()));
}
```

`test/features/debts/debts_di_test.dart`: replace

```dart
import 'package:oil/features/debts/view_model/debts_cubit.dart';
```

with

```dart
import 'package:oil/features/debts/view_model/debts_cubit.dart';
import 'package:oil/features/debts/view_model/statement_cubit.dart';
```

and replace the end of the file

```dart
    expect(first.repository, same(sl<DebtsRepository>()));
  });
}
```

with

```dart
    expect(first.repository, same(sl<DebtsRepository>()));
  });

  test(
    'every statement gets its own StatementCubit on the shared repository',
    () {
      final first = sl<StatementCubit>();
      final second = sl<StatementCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<DebtsRepository>()));
    },
  );
}
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/debts/view_model/statement_cubit_test.dart test/features/debts/debts_di_test.dart`
Expected: `+9: All tests passed!` (6 Cubit tests; 3 DI tests, 1 of them new).

Run: `flutter analyze`
Expected: No issues found.

Run: `flutter test`
Expected: All tests passed.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/debts/view_model/statement_state.dart lib/features/debts/view_model/statement_cubit.dart lib/features/debts/debts_di.dart test/features/debts/view_model/statement_cubit_test.dart test/features/debts/debts_di_test.dart
git add lib/features/debts/view_model/statement_state.dart lib/features/debts/view_model/statement_cubit.dart lib/features/debts/debts_di.dart test/features/debts/view_model/statement_cubit_test.dart test/features/debts/debts_di_test.dart
git commit -m "Add StatementCubit: one customer's statement, live" -m "watch(id) follows the customer's ledger and stamps each statement with today's date from an injectable clock, so 07's relative days hold in tests. Retry swaps the subscription and close cancels it." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 10: `CollectionCubit`

**Files:**
- Create: `lib/features/debts/view_model/collection_state.dart`, `lib/features/debts/view_model/collection_cubit.dart`
- Modify: `lib/features/debts/debts_di.dart`, `test/features/debts/debts_di_test.dart`
- Test: `test/features/debts/view_model/collection_cubit_test.dart`

**Interfaces:**
- Consumes: `Future<Either<Failure, List<int>>> DebtsRepository.addCollection(int customerId, Money amount)` (Task 4);
  `Statement` (`remaining`, `open`, `customer`), `Allocation` and `List<Allocation> allocate(Money amount,
  List<DebtInvoice> open)` (Task 2); `FieldError.aboveRemaining` (Task 1); sales' `Customer`;
  `DigitsInputFormatter.wholeNumber`; `sampleStatement()` and `MockDebtsRepository` (Tasks 2 and 4); `debts_di.dart`
  and `debts_di_test.dart` as Task 9 leaves them.
- Produces:
  - `enum CollectionStatus { editing, inProgress, saved, failed }`;
  - `final class CollectionState extends Equatable` — `const CollectionState({required Statement statement,
    String amount = '', FieldError? error, CollectionStatus status = CollectionStatus.editing, Failure? failure,
    List<int> closed = const []})`, getters `Money? typed`, `Money? value`, `List<Allocation> allocations`,
    `Money after`, `bool isBusy`, and `copyWith({String? amount, FieldError? Function()? error,
    CollectionStatus? status, Failure? Function()? failure, List<int>? closed})`;
  - `class CollectionCubit extends Cubit<CollectionState>` with `final DebtsRepository repository;`,
    `CollectionCubit({required this.repository})`, `void start(Statement statement)`,
    `void amountChanged(String text)` and `Future<void> submit()`;
  - `sl.registerFactory(() => CollectionCubit(repository: sl()))` in `initDebts()`.

How it behaves (spec "Record a payment (07b)", D10):
- One `final class` state with `copyWith` and a status, as `ExpenseState` is. One field means one `FieldError?`
  rather than `ExpenseState`'s map; `copyWith` takes it, like `failure`, as a `Function()?` so `null` can be written.
  `statement` is fixed for the sheet's life, so `copyWith` does not take it.
- The initial state holds a placeholder: a `const Statement` for `Customer(id: 0, name: '')` with nothing open, paid
  off or paid. It is the cheapest valid `CollectionState` and nothing reads it: the launcher (Task 11) creates the
  Cubit with `..start(statement)` inside `BlocProvider.create`, before the sheet builds. `start` replaces the whole
  state.
- The getters read only the state:
  - `typed` — `DigitsInputFormatter.wholeNumber(amount)` as `Money.pounds`, or null («1,000», «١٠٠٠» and «1000» all
    read 1,000; «1.5» and «12a» read null). The sheet selects the pill equal to it.
  - `value` — `typed` when it is above 0 and at most `statement.remaining`, else null. Equal is valid (D10).
  - `allocations` — `allocate(value, statement.open)` while `value` is non-null, else empty, so `allocate` never sees
    an amount it would throw on.
  - `after` — `statement.remaining − value` (the remaining itself while there is no value; the sheet shows it only
    with one).
  - `isBusy` — `inProgress` or `saved`, an exhaustive switch like `ExpenseState.isBusy`.
- `amountChanged(text)` returns on an unchanged text and otherwise writes the text and clears the error, so typing
  clears «مطلوب» and the rest. Errors appear only on submit, as 02b's amount does.
- `submit()` returns while busy, so a second tap while saving, or after the save, does nothing. It validates in
  order: an empty text → `required`; no whole number above 0 → `invalidNumber`; above the remaining →
  `aboveRemaining`. An error is emitted with `status: editing`. A valid amount emits `inProgress`, calls
  `addCollection(customer.id, value)`, returns if the Cubit closed meanwhile, then emits `saved` with `closed`, or
  `failed` with the failure. The amount and `value` stay, so the sheet pops `value` after `saved` and keeps the field
  after `failed`; a second identical failure still passes through `inProgress` and reaches the listener again.

- [ ] **Step 1: Write the failing test** — `test/features/debts/view_model/collection_cubit_test.dart`

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/view_model/collection_cubit.dart';
import 'package:oil/features/debts/view_model/collection_state.dart';

import '../../../support/debts.dart';

void main() {
  late MockDebtsRepository repository;
  late CollectionCubit cubit;
  late List<CollectionState> states;

  setUpAll(() => registerFallbackValue(Money.zero));

  setUp(() {
    repository = MockDebtsRepository();
    cubit = CollectionCubit(repository: repository)..start(sampleStatement());
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  void answer(Money amount, Either<Failure, List<int>> result) => when(
    () => repository.addCollection(12, amount),
  ).thenAnswer((_) async => result);

  Iterable<CollectionStatus> statuses() => states.map((state) => state.status);

  test('starts on the statement with no amount and no preview', () {
    expect(cubit.state, CollectionState(statement: sampleStatement()));
    expect(cubit.state.value, isNull);
    expect(cubit.state.allocations, isEmpty);
  });

  test('no preview until the amount is valid, and none above it', () {
    for (final text in ['', '0', '12a', '1.5', '1,301']) {
      cubit.amountChanged(text);

      expect(cubit.state.value, isNull, reason: text);
      expect(cubit.state.allocations, isEmpty, reason: text);
    }
  });

  test('1,000 goes 300 to 1042 and 700 to 1057, leaving 300', () {
    cubit.amountChanged('1,000');

    expect(cubit.state.typed, const Money.pounds(1000));
    expect(cubit.state.value, const Money.pounds(1000));
    expect(cubit.state.allocations, const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
      Allocation(saleId: 1057, amount: Money.pounds(700)),
    ]);
    expect(cubit.state.after, const Money.pounds(300));
  });

  test('the whole remaining is valid and closes every open invoice', () {
    cubit.amountChanged('1,300');

    expect(cubit.state.value, const Money.pounds(1300));
    expect(cubit.state.allocations, const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
      Allocation(saleId: 1057, amount: Money.pounds(1000)),
    ]);
    expect(cubit.state.after, Money.zero);
  });

  test(
    'submit asks for an amount, a whole number above 0, within the remaining',
    () async {
      await cubit.submit();
      expect(cubit.state.error, FieldError.required);

      for (final text in ['0', '12a', '1.5']) {
        cubit.amountChanged(text);
        await cubit.submit();
        expect(cubit.state.error, FieldError.invalidNumber, reason: text);
      }

      cubit.amountChanged('1,301');
      await cubit.submit();
      expect(cubit.state.error, FieldError.aboveRemaining);

      verifyNever(() => repository.addCollection(any(), any()));
    },
  );

  test('typing clears the error, and the same text emits nothing', () async {
    await cubit.submit();

    cubit.amountChanged('500');
    cubit.amountChanged('500');
    await settle();

    expect(cubit.state.error, isNull);
    expect(states.where((state) => state.amount == '500'), hasLength(1));
  });

  test('a valid amount saves through inProgress to saved', () async {
    answer(const Money.pounds(1000), const Right([1042]));
    cubit.amountChanged('1,000');

    await cubit.submit();
    await settle();

    verify(
      () => repository.addCollection(12, const Money.pounds(1000)),
    ).called(1);
    expect(
      statuses(),
      containsAllInOrder([CollectionStatus.inProgress, CollectionStatus.saved]),
    );
    expect(cubit.state.closed, [1042]);
    expect(cubit.state.isBusy, isTrue);
  });

  test('the whole remaining saves and reports both invoices closed', () async {
    answer(const Money.pounds(1300), const Right([1042, 1057]));
    cubit.amountChanged('1,300');

    await cubit.submit();

    expect(cubit.state.status, CollectionStatus.saved);
    expect(cubit.state.value, const Money.pounds(1300));
    expect(cubit.state.closed, [1042, 1057]);
  });

  test('a second tap while saving, or after, saves once', () async {
    final saving = Completer<Either<Failure, List<int>>>();
    when(
      () => repository.addCollection(any(), any()),
    ).thenAnswer((_) => saving.future);
    cubit.amountChanged('500');

    final first = cubit.submit();
    await cubit.submit();
    saving.complete(const Right([]));
    await first;
    await cubit.submit();

    verify(() => repository.addCollection(any(), any())).called(1);
  });

  test(
    'a failed save keeps the amount, and a second failure fires again',
    () async {
      answer(const Money.pounds(500), const Left(DatabaseFailure('x')));
      cubit.amountChanged('500');

      await cubit.submit();
      await cubit.submit();
      await settle();

      expect(
        statuses().where((status) => status == CollectionStatus.failed),
        hasLength(2),
      );
      expect(cubit.state.amount, '500');
      expect(cubit.state.failure, isA<DatabaseFailure>());
      expect(cubit.state.isBusy, isFalse);
    },
  );

  test('a save that lands after close emits nothing', () async {
    final saving = Completer<Either<Failure, List<int>>>();
    when(
      () => repository.addCollection(any(), any()),
    ).thenAnswer((_) => saving.future);
    cubit.amountChanged('500');

    final submitting = cubit.submit();
    await cubit.close();
    saving.complete(const Right([]));
    await submitting;

    expect(cubit.state.status, CollectionStatus.inProgress);
  });
}
```

The Cubit is started in `setUp` before `states` subscribes, so `states` holds only what each test causes.
`registerFallbackValue(Money.zero)` serves `any()` in `addCollection(any(), any())`. Review Focus 1 is pinned by
`the whole remaining is valid and closes every open invoice` and `the whole remaining saves and reports both invoices
closed`: «1,300» is a value, splits 300 and 1,000, leaves 0, and the saved state carries `[1042, 1057]` and the
amount the sheet pops. The close test passes only because of `if (isClosed) return;`: bloc 9's `emit` after `close()`
throws `StateError('Cannot emit new states after calling close')`, which would surface from `await submitting`. The
double-tap test passes only because of the `isBusy` guard.

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/debts/view_model/collection_cubit_test.dart`
Expected: compilation error — `collection_cubit.dart` and `collection_state.dart` do not exist.

- [ ] **Step 3: Implement**

`lib/features/debts/view_model/collection_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../model/allocation.dart';
import '../model/statement.dart';

enum CollectionStatus { editing, inProgress, saved, failed }

final class CollectionState extends Equatable {
  final Statement statement;
  final String amount;
  final FieldError? error;
  final CollectionStatus status;
  final Failure? failure;
  final List<int> closed;

  const CollectionState({
    required this.statement,
    this.amount = '',
    this.error,
    this.status = CollectionStatus.editing,
    this.failure,
    this.closed = const [],
  });

  Money? get typed {
    final pounds = DigitsInputFormatter.wholeNumber(amount);
    return pounds == null ? null : Money.pounds(pounds);
  }

  Money? get value {
    final money = typed;
    if (money == null || money.piasters <= 0) return null;
    return money.compareTo(statement.remaining) > 0 ? null : money;
  }

  List<Allocation> get allocations {
    final money = value;
    return money == null ? const [] : allocate(money, statement.open);
  }

  Money get after => statement.remaining - (value ?? Money.zero);

  bool get isBusy => switch (status) {
    CollectionStatus.inProgress || CollectionStatus.saved => true,
    CollectionStatus.editing || CollectionStatus.failed => false,
  };

  CollectionState copyWith({
    String? amount,
    FieldError? Function()? error,
    CollectionStatus? status,
    Failure? Function()? failure,
    List<int>? closed,
  }) {
    return CollectionState(
      statement: statement,
      amount: amount ?? this.amount,
      error: error == null ? this.error : error(),
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
      closed: closed ?? this.closed,
    );
  }

  @override
  List<Object?> get props => [
    statement,
    amount,
    error,
    status,
    failure,
    closed,
  ];
}
```

`lib/features/debts/view_model/collection_cubit.dart`:

```dart
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../sales/model/customer.dart';
import '../data/debts_repository.dart';
import '../model/statement.dart';
import 'collection_state.dart';

class CollectionCubit extends Cubit<CollectionState> {
  final DebtsRepository repository;

  CollectionCubit({required this.repository})
    : super(
        const CollectionState(
          statement: Statement(
            customer: Customer(id: 0, name: ''),
            open: [],
            paidOff: [],
            payments: [],
          ),
        ),
      );

  void start(Statement statement) =>
      emit(CollectionState(statement: statement));

  void amountChanged(String text) {
    if (state.amount == text) return;
    emit(state.copyWith(amount: text, error: () => null));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final error = _validate();
    if (error != null) {
      emit(
        state.copyWith(error: () => error, status: CollectionStatus.editing),
      );
      return;
    }
    emit(state.copyWith(status: CollectionStatus.inProgress));
    final result = await repository.addCollection(
      state.statement.customer.id,
      state.value!,
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: CollectionStatus.failed,
          failure: () => failure,
        ),
        (closed) =>
            state.copyWith(status: CollectionStatus.saved, closed: closed),
      ),
    );
  }

  FieldError? _validate() {
    if (state.amount.trim().isEmpty) return FieldError.required;
    final typed = state.typed;
    if (typed == null || typed.piasters <= 0) return FieldError.invalidNumber;
    if (typed.compareTo(state.statement.remaining) > 0) {
      return FieldError.aboveRemaining;
    }
    return null;
  }
}
```

`state.value!` in `submit` is safe: `_validate` returned null, so `typed` is above 0 and at most the remaining. The
state imports `digits_input_formatter.dart` for `wholeNumber`, as `ExpenseCubit` does; it brings
`package:flutter/services.dart`, not `material.dart`.

- [ ] **Step 4: Register the factory**

`collection_cubit.dart` sorts before `debts_cubit.dart`, so both imports go above it.

`lib/features/debts/debts_di.dart`: replace

```dart
import 'view_model/debts_cubit.dart';
```

with

```dart
import 'view_model/collection_cubit.dart';
import 'view_model/debts_cubit.dart';
```

and replace the end of the file

```dart
  sl.registerFactory(() => StatementCubit(repository: sl()));
}
```

with

```dart
  sl.registerFactory(() => StatementCubit(repository: sl()));
  sl.registerFactory(() => CollectionCubit(repository: sl()));
}
```

`test/features/debts/debts_di_test.dart`: replace

```dart
import 'package:oil/features/debts/view_model/debts_cubit.dart';
```

with

```dart
import 'package:oil/features/debts/view_model/collection_cubit.dart';
import 'package:oil/features/debts/view_model/debts_cubit.dart';
```

and replace the end of the file

```dart
      expect(first.repository, same(sl<DebtsRepository>()));
    },
  );
}
```

with

```dart
      expect(first.repository, same(sl<DebtsRepository>()));
    },
  );

  test(
    'every payment sheet gets its own CollectionCubit on the shared repository',
    () {
      final first = sl<CollectionCubit>();
      final second = sl<CollectionCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.repository, same(sl<DebtsRepository>()));
    },
  );
}
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/debts/view_model/collection_cubit_test.dart test/features/debts/debts_di_test.dart`
Expected: `+15: All tests passed!` (11 Cubit tests; 4 DI tests, 1 of them new).

Run: `flutter analyze`
Expected: No issues found.

Run: `flutter test`
Expected: All tests passed.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/debts/view_model/collection_state.dart lib/features/debts/view_model/collection_cubit.dart lib/features/debts/debts_di.dart test/features/debts/view_model/collection_cubit_test.dart test/features/debts/debts_di_test.dart
git add lib/features/debts/view_model/collection_state.dart lib/features/debts/view_model/collection_cubit.dart lib/features/debts/debts_di.dart test/features/debts/view_model/collection_cubit_test.dart test/features/debts/debts_di_test.dart
git commit -m "Add CollectionCubit: check, preview and save a payment" -m "A payment is whole pounds above 0 and at most what the customer owes; the whole remaining is allowed and closes every open invoice. The preview runs allocate on a valid amount only, submit saves once through addCollection, and a failure keeps the amount." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 11: The payment sheet (07b)

**Files:**
- Create: `lib/features/debts/view/widgets/payment_allocation_preview.dart`,
  `lib/features/debts/view/widgets/collection_sheet.dart`
- Test: `test/features/debts/view/widgets/payment_allocation_preview_test.dart`,
  `test/features/debts/view/widgets/collection_sheet_test.dart`

No strings change: Task 5 added every key the sheet reads, and Task 1 `fieldAboveRemaining`. No DI change: Task 10
registered `CollectionCubit`.

**Interfaces:**
- Consumes: `CollectionCubit`, `CollectionState` (`statement`, `typed`, `value`, `allocations`, `after`, `error`,
  `isBusy`, `status`, `failure`, `closed`) and `CollectionStatus` (Task 10); `Statement`, `DebtInvoice`,
  `Allocation` and `allocate` (Task 2); from `debt_text.dart` (Task 5) `StatementText.recordSubtitle(l10n)`
  («أحمد سعيد · عليه 1,300 ج.م», the name isolated) and `DebtInvoiceText.allocationSubtitle(l10n, languageCode,
  today)` («12 سبتمبر · متبقي 300», the day through `relativeDay`); the keys `recordPayment`, `confirmPayment`,
  `amount`, `currencySymbol`, `payAll(String amount)`, `allocationHeader`, `invoiceTitle(int number)`,
  `allocationCloses`, `allocationLeft(String amount)` and `owesAfterPayment` (Task 5), and the existing
  `genericError`, `databaseError`, `fieldRequired`, `fieldInvalidNumber`, with `fieldAboveRemaining` (Task 1)
  through `FieldError.localized`; the kit's `showAppBottomSheet`, `AppBottomSheet`, `FormFooter`,
  `CustomNumericInput`, `ChoiceChips`, `SummaryRow`, `AppListTile`, `SectionHeader`, `CustomBadge`, `MoneyText`
  and `CustomSnackBar`; `sampleStatement()`, `sampleDebtInvoice()`, `sampleToday` and `MockDebtsRepository`
  (Tasks 2 and 4); `testApp`, `loadAppFonts`, `testLocales` and `settleSnackBar` from `test/support/pump_app.dart`.
- Produces:
  - `typedef CollectionOutcome = ({Money amount, List<int> closed});`
  - `Future<CollectionOutcome?> showCollectionSheet(BuildContext context, {required Statement statement, required
    DateTime today})` — null when the sheet is dismissed;
  - `class PaymentAllocationPreview extends StatelessWidget` — `const PaymentAllocationPreview({super.key, required
    List<DebtInvoice> open, required List<Allocation> allocations, required DateTime today})`.

Layout (frame 07b, spec "Record a payment (07b)"):
- `AppBottomSheet(title: «تسجيل دفعة», subtitle: «أحمد سعيد · عليه 1,300 ج.م», footer: FormFooter(decorated:
  false, «تأكيد الدفعة», isLoading: isBusy))`, as 02b's sheet is.
- `CustomNumericInput` «المبلغ», required, whole pounds, the currency suffix, the error under it, at normal size
  (07b does not emphasize it, where 02b does).
- `ChoiceChips` with no label: «كل المتبقي · 1,300» always, then «500» and «1,000», each only when below the
  remaining (D10). Their values are `Money`, so `selected: state.typed` lights the pill equal to the typed amount,
  however it was entered.
- While `value` is non-null: `PaymentAllocationPreview` and `SummaryRow(«المتبقي عليه بعد الدفعة», after, danger)`,
  0 included.
- `PaymentAllocationPreview`: a borderless panel (`scheme.surface`, the page grey, on the white sheet;
  `AppRadii.button`; `AppSpacing.s12`) with `SectionHeader(«التوزيع · الأقدم الأول»)` and one row per allocation,
  divided by `Divider()`. Each row is `AppListTile(title: «فاتورة 1042», subtitle: «12 سبتمبر · متبقي 300»)` whose
  end-aligned trailing column holds the amount (`MoneyText` inline, `TS.bold15`, success) over the success badge
  «هتتقفل» when the allocation equals the invoice's remaining, else «يفضل 300 ج.م» (`TS.regular12`, danger colour).
  `DividedList` is not used: it is a bordered `SectionCard`.

How it behaves:
- `showCollectionSheet` is `showExpenseSheet`'s shape: `showAppBottomSheet<CollectionOutcome>` around a
  `BlocProvider(create: (_) => sl<CollectionCubit>()..start(statement))`; the launcher is the `BlocProvider` boundary
  where `sl` may be called (`architecture.md`). `today` goes to the private sheet widget, not the Cubit: only the
  preview's relative days read it.
- The State owns the amount controller; its listener calls `amountChanged` on every change. A pill writes
  `DigitsInputFormatter.grouped('${amount.piasters ~/ 100}')` into the controller, because an input formatter only
  sees typing; the listener then feeds the grouped text to the Cubit.
- The `BlocBuilder` rebuilds on `statement`, `typed`, `error` and `isBusy`. Unlike 02b's sheet, whose `buildWhen`
  leaves the amount to the controller, the pills, the preview and the summary all derive from `typed` (and the
  statement): «1000» becoming «1,000» changes nothing they show, a new number changes all three.
- A `BlocListener` on `status`: `saved` pops `(amount: state.value!, closed: state.closed)`; `failed` shows
  `failure.localized(l10n)` in `CustomSnackBar.showError` and the sheet stays, amount kept. The caller (Task 12)
  shows the success snackbar from the outcome; the streams redraw 06, 07 and 02.
- Row *i* of the preview pairs `open[i]` with `allocations[i]` (`allocate` rule 3: the allocations are a prefix of
  `open`), so an invoice the payment does not reach has no row. Each row sits in `MergeSemantics`, one screen-reader
  stop, as `SummaryRow` is; it has no tap.

- [ ] **Step 1: Write the failing tests**

`test/features/debts/view/widgets/payment_allocation_preview_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/model/debt_invoice.dart';
import 'package:oil/features/debts/view/widgets/payment_allocation_preview.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';

final _open = sampleStatement().open;

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Widget preview(
    Money amount, {
    List<DebtInvoice>? open,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(
      width: 280,
      child: PaymentAllocationPreview(
        open: open ?? _open,
        allocations: allocate(amount, open ?? _open),
        today: sampleToday,
      ),
    ),
    locale: locale,
    textScale: textScale,
  );

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  testWidgets('1,000 closes 1042 with 300 and leaves 300 on 1057 after 700', (
    tester,
  ) async {
    await tester.pumpWidget(preview(const Money.pounds(1000)));

    expect(find.text('التوزيع · الأقدم الأول'), findsOneWidget);
    expect(find.text('فاتورة 1042'), findsOneWidget);
    expect(find.text('12 سبتمبر · متبقي 300'), findsOneWidget);
    expect(colorOf(tester, '300 ج.م'), AppColors.green700);
    expect(find.text('هتتقفل'), findsOneWidget);
    expect(find.text('فاتورة 1057'), findsOneWidget);
    expect(find.text('20 سبتمبر · متبقي 1,000'), findsOneWidget);
    expect(colorOf(tester, '700 ج.م'), AppColors.green700);
    expect(colorOf(tester, 'يفضل 300 ج.م'), AppColors.red700);
    expect(find.byType(Divider), findsOneWidget);

    final panel = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(PaymentAllocationPreview),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = panel.decoration! as BoxDecoration;
    expect(decoration.color, lightColorScheme.surface);
    expect(decoration.border, isNull);
  });

  testWidgets('an invoice the payment does not reach is left out', (
    tester,
  ) async {
    await tester.pumpWidget(preview(const Money.pounds(200)));

    expect(find.byType(AppListTile), findsOneWidget);
    expect(find.text('فاتورة 1042'), findsOneWidget);
    expect(find.text('200 ج.م'), findsOneWidget);
    expect(find.text('يفضل 100 ج.م'), findsOneWidget);
    expect(find.text('فاتورة 1057'), findsNothing);
    expect(find.byType(Divider), findsNothing);
  });

  testWidgets('an invoice from today reads «النهارده»', (tester) async {
    await tester.pumpWidget(
      preview(
        const Money.pounds(300),
        open: [sampleDebtInvoice(createdAt: sampleToday)],
      ),
    );

    expect(find.text('النهارده · متبقي 300'), findsOneWidget);
    expect(find.text('هتتقفل'), findsOneWidget);
  });

  testWidgets('a row reads as one node', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(preview(const Money.pounds(1000)));

    expect(
      tester.getSemantics(find.byType(AppListTile).last).label,
      allOf(
        contains('فاتورة 1057'),
        contains('700 جنيه'),
        contains('يفضل 300 ج.م'),
      ),
    );
    semantics.dispose();
  });

  testWidgets('English', (tester) async {
    await tester.pumpWidget(
      preview(const Money.pounds(1000), locale: AppLocales.english),
    );

    expect(find.text('Allocation · oldest first'), findsOneWidget);
    expect(find.text('Invoice 1042'), findsOneWidget);
    expect(find.text('12 September · 300 left'), findsOneWidget);
    expect(find.text('Closes'), findsOneWidget);
    expect(find.text('700 EGP'), findsOneWidget);
    expect(find.text('300 EGP left'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets(
      'holds in a 320-wide sheet at 1.3x text, ${locale.languageCode}',
      (tester) async {
        await tester.pumpWidget(
          preview(const Money.pounds(1000), locale: locale, textScale: 1.3),
        );

        expect(tester.takeException(), isNull);
      },
    );
  }
}
```

`test/features/debts/view/widgets/collection_sheet_test.dart`:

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
import 'package:oil/core/widgets/custom_numeric_input.dart';
import 'package:oil/core/widgets/summary_row.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/widgets/collection_sheet.dart';
import 'package:oil/features/debts/view/widgets/payment_allocation_preview.dart';
import 'package:oil/features/debts/view_model/collection_cubit.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';

final _field = find.descendant(
  of: find.byType(CustomNumericInput),
  matching: find.byType(TextField),
);

Finder _after(String amount) =>
    find.descendant(of: find.byType(SummaryRow), matching: find.text(amount));

void main() {
  late MockDebtsRepository repository;
  late List<CollectionOutcome?> outcomes;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
    registerFallbackValue(Money.zero);
  });

  setUp(() async {
    repository = MockDebtsRepository();
    outcomes = [];
    await sl.reset();
    sl.registerFactory(() => CollectionCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    Statement? statement,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => outcomes.add(
              await showCollectionSheet(
                context,
                statement: statement ?? sampleStatement(),
                today: sampleToday,
              ),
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

  void answer(Money amount, Either<Failure, List<int>> result) => when(
    () => repository.addCollection(12, amount),
  ).thenAnswer((_) async => result);

  String amountText(WidgetTester tester) =>
      tester.widget<TextField>(_field).controller!.text;

  bool selected(WidgetTester tester, String pill) =>
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, pill)).selected;

  testWidgets('shows who pays and what they owe, with no preview yet', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('تسجيل دفعة'), findsOneWidget);
    expect(find.text('\u2068أحمد سعيد\u2069 · عليه 1,300 ج.م'), findsOneWidget);
    expect(find.text('المبلغ'), findsOneWidget);
    expect(find.text('كل المتبقي · 1,300'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);
    expect(find.text('1,000'), findsOneWidget);
    expect(find.text('تأكيد الدفعة'), findsOneWidget);
    expect(find.byType(PaymentAllocationPreview), findsNothing);
    expect(find.byType(SummaryRow), findsNothing);
  });

  testWidgets('a pill fills the amount grouped and previews the split', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('1,000'));
    await tester.pump();

    expect(amountText(tester), '1,000');
    expect(selected(tester, '1,000'), isTrue);
    expect(selected(tester, '500'), isFalse);
    expect(find.text('12 سبتمبر · متبقي 300'), findsOneWidget);
    expect(find.text('هتتقفل'), findsOneWidget);
    expect(find.text('20 سبتمبر · متبقي 1,000'), findsOneWidget);
    expect(find.text('يفضل 300 ج.م'), findsOneWidget);
    expect(find.text('المتبقي عليه بعد الدفعة'), findsOneWidget);
    expect(_after('300'), findsOneWidget);
  });

  testWidgets('typing 1000 groups it and selects the 1,000 pill', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(_field, '1000');
    await tester.pump();

    expect(amountText(tester), '1,000');
    expect(selected(tester, '1,000'), isTrue);
    expect(find.byType(PaymentAllocationPreview), findsOneWidget);
  });

  testWidgets(
    'all of the remaining closes both invoices, leaves 0 and pops the outcome',
    (tester) async {
      answer(const Money.pounds(1300), const Right([1042, 1057]));
      await open(tester);

      await tester.tap(find.text('كل المتبقي · 1,300'));
      await tester.pump();

      expect(amountText(tester), '1,300');
      expect(selected(tester, 'كل المتبقي · 1,300'), isTrue);
      expect(find.text('هتتقفل'), findsNWidgets(2));
      expect(_after('0'), findsOneWidget);

      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pumpAndSettle();

      verify(
        () => repository.addCollection(12, const Money.pounds(1300)),
      ).called(1);
      expect(outcomes.single?.amount, const Money.pounds(1300));
      expect(outcomes.single?.closed, [1042, 1057]);
      expect(find.text('تسجيل دفعة'), findsNothing);
    },
  );

  testWidgets('saving part of it pops the amount and the invoice it closed', (
    tester,
  ) async {
    answer(const Money.pounds(1000), const Right([1042]));
    await open(tester);

    await tester.enterText(_field, '1000');
    await tester.tap(find.text('تأكيد الدفعة'));
    await tester.pumpAndSettle();

    expect(outcomes.single?.amount, const Money.pounds(1000));
    expect(outcomes.single?.closed, [1042]);
  });

  testWidgets('a pill shows only below what the customer owes', (tester) async {
    await open(
      tester,
      statement: sampleStatement(
        open: [sampleDebtInvoice(total: const Money.pounds(1200))],
      ),
    );

    expect(find.text('كل المتبقي · 1,000'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);
    expect(find.text('1,000'), findsNothing);
    expect(find.byType(ChoiceChip), findsNWidgets(2));
  });

  testWidgets('owing under 500 leaves only «كل المتبقي»', (tester) async {
    await open(tester, statement: sampleStatement(open: [sampleDebtInvoice()]));

    expect(find.text('كل المتبقي · 300'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsOneWidget);
  });

  testWidgets(
    'confirming asks for an amount, then refuses more than the remaining',
    (tester) async {
      await open(tester);

      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pump();
      expect(find.text('مطلوب'), findsOneWidget);

      await tester.enterText(_field, '1301');
      await tester.pump();
      expect(find.text('مطلوب'), findsNothing);
      expect(find.byType(PaymentAllocationPreview), findsNothing);

      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pump();
      expect(find.text('أكبر من المتبقي عليه'), findsOneWidget);
      expect(find.text('تسجيل دفعة'), findsOneWidget);
      verifyNever(() => repository.addCollection(any(), any()));
    },
  );

  testWidgets('a failed save shows the failure and stays open', (tester) async {
    answer(const Money.pounds(500), const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.tap(find.text('500'));
    await tester.tap(find.text('تأكيد الدفعة'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('تسجيل دفعة'), findsOneWidget);
    expect(amountText(tester), '500');
    expect(outcomes, isEmpty);
    await settleSnackBar(tester);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final arabic = locale.languageCode == 'ar';
      await open(tester, locale: locale, textScale: 1.3);
      await tester.tap(
        find.text(arabic ? 'كل المتبقي · 1,300' : 'All of it · 1,300'),
      );
      await tester.pump();

      expect(find.text(arabic ? 'هتتقفل' : 'Closes'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }
}
```

Test mechanics:
- The sheet test registers the `CollectionCubit` factory itself over a mocked repository, as the expense sheet's test
  does, and needs no database. `initializeDateFormatting()` is for the preview's «12 سبتمبر».
- `_after` scopes «300» and «0» to the `SummaryRow`: frame 07b also shows «300 ج.م» (the amount 1042 receives) and
  «يفضل 300 ج.م». The `SummaryRow`'s `MoneyText` is not inline, so its amount is a `Text` of its own.
- The subtitle literal writes U+2068/U+2069 (`AppFormat.isolate`'s marks) as the escapes `\u2068` and `\u2069`: raw marks in a
  literal trip the analyzer's `text_direction_code_point_in_literal`.
- `find.text` also finds `EditableText`, so after a pill fills the field «1,000» is found twice; the tests read the
  field through `amountText` and the pill through `selected`, which reads the kit's inner `ChoiceChip`.
- Review Focus 1 is pinned by `all of the remaining closes both invoices, leaves 0 and pops the outcome`: the
  «كل المتبقي · 1,300» pill fills «1,300», selects itself, shows «هتتقفل» twice and a 0 summary, saves 1,300 and pops
  `[1042, 1057]`.
- `a pill shows only below what the customer owes` owes exactly 1,000 (one invoice of 1,200 with 200 paid): «1,000»
  is not below, so only «كل المتبقي · 1,000» and «500» show.

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/debts/view/widgets/payment_allocation_preview_test.dart test/features/debts/view/widgets/collection_sheet_test.dart`
Expected: both files fail to compile — `payment_allocation_preview.dart` and `collection_sheet.dart` do not exist.

- [ ] **Step 3: Implement the preview** — `lib/features/debts/view/widgets/payment_allocation_preview.dart`

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/section_header.dart';
import '../../model/allocation.dart';
import '../../model/debt_invoice.dart';
import 'debt_text.dart';

class PaymentAllocationPreview extends StatelessWidget {
  final List<DebtInvoice> open;
  final List<Allocation> allocations;
  final DateTime today;

  const PaymentAllocationPreview({
    super.key,
    required this.open,
    required this.allocations,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: context.l10n.allocationHeader),
          for (final (index, allocation) in allocations.indexed) ...[
            if (index > 0) const Divider(),
            _AllocationRow(
              invoice: open[index],
              amount: allocation.amount,
              today: today,
            ),
          ],
        ],
      ),
    );
  }
}

class _AllocationRow extends StatelessWidget {
  final DebtInvoice invoice;
  final Money amount;
  final DateTime today;

  const _AllocationRow({
    required this.invoice,
    required this.amount,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final left = invoice.remaining - amount;
    return MergeSemantics(
      child: AppListTile(
        title: l10n.invoiceTitle(invoice.id),
        subtitle: invoice.allocationSubtitle(l10n, context.locale, today),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpacing.s2,
          children: [
            MoneyText(amount, tone: AppTone.success, inlineStyle: TS.bold15),
            if (left.isZero)
              CustomBadge(text: l10n.allocationCloses, tone: AppTone.success)
            else
              Text(
                l10n.allocationLeft(AppFormat.money(left)),
                style: TS.regular12.copyWith(
                  color: AppTone.danger.colors.color,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Implement the sheet** — `lib/features/debts/view/widgets/collection_sheet.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/choice_chips.dart';
import '../../../../core/widgets/custom_numeric_input.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../model/statement.dart';
import '../../view_model/collection_cubit.dart';
import '../../view_model/collection_state.dart';
import 'debt_text.dart';
import 'payment_allocation_preview.dart';

typedef CollectionOutcome = ({Money amount, List<int> closed});

const _presets = [Money.pounds(500), Money.pounds(1000)];

Future<CollectionOutcome?> showCollectionSheet(
  BuildContext context, {
  required Statement statement,
  required DateTime today,
}) {
  return showAppBottomSheet<CollectionOutcome>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<CollectionCubit>()..start(statement),
      child: _CollectionSheet(today: today),
    ),
  );
}

class _CollectionSheet extends StatefulWidget {
  final DateTime today;

  const _CollectionSheet({required this.today});

  @override
  State<_CollectionSheet> createState() => _CollectionSheetState();
}

class _CollectionSheetState extends State<_CollectionSheet> {
  late final TextEditingController _amount;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<CollectionCubit>();
    _amount = TextEditingController()
      ..addListener(() => cubit.amountChanged(_amount.text));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<CollectionCubit>();
    return BlocListener<CollectionCubit, CollectionState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case CollectionStatus.saved:
            Navigator.of(
              context,
            ).pop((amount: state.value!, closed: state.closed));
          case CollectionStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case CollectionStatus.editing || CollectionStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<CollectionCubit, CollectionState>(
        buildWhen: (previous, current) =>
            previous.statement != current.statement ||
            previous.typed != current.typed ||
            previous.error != current.error ||
            previous.isBusy != current.isBusy,
        builder: (context, state) {
          final statement = state.statement;
          final remaining = statement.remaining;
          return AppBottomSheet(
            title: l10n.recordPayment,
            subtitle: statement.recordSubtitle(l10n),
            footer: FormFooter(
              decorated: false,
              onPrimary: cubit.submit,
              primaryLabel: l10n.confirmPayment,
              isLoading: state.isBusy,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                CustomNumericInput(
                  label: l10n.amount,
                  controller: _amount,
                  isRequired: true,
                  allowDecimal: false,
                  suffix: l10n.currencySymbol,
                  errorText: state.error?.localized(l10n),
                ),
                ChoiceChips(
                  options: [
                    (remaining, l10n.payAll(AppFormat.money(remaining))),
                    for (final preset in _presets)
                      if (preset.compareTo(remaining) < 0)
                        (preset, AppFormat.money(preset)),
                  ],
                  selected: state.typed,
                  onSelected: (amount) => _amount.text =
                      DigitsInputFormatter.grouped('${amount.piasters ~/ 100}'),
                ),
                if (state.value != null) ...[
                  PaymentAllocationPreview(
                    open: statement.open,
                    allocations: state.allocations,
                    today: widget.today,
                  ),
                  SummaryRow(
                    label: l10n.owesAfterPayment,
                    amount: state.after,
                    tone: AppTone.danger,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
```

`ChoiceChips` infers `Money` from its options, so its type argument and the `onSelected` parameter's type are left
out. `_presets` are the frame's fixed pills; `AppFormat.money` labels them «500» and «1,000».

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/debts/view/widgets/payment_allocation_preview_test.dart test/features/debts/view/widgets/collection_sheet_test.dart`
Expected: `+18: All tests passed!` (7 preview tests, 11 sheet tests).

Run: `flutter analyze`
Expected: No issues found.

Run: `flutter test`
Expected: All tests passed.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/debts/view/widgets/payment_allocation_preview.dart lib/features/debts/view/widgets/collection_sheet.dart test/features/debts/view/widgets/payment_allocation_preview_test.dart test/features/debts/view/widgets/collection_sheet_test.dart
git add lib/features/debts/view/widgets/payment_allocation_preview.dart lib/features/debts/view/widgets/collection_sheet.dart test/features/debts/view/widgets/payment_allocation_preview_test.dart test/features/debts/view/widgets/collection_sheet_test.dart
git commit -m "Add the payment sheet (07b) and its allocation preview" -m "The sheet takes a whole-pound amount, offers «كل المتبقي», 500 and 1,000 below what the customer owes, previews the split oldest first and what stays owed, and pops the amount and the invoices it closed." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 12: The statement (07, 07c) and `/customer-statement`

**Files:**
- Create: `lib/features/debts/view/widgets/deferred_invoice_card.dart`, `lib/features/debts/view/statement_view.dart`
- Modify: `lib/app/routes/app_router.dart`
- Test: `test/features/debts/view/widgets/deferred_invoice_card_test.dart` (new),
  `test/features/debts/view/statement_view_test.dart` (new), `test/app/routes/app_router_test.dart` (extend)

**Interfaces:**
- Consumes: `DebtInvoice` (`id`, `createdAt`, `plate`, `total`, `paid`, `latest`, `remaining`), `Allocation`,
  `Statement` (`customer`, `open`, `paidOff`, `payments`, `remaining`) (Task 2); `StatementCubit` (`repository`,
  `now`, `watch(int)`), `StatementLoading`, `StatementLoaded(statement:, today:)`, `StatementError(failure:)`
  (Task 9); `CollectionCubit(repository:)` (Task 10); `showCollectionSheet(context, statement:, today:)` and
  `CollectionOutcome` (Task 11); from `debt_text.dart` (Task 5) `StatementText.lastPaymentText`,
  `DebtInvoiceText.footer` and `.paidOffSubtitle`, `PaymentText.title` and `.allocationsLine`, and
  `collectionMessage`; the keys `statementTitle`, `callCustomer`, `statementOwes`, `openInvoiceCount`,
  `recordPayment`, `allocationRule`, `openInvoicesHeader`, `plateLabel`, `invoiceRemaining`, `paidOffHeader`,
  `paymentsHeader`, `saleBadgePaidOff` (Task 5) and the existing `invoiceTitle`, `total`, `invoicePaid`;
  `AppFormat.dayMonthYear` and `launchExternalUri` (Task 1); `AppRoutes.customerStatementPath`, the debts branch
  and its `debts_cubit.dart` import in `app_router.dart` (Task 8); `initDebts()` in `initializeDependencies` (Task 4);
  `sampleToday`, `sampleDebtInvoice`, `samplePayment`, `sampleStatement`, `MockDebtsRepository` from
  `test/support/debts.dart` (Tasks 2 and 4); `sampleCustomer`, `sampleSaleDraft`, `sampleLine`, `sampleDraft`,
  `testApp`, `testRouterApp`, `loadAppFonts`, `testLocales`, `settleSnackBar`, `expectMeetsGuidelines`,
  `navLabel` and `initTestDependencies` from `test/support/`; the kit's `AppScaffold`, `CardContainer`,
  `SectionCard`, `SectionHeader`, `DividedList`, `AppListTile(showChevron:)`, `MetricTile(style: filled)`,
  `MoneyText(size: xxl)`, `CustomBadge`, `CustomElevatedButton`, `CustomIconButton`, `CustomErrorView`,
  `ScrollableCenter`, `CustomSnackBar`.
- Produces: `class DeferredInvoiceCard extends StatelessWidget` (`const DeferredInvoiceCard({Key? key, required DebtInvoice invoice, required DateTime today, required VoidCallback onTap})`)
  with a private `_PaymentProgressBar`; `class StatementView extends StatelessWidget`
  (`const StatementView({Key? key, required int id})`, reads `StatementCubit` from context); the root route
  `AppRoutes.customerStatementPath`, which takes the customer id as an `int` in `state.extra`, redirects to
  `AppRoutes.debtsPath` when `extra` is not an `int`, and builds
  `BlocProvider(create: (_) => sl<StatementCubit>()..watch(id), child: StatementView(id: id))`. 06's rows (Task 8)
  now land on a real screen.

Layout (spec "Customer statement (07, 07c)"):
- `AppScaffold` in every state: the title is «كشف حساب» until a statement arrives, then the customer's name; the
  subtitle is the phone; `actions` holds `CustomIconButton(icon: AppIcons.phone, tooltip: l10n.callCustomer)`
  («اتصال») only with a phone. The kit's defaults are the spec's soft style and info tone, so neither is passed. The
  phone stands alone in the subtitle, so it is not isolated; inside 06's subtitle it is (Task 5).
- Loading: a spinner. Error: `CustomErrorView` with the localized failure; retry calls `watch(id)`.
- Loaded, one `SingleChildScrollView` with `AppSpacing.s12` between blocks:
  1. The summary `SectionCard` holds a `Wrap(spaceBetween)` of «المتبقي عليه» over the red `MoneyText(xxl)` (0
     included) in a `FittedBox`, and at its end `openInvoiceCount` (`TS.medium12`) over «آخر دفعة …» (`TS.regular12`,
     only with a payment). Under the `Wrap`, inside the same card: «+ تسجيل دفعة» (`ButtonSize.xl`, full width) while
     the remaining is above 0, then the centred grey `allocationRule` caption while two or more invoices are open.
     The frame is not in the repo; the spec lists the button and the caption under block 1, so they sit in the
     summary card.
  2. «الفواتير المفتوحة» (`SectionHeader`), then one `DeferredInvoiceCard` per open invoice, oldest first.
  3. «فواتير خالصة», then a `DividedList` of chevronless `AppListTile`s: «فاتورة 1042», «12 سبتمبر 2026 · لوحة …»,
     a success «خالصة» badge; a tap opens the invoice.
  4. «سجل الدفعات», then a `DividedList` of `AppListTile`s with no tap: «1,000 ج.م · النهارده» over
     «300 على 1042 · 700 على 1057».
  Each block shows only when it has rows, so a statement at 0 keeps the summary, «فواتير خالصة» and the history.
- `DeferredInvoiceCard` is a `CardContainer(onTap:)`, padded `AppSpacing.s14`: «فاتورة 1042» (`TS.bold15`) over
  «12 سبتمبر 2026» (grey) beside a neutral «لوحة …» badge; three `Expanded` `MetricTile(style: filled, value:)`
  tiles — «الإجمالي» untoned, «المدفوع» success, «المتبقي» danger — whose values are bare numbers; the bar; the grey
  footer from `DebtInvoiceText.footer`. The plate inside «لوحة {plate}» goes through `AppFormat.isolate`, as Task 5's
  `paidOffSubtitle` does, so the tests match `'لوحة \u2068س ب ع 2190\u2069'`.
- `_PaymentProgressBar` is `LinearProgressIndicator(value: paid ÷ total, minHeight: 6, color:
  AppTone.success.colors.color, borderRadius: BorderRadius.circular(AppRadii.pill))` in `ExcludeSemantics`: the
  tiles already say the amounts. Flutter 3.44.6 keeps `year2023: true` by default, so there is no track gap and no
  stop dot; `borderRadius` rounds the track and the fill, and the track colour is the theme's `linearTrackColor`
  (`grey200`). A total is never 0 (spec "Numbers"), so the division is safe.

How it behaves:
- `StatementView` stays a `StatelessWidget`. «تسجيل دفعة» calls the top-level `_record(context, state)`, as
  `SalesView` calls `_openExpense`: it awaits `showCollectionSheet(context, statement:, today:)` and, on a non-null
  outcome and a mounted context, shows `CustomSnackBar.showSuccess` with `collectionMessage(l10n, amount, closed)`.
  Each new `StatementLoaded` updates `_StatementBody` in place (same type, same slot), so the context the sheet was
  opened from is still mounted when it returns, and the stream, not a pop result, redraws the screen.
- A card and a paid-off row push `AppRoutes.invoicePath` with the sale id; history rows have no `onTap`, so they
  have no ink and no button semantics.
- `CardContainer(onTap:)` merges the card into one button node with an `InkWell`, so the whole card is one stop.

What `url_launcher` does under `flutter test` (read from `url_launcher_platform_interface` 2.3.2 and run in this
repo with `url_launcher` 6.3.3 resolved from `^6.3.2`): widget tests do not run the Dart plugin registrant, so
`UrlLauncherPlatform.instance` is `MethodChannelUrlLauncher`. `launchUrl(Uri(scheme: 'tel', path: '01012345678'),
mode: LaunchMode.externalApplication)` sends `launch` on `plugins.flutter.io/url_launcher` with
`{url: tel:01012345678, useSafariVC: false, useWebView: false, enableJavaScript: true, enableDomStorage: true,
universalLinksOnly: false, headers: {}}` and returns the handler's `bool`; a `false` reply makes Task 1's
`launchExternalUri` show the generic error. The binding clears the mock handler after each test.

The route, on go_router 18.0.0, works as `/invoice`'s does (Task 6 of the invoice plan): the route-level
`redirect` sees `state.extra`, a `go` without an `int` lands on `/debts` with the debts tab selected, and a `push`
without one stacks the debts tab instead of crashing in `state.extra as int`.

`app_router.dart` is edited after Task 8, which added `import '../../features/debts/view_model/debts_cubit.dart';`
right after the `debts_view.dart` import and built the debts branch; the import block below is the one Task 8
leaves. The router test's new block goes in front of `  void stubPrinting() {`, a line no other task edits, so it
applies wherever Task 8 put its own test; its two new imports anchor on single lines Task 8 does not change.

- [ ] **Step 1: Write the failing card test** — `test/features/debts/view/widgets/deferred_invoice_card_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/debt_invoice.dart';
import 'package:oil/features/debts/view/widgets/deferred_invoice_card.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';

final _partlyPaid = sampleDebtInvoice(
  latest: (amount: const Money.pounds(200), paidAt: DateTime(2026, 9, 15, 11)),
);
final _unpaid = sampleDebtInvoice(
  id: 1057,
  createdAt: DateTime(2026, 9, 20, 10),
  plate: 'ط م ر 441',
  total: const Money.pounds(1000),
  paid: Money.zero,
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Widget card(
    DebtInvoice invoice, {
    VoidCallback? onTap,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(
      width: 288,
      child: DeferredInvoiceCard(
        invoice: invoice,
        today: sampleToday,
        onTap: onTap ?? () {},
      ),
    ),
    locale: locale,
    textScale: textScale,
  );

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  LinearProgressIndicator bar(WidgetTester tester) =>
      tester.widget(find.byType(LinearProgressIndicator));

  testWidgets(
    'shows the number, the sale date, the plate, the amounts and the latest payment',
    (tester) async {
      await tester.pumpWidget(card(_partlyPaid));

      expect(find.text('فاتورة 1042'), findsOneWidget);
      expect(find.text('12 سبتمبر 2026'), findsOneWidget);
      expect(find.text('لوحة \u2068س ب ع 2190\u2069'), findsOneWidget);
      expect(find.text('الإجمالي'), findsOneWidget);
      expect(find.text('500'), findsOneWidget);
      expect(find.text('المدفوع'), findsOneWidget);
      expect(colorOf(tester, '200'), AppTone.success.colors.color);
      expect(find.text('المتبقي'), findsOneWidget);
      expect(colorOf(tester, '300'), AppTone.danger.colors.color);
      expect(find.text('دفعة 200 ج.م · 15 سبتمبر'), findsOneWidget);
      expect(find.byIcon(AppIcons.forward), findsNothing);
    },
  );

  testWidgets('the bar fills to the paid share in green, unread', (
    tester,
  ) async {
    await tester.pumpWidget(card(_partlyPaid));

    expect(bar(tester).value, 0.4);
    expect(bar(tester).minHeight, 6);
    expect(bar(tester).color, AppTone.success.colors.color);
    expect(
      find.ancestor(
        of: find.byType(LinearProgressIndicator),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
  });

  testWidgets('an unpaid invoice has an empty bar and no payment yet', (
    tester,
  ) async {
    await tester.pumpWidget(card(_unpaid));

    expect(find.text('فاتورة 1057'), findsOneWidget);
    expect(find.text('20 سبتمبر 2026'), findsOneWidget);
    expect(find.text('1,000'), findsNWidgets(2));
    expect(find.text('0'), findsOneWidget);
    expect(find.text('لسه مفيش دفعات'), findsOneWidget);
    expect(bar(tester).value, 0);
  });

  testWidgets('a payment made today reads «النهارده»', (tester) async {
    await tester.pumpWidget(
      card(
        sampleDebtInvoice(
          id: 1057,
          total: const Money.pounds(1000),
          paid: const Money.pounds(700),
          latest: (
            amount: const Money.pounds(700),
            paidAt: DateTime(2026, 9, 25, 14, 5),
          ),
        ),
      ),
    );

    expect(find.text('دفعة 700 ج.م · النهارده'), findsOneWidget);
  });

  testWidgets('the whole card is one button that opens the invoice', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(card(_partlyPaid, onTap: () => taps++));

    await tester.tap(find.text('دفعة 200 ج.م · 15 سبتمبر'));

    expect(taps, 1);
    expect(
      tester.getSemantics(find.text('فاتورة 1042')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await expectMeetsGuidelines(tester);
    handle.dispose();
  });

  testWidgets('reads in English', (tester) async {
    await tester.pumpWidget(card(_partlyPaid, locale: AppLocales.english));

    expect(find.text('Invoice 1042'), findsOneWidget);
    expect(find.text('12 September 2026'), findsOneWidget);
    expect(find.text('Plate \u2068س ب ع 2190\u2069'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Remaining'), findsOneWidget);
    expect(find.text('Paid 200 EGP · 15 September'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      await tester.pumpWidget(
        card(
          sampleDebtInvoice(
            id: 104257,
            total: const Money.pounds(123450),
            paid: const Money.pounds(45000),
            latest: (
              amount: const Money.pounds(45000),
              paidAt: DateTime(2026, 9, 15, 11),
            ),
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

`sampleToday` is 25 September 2026, so the 15 September payment reads «15 سبتمبر» and one at 14:05 on the 25th
reads «النهارده». `1,000` shows twice on the unpaid card: the total and the remaining.

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/debts/view/widgets/deferred_invoice_card_test.dart`
Expected: compilation fails — `lib/features/debts/view/widgets/deferred_invoice_card.dart` does not exist.

- [ ] **Step 3: Implement** — `lib/features/debts/view/widgets/deferred_invoice_card.dart`

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/card_container.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/metric_tile.dart';
import '../../model/debt_invoice.dart';
import 'debt_text.dart';

class DeferredInvoiceCard extends StatelessWidget {
  final DebtInvoice invoice;
  final DateTime today;
  final VoidCallback onTap;

  const DeferredInvoiceCard({
    super.key,
    required this.invoice,
    required this.today,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final grey = TS.regular12.copyWith(color: scheme.onSurfaceVariant);
    return CardContainer(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s10,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s8,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.invoiceTitle(invoice.id),
                        style: TS.bold15.copyWith(color: scheme.onSurface),
                      ),
                      Text(
                        AppFormat.dayMonthYear(
                          invoice.createdAt,
                          context.locale,
                        ),
                        style: grey,
                      ),
                    ],
                  ),
                ),
                CustomBadge(
                  text: l10n.plateLabel(AppFormat.isolate(invoice.plate)),
                  tone: AppTone.neutral,
                ),
              ],
            ),
            Row(
              spacing: AppSpacing.s8,
              children: [
                Expanded(
                  child: MetricTile(
                    style: MetricTileStyle.filled,
                    label: l10n.total,
                    value: AppFormat.money(invoice.total),
                  ),
                ),
                Expanded(
                  child: MetricTile(
                    style: MetricTileStyle.filled,
                    label: l10n.invoicePaid,
                    value: AppFormat.money(invoice.paid),
                    tone: AppTone.success,
                  ),
                ),
                Expanded(
                  child: MetricTile(
                    style: MetricTileStyle.filled,
                    label: l10n.invoiceRemaining,
                    value: AppFormat.money(invoice.remaining),
                    tone: AppTone.danger,
                  ),
                ),
              ],
            ),
            _PaymentProgressBar(
              value: invoice.paid.piasters / invoice.total.piasters,
            ),
            Text(invoice.footer(l10n, context.locale, today), style: grey),
          ],
        ),
      ),
    );
  }
}

class _PaymentProgressBar extends StatelessWidget {
  final double value;

  const _PaymentProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LinearProgressIndicator(
        value: value,
        minHeight: 6,
        color: AppTone.success.colors.color,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to see it pass**

Run: `flutter test test/features/debts/view/widgets/deferred_invoice_card_test.dart`
Expected: `+8: All tests passed!`

- [ ] **Step 5: Write the failing screen and route tests**

`test/features/debts/view/statement_view_test.dart`:

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/statement_view.dart';
import 'package:oil/features/debts/view/widgets/deferred_invoice_card.dart';
import 'package:oil/features/debts/view_model/collection_cubit.dart';
import 'package:oil/features/debts/view_model/statement_cubit.dart';
import 'package:oil/features/debts/view_model/statement_state.dart';

import '../../../support/debts.dart';
import '../../../support/pump_app.dart';
import '../../../support/sales.dart';

class _FakeStatementCubit extends Cubit<StatementState>
    implements StatementCubit {
  _FakeStatementCubit(super.initialState);

  final watches = <int>[];

  @override
  DebtsRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void watch(int customerId) => watches.add(customerId);
}

const _launcher = MethodChannel('plugins.flutter.io/url_launcher');
const _genericError = 'حصلت مشكلة، حاول تاني';

final _paidOff = sampleDebtInvoice(
  paid: const Money.pounds(500),
  latest: (amount: const Money.pounds(300), paidAt: DateTime(2026, 9, 25, 14)),
);
final _collection = samplePayment(
  id: 8,
  createdAt: DateTime(2026, 9, 25, 14),
  amount: const Money.pounds(1000),
  allocations: const [
    Allocation(saleId: 1042, amount: Money.pounds(300)),
    Allocation(saleId: 1057, amount: Money.pounds(700)),
  ],
);
final _afterCollection = sampleStatement(
  open: [
    sampleDebtInvoice(
      id: 1057,
      createdAt: DateTime(2026, 9, 20, 10),
      plate: 'ط م ر 441',
      total: const Money.pounds(1000),
      paid: const Money.pounds(700),
      latest: (
        amount: const Money.pounds(700),
        paidAt: DateTime(2026, 9, 25, 14),
      ),
    ),
  ],
  paidOff: [_paidOff],
  payments: [_collection, samplePayment()],
);

StatementLoaded _loaded([Statement? statement]) => StatementLoaded(
  statement: statement ?? sampleStatement(),
  today: sampleToday,
);

Finder _appBarTexts() =>
    find.descendant(of: find.byType(AppBar), matching: find.byType(Text));

void main() {
  late MockDebtsRepository repository;
  late List<MethodCall> launches;
  late bool dialerAnswers;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  setUp(() async {
    repository = MockDebtsRepository();
    await sl.reset();
    sl.registerFactory(() => CollectionCubit(repository: repository));
    launches = [];
    dialerAnswers = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_launcher, (call) async {
          launches.add(call);
          return dialerAnswers;
        });
  });

  tearDown(() => sl.reset());

  _FakeStatementCubit cubitWith(StatementState state) {
    final cubit = _FakeStatementCubit(state);
    addTearDown(cubit.close);
    return cubit;
  }

  Future<_FakeStatementCubit> pump(
    WidgetTester tester,
    StatementState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = cubitWith(state);
    await tester.pumpWidget(
      testApp(
        BlocProvider<StatementCubit>.value(
          value: cubit,
          child: const StatementView(id: 12),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  testWidgets('loading shows «كشف حساب» over a spinner, with no dial', (
    tester,
  ) async {
    await pump(tester, const StatementLoading());

    expect(find.text('كشف حساب'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byTooltip('اتصال'), findsNothing);
  });

  testWidgets('an error shows the localized message and watches again', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      const StatementError(failure: DatabaseFailure('x')),
    );

    expect(find.text('كشف حساب'), findsOneWidget);
    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);

    await tester.tap(find.text('حاول تاني'));
    expect(cubit.watches, [12]);
  });

  testWidgets(
    '07: the balance, two open invoices with the rule, and the history',
    (tester) async {
      await pump(tester, _loaded());

      expect(find.text('أحمد سعيد'), findsOneWidget);
      expect(find.text('01012345678'), findsOneWidget);
      expect(find.byTooltip('اتصال'), findsOneWidget);
      expect(find.text('المتبقي عليه'), findsOneWidget);
      expect(find.text('1,300'), findsOneWidget);
      expect(find.text('فاتورتين مفتوحتين'), findsOneWidget);
      expect(find.text('آخر دفعة 15 سبتمبر'), findsOneWidget);
      expect(find.text('تسجيل دفعة'), findsOneWidget);
      expect(
        find.text('الدفعة بتتوزع تلقائي على الفواتير من الأقدم للأحدث'),
        findsOneWidget,
      );
      expect(find.text('الفواتير المفتوحة'), findsOneWidget);
      expect(find.byType(DeferredInvoiceCard), findsNWidgets(2));
      expect(find.text('فواتير خالصة'), findsNothing);
      expect(find.text('سجل الدفعات'), findsOneWidget);
      expect(find.text('200 ج.م · 15 سبتمبر'), findsOneWidget);
      expect(find.text('على 1042'), findsOneWidget);
    },
  );

  testWidgets(
    '07c: one open invoice drops the rule; a paid-off row and the split show',
    (tester) async {
      await pump(tester, _loaded(_afterCollection));

      expect(find.text('300'), findsNWidgets(2));
      expect(find.text('فاتورة واحدة مفتوحة'), findsOneWidget);
      expect(find.text('آخر دفعة النهارده'), findsOneWidget);
      expect(find.text('تسجيل دفعة'), findsOneWidget);
      expect(find.textContaining('الدفعة بتتوزع'), findsNothing);
      expect(find.byType(DeferredInvoiceCard), findsOneWidget);
      expect(find.text('فواتير خالصة'), findsOneWidget);
      expect(find.text('فاتورة 1042'), findsOneWidget);
      expect(
        find.text('12 سبتمبر 2026 · لوحة \u2068س ب ع 2190\u2069'),
        findsOneWidget,
      );
      expect(find.text('خالصة'), findsOneWidget);
      expect(find.text('1,000 ج.م · النهارده'), findsOneWidget);
      expect(find.text('300 على 1042 · 700 على 1057'), findsOneWidget);
      expect(find.text('200 ج.م · 15 سبتمبر'), findsOneWidget);
    },
  );

  testWidgets(
    'nothing left keeps the screen and hides the button, the rule and the open invoices',
    (tester) async {
      await pump(
        tester,
        _loaded(
          sampleStatement(
            open: const [],
            paidOff: [
              _paidOff,
              sampleDebtInvoice(
                id: 1057,
                createdAt: DateTime(2026, 9, 20, 10),
                plate: 'ط م ر 441',
                total: const Money.pounds(1000),
                paid: const Money.pounds(1000),
              ),
            ],
          ),
        ),
      );

      expect(find.text('0'), findsOneWidget);
      expect(find.text('مفيش فواتير مفتوحة'), findsOneWidget);
      expect(find.text('تسجيل دفعة'), findsNothing);
      expect(find.textContaining('الدفعة بتتوزع'), findsNothing);
      expect(find.text('الفواتير المفتوحة'), findsNothing);
      expect(find.byType(DeferredInvoiceCard), findsNothing);
      expect(find.text('خالصة'), findsNWidgets(2));
    },
  );

  testWidgets(
    'a customer without a phone has no subtitle and no dial, and no payment line',
    (tester) async {
      await pump(
        tester,
        _loaded(
          sampleStatement(
            customer: sampleCustomer(id: 14),
            open: [sampleDebtInvoice(paid: Money.zero)],
            payments: const [],
          ),
        ),
      );

      expect(find.text('محمد فتحي'), findsOneWidget);
      expect(_appBarTexts(), findsOneWidget);
      expect(find.byTooltip('اتصال'), findsNothing);
      expect(find.textContaining('آخر دفعة'), findsNothing);
      expect(find.text('سجل الدفعات'), findsNothing);
    },
  );

  testWidgets('the dial opens tel: with the phone in the dialer', (
    tester,
  ) async {
    await pump(tester, _loaded());

    await tester.tap(find.byTooltip('اتصال'));
    await tester.pump();

    expect(launches.single.method, 'launch');
    expect(launches.single.arguments, containsPair('url', 'tel:01012345678'));
    expect(find.text(_genericError), findsNothing);
  });

  testWidgets('a dial nothing can answer shows the error', (tester) async {
    dialerAnswers = false;
    await pump(tester, _loaded());

    await tester.tap(find.byTooltip('اتصال'));
    await tester.pump();

    expect(find.text(_genericError), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets(
    'a card and a paid-off row open their invoice; history does not',
    (tester) async {
      final cubit = cubitWith(_loaded(_afterCollection));
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => BlocProvider<StatementCubit>.value(
              value: cubit,
              child: const StatementView(id: 12),
            ),
          ),
          GoRoute(
            path: AppRoutes.invoicePath,
            builder: (context, state) => Text('invoice ${state.extra}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(testRouterApp(router));

      await tester.ensureVisible(find.text('فاتورة 1057'));
      await tester.tap(find.text('فاتورة 1057'));
      await tester.pumpAndSettle();
      expect(find.text('invoice 1057'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('فاتورة 1042'));
      await tester.tap(find.text('فاتورة 1042'));
      await tester.pumpAndSettle();
      expect(find.text('invoice 1042'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('300 على 1042 · 700 على 1057'));
      await tester.tap(find.text('300 على 1042 · 700 على 1057'));
      await tester.pumpAndSettle();
      expect(find.byType(StatementView), findsOneWidget);
      expect(find.textContaining('invoice'), findsNothing);
    },
  );

  for (final (typed, amount, closed, message) in [
    ('100', const Money.pounds(100), <int>[], 'اتسجلت دفعة 100 ج.م'),
    (
      '1000',
      const Money.pounds(1000),
      [1042],
      'اتسجلت دفعة 1,000 ج.م · فاتورة 1042 اتقفلت',
    ),
    (
      null,
      const Money.pounds(1300),
      [1042, 1057],
      'اتسجلت دفعة 1,300 ج.م · فاتورتين اتقفلوا',
    ),
  ]) {
    testWidgets('«تسجيل دفعة» records it and says «$message»', (tester) async {
      when(
        () => repository.addCollection(12, amount),
      ).thenAnswer((_) async => Right(closed));
      await pump(tester, _loaded());

      await tester.tap(find.text('تسجيل دفعة'));
      await tester.pumpAndSettle();
      expect(
        find.text('\u2068أحمد سعيد\u2069 · عليه 1,300 ج.م'),
        findsOneWidget,
      );

      if (typed == null) {
        await tester.tap(find.text('كل المتبقي · 1,300'));
      } else {
        await tester.enterText(find.byType(TextField), typed);
      }
      await tester.pump();
      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pumpAndSettle();

      verify(() => repository.addCollection(12, amount)).called(1);
      expect(find.text('تأكيد الدفعة'), findsNothing);
      expect(find.text(message), findsOneWidget);
      await settleSnackBar(tester);
    });
  }

  for (final locale in testLocales) {
    testWidgets('holds at 320 x 640 and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(
        tester,
        _loaded(
          sampleStatement(
            customer: sampleCustomer(
              id: 12,
              name: 'شركة النيل للنقل والتوريدات العامة',
              phone: '01012345678',
            ),
            paidOff: [_paidOff],
            payments: [_collection, samplePayment()],
          ),
        ),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  }
}
```

The fake Cubit never touches a repository; the «تسجيل دفعة» tests register the real `CollectionCubit` over a
mocked `DebtsRepository`, as `sales_view_test.dart` does for `ExpenseCubit`, so the sheet validates, saves and pops
for real and only `addCollection` is stubbed. The three runs pin D9's three wordings; the last one fills the amount
from the «كل المتبقي» pill (Review Focus 1). `_appBarTexts()` finding one `Text` proves the subtitle is gone for a
customer without a phone (Review Focus 2). «nothing left keeps the screen…» pins Review Focus 4 on the view.

`test/app/routes/app_router_test.dart`: replace

```dart
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
```

with

```dart
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
import 'package:oil/core/utils/money.dart';
```

replace

```dart
import 'package:oil/features/home/view/home_view.dart';
```

with

```dart
import 'package:oil/features/debts/view/statement_view.dart';
import 'package:oil/features/home/view/home_view.dart';
```

and replace

```dart
  void stubPrinting() {
```

with

```dart
  Future<void> addDebts() async {
    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft());
    final line = sampleLine(product: (await products.getAll()).single, qty: 1);
    final sales = sl<SalesLocalDataSource>();
    await sales.add(
      sampleSaleDraft(
        customerName: 'أحمد سعيد',
        phone: '01012345678',
        isDebt: true,
        plate: 'س ب ع 2190',
        paidNow: const Money.pounds(200),
        lines: [line],
      ),
    );
    await sales.add(
      sampleSaleDraft(
        customerName: 'محمود عبد الله',
        isDebt: true,
        plate: 'ق ط ر 1234',
        lines: [line],
      ),
    );
  }

  testWidgets('a debtor on 06 opens their statement over the bar', (
    tester,
  ) async {
    await addDebts();
    await pumpRouter(tester);

    await tester.tap(navLabel('المديونيات'));
    await tester.pumpAndSettle();
    expect(find.text('1,700'), findsOneWidget);

    await tester.tap(find.text('أحمد سعيد'));
    await tester.pumpAndSettle();

    expect(find.byType(StatementView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(find.text('أحمد سعيد'), findsOneWidget);
    expect(find.text('01012345678'), findsOneWidget);
    expect(find.text('750'), findsNWidgets(2));
    expect(find.text('فاتورة 1'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(StatementView), findsNothing);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
    expect(find.text('محمود عبد الله'), findsOneWidget);
  });

  testWidgets('/customer-statement without an int id lands on the debts tab', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    for (final extra in [null, '12']) {
      router.go(AppRoutes.homePath);
      await tester.pumpAndSettle();

      router.go(AppRoutes.customerStatementPath, extra: extra);
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.debtsPath,
      );
      expect(find.text('مفيش ديون'), findsOneWidget);
      expect(find.byType(StatementView), findsNothing);
    }
  });

  testWidgets(
    'a push to /customer-statement without an id shows the debts tab, not a crash',
    (tester) async {
      final router = await pumpRouter(tester);

      router.push(AppRoutes.customerStatementPath);
      await tester.pumpAndSettle();

      expect(find.text('مفيش ديون'), findsOneWidget);
      expect(find.byType(StatementView), findsNothing);
    },
  );

  testWidgets(
    'paying all the remaining on 07 updates 07, drops the customer from 06 and closes the sale on 02',
    (tester) async {
      await addDebts();
      await pumpRouter(tester);

      await tester.tap(navLabel('المديونيات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('أحمد سعيد'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('تسجيل دفعة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('كل المتبقي · 750'));
      await tester.pump();
      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pumpAndSettle();

      expect(
        find.text('اتسجلت دفعة 750 ج.م · فاتورة 1 اتقفلت'),
        findsOneWidget,
      );
      expect(find.byType(StatementView), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('مفيش فواتير مفتوحة'), findsOneWidget);
      expect(find.text('تسجيل دفعة'), findsNothing);
      expect(find.text('الفواتير المفتوحة'), findsNothing);
      expect(find.text('فواتير خالصة'), findsOneWidget);
      expect(find.text('خالصة'), findsOneWidget);
      await settleSnackBar(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('أحمد سعيد'), findsNothing);
      expect(find.text('محمود عبد الله'), findsOneWidget);
      expect(find.text('950'), findsNWidgets(2));

      await tester.tap(navLabel('المبيعات'));
      await tester.pumpAndSettle();

      expect(find.text('أحمد سعيد'), findsOneWidget);
      expect(find.text('خالصة'), findsOneWidget);
    },
  );

  void stubPrinting() {
```

`addDebts` writes, through the real data sources, a product at 950 a jerrycan and two آجل sales of one jerrycan:
«أحمد سعيد» (phone, plate «س ب ع 2190», 200 paid now; sale 1, 750 left) and «محمود عبد الله» (no phone, plate
«ق ط ر 1234», nothing paid; sale 2, 950 left). 06 sums them to 1,700. The last test runs the whole stack — the debts
branch's `DebtsCubit`, 07's `StatementCubit`, 07b's `CollectionCubit` and Task 4's `addCollection` — so 07's 0, the
«خالصة» row, 06 without أحمد and 02's «خالصة» badge (Task 6) all come from the database (Review Focus 1 and 4). It
asserts no relative day: the sale and the collection are stamped with the real clock.

- [ ] **Step 6: Run them to see them fail**

Run: `flutter test test/features/debts/view/statement_view_test.dart test/app/routes/app_router_test.dart`
Expected: both files fail to compile — `lib/features/debts/view/statement_view.dart` does not exist.

- [ ] **Step 7: Implement** — `lib/features/debts/view/statement_view.dart`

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
import '../../../core/presentation/utils/url_launching.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_badge.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_icon_button.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/section_header.dart';
import '../view_model/statement_cubit.dart';
import '../view_model/statement_state.dart';
import 'widgets/collection_sheet.dart';
import 'widgets/debt_text.dart';
import 'widgets/deferred_invoice_card.dart';

class StatementView extends StatelessWidget {
  final int id;

  const StatementView({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<StatementCubit, StatementState>(
      builder: (context, state) {
        final customer = state is StatementLoaded
            ? state.statement.customer
            : null;
        final phone = customer?.phone;
        return AppScaffold(
          title: customer?.name ?? l10n.statementTitle,
          subtitle: phone,
          actions: [
            if (phone != null)
              CustomIconButton(
                icon: AppIcons.phone,
                tooltip: l10n.callCustomer,
                onTap: () =>
                    launchExternalUri(context, Uri(scheme: 'tel', path: phone)),
              ),
          ],
          body: switch (state) {
            StatementLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            StatementError(:final failure) => ScrollableCenter(
              child: CustomErrorView(
                message: failure.localized(l10n),
                onRetry: () => context.read<StatementCubit>().watch(id),
              ),
            ),
            StatementLoaded() => _StatementBody(state: state),
          },
        );
      },
    );
  }
}

class _StatementBody extends StatelessWidget {
  final StatementLoaded state;

  const _StatementBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = context.locale;
    final scheme = context.colorScheme;
    final grey = TS.regular12.copyWith(color: scheme.onSurfaceVariant);
    final StatementLoaded(:statement, :today) = state;
    final lastPayment = statement.lastPaymentText(l10n, languageCode, today);
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.statementOwes, style: grey),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: MoneyText(
                            statement.remaining,
                            size: MoneySize.xxl,
                            tone: AppTone.danger,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          l10n.openInvoiceCount(statement.open.length),
                          style: TS.medium12.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (lastPayment != null) Text(lastPayment, style: grey),
                      ],
                    ),
                  ],
                ),
                if (statement.remaining.piasters > 0)
                  CustomElevatedButton(
                    icon: AppIcons.add,
                    size: ButtonSize.xl,
                    width: double.infinity,
                    onPressed: () => _record(context, state),
                    child: Text(l10n.recordPayment),
                  ),
                if (statement.open.length > 1)
                  Text(
                    l10n.allocationRule,
                    textAlign: TextAlign.center,
                    style: grey,
                  ),
              ],
            ),
          ),
          if (statement.open.isNotEmpty)
            _section(SectionHeader(title: l10n.openInvoicesHeader), [
              for (final invoice in statement.open)
                DeferredInvoiceCard(
                  invoice: invoice,
                  today: today,
                  onTap: () => _openInvoice(context, invoice.id),
                ),
            ]),
          if (statement.paidOff.isNotEmpty)
            _section(SectionHeader(title: l10n.paidOffHeader), [
              DividedList(
                children: [
                  for (final invoice in statement.paidOff)
                    AppListTile(
                      title: l10n.invoiceTitle(invoice.id),
                      subtitle: invoice.paidOffSubtitle(l10n, languageCode),
                      trailing: CustomBadge(
                        text: l10n.saleBadgePaidOff,
                        tone: AppTone.success,
                      ),
                      onTap: () => _openInvoice(context, invoice.id),
                      showChevron: false,
                    ),
                ],
              ),
            ]),
          if (statement.payments.isNotEmpty)
            _section(SectionHeader(title: l10n.paymentsHeader), [
              DividedList(
                children: [
                  for (final payment in statement.payments)
                    AppListTile(
                      title: payment.title(l10n, languageCode, today),
                      subtitle: payment.allocationsLine(l10n),
                    ),
                ],
              ),
            ]),
        ],
      ),
    );
  }

  Widget _section(Widget header, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.s8,
    children: [header, ...children],
  );

  void _openInvoice(BuildContext context, int id) =>
      context.push(AppRoutes.invoicePath, extra: id);
}

Future<void> _record(BuildContext context, StatementLoaded state) async {
  final outcome = await showCollectionSheet(
    context,
    statement: state.statement,
    today: state.today,
  );
  if (outcome == null || !context.mounted) return;
  CustomSnackBar.showSuccess(
    context,
    message: collectionMessage(context.l10n, outcome.amount, outcome.closed),
  );
}
```

- [ ] **Step 8: Add the route**

`lib/app/routes/app_router.dart`: replace

```dart
import '../../features/debts/view/debts_view.dart';
import '../../features/debts/view_model/debts_cubit.dart';
```

with

```dart
import '../../features/debts/view/debts_view.dart';
import '../../features/debts/view/statement_view.dart';
import '../../features/debts/view_model/debts_cubit.dart';
import '../../features/debts/view_model/statement_cubit.dart';
```

and replace

```dart
              child: InvoiceView(id: id),
            ),
          );
        },
      ),
```

with

```dart
              child: InvoiceView(id: id),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.customerStatementPath,
        redirect: (context, state) =>
            state.extra is int ? null : AppRoutes.debtsPath,
        pageBuilder: (context, state) {
          final id = state.extra as int;
          return _page(
            state,
            BlocProvider(
              create: (_) => sl<StatementCubit>()..watch(id),
              child: StatementView(id: id),
            ),
          );
        },
      ),
```

The redirect runs before the page builder, so `state.extra as int` only ever sees an `int`.

- [ ] **Step 9: Run the tests to see them pass**

Run: `flutter test test/features/debts/view/statement_view_test.dart`
Expected: `+14: All tests passed!`

Run: `flutter test test/app/routes/app_router_test.dart`
Expected: `+20: All tests passed!`, the four new tests among them: «a debtor on 06 opens their statement over the bar»,
«/customer-statement without an int id lands on the debts tab», «a push to /customer-statement without an id shows
the debts tab, not a crash» and «paying all the remaining on 07 updates 07, drops the customer from 06 and closes the
sale on 02».

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!`

- [ ] **Step 10: Format and commit**

```bash
dart format lib/features/debts/view lib/app/routes test/features/debts/view test/app/routes/app_router_test.dart
git add lib/features/debts/view/statement_view.dart lib/features/debts/view/widgets/deferred_invoice_card.dart lib/app/routes/app_router.dart test/features/debts/view/statement_view_test.dart test/features/debts/view/widgets/deferred_invoice_card_test.dart test/app/routes/app_router_test.dart
git commit -m "Show a customer's statement (07, 07c) at /customer-statement" -m "The statement shows what the customer owes, each open invoice as a card with its paid share, the paid-off invoices and every payment. It dials the customer, opens any invoice and records a payment through 07b, then says what the payment closed; the stream redraws the screen, 06 and 02. The route takes the customer id as an int extra and redirects to the debts tab without one." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 13: Docs, the APK build and the device run

**Files:**
- Modify: `CLAUDE.md`, `.claude/rules/architecture.md`, `.claude/rules/routing-and-navigation.md`,
  `.claude/rules/localization.md`, `.claude/rules/widgets.md`, `docs/review/2026-10-03-row-7-widget-audit.md`,
  `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md`

**Interfaces:**
- Consumes: the names Tasks 1–12 built, as the docs name them: `AppFormat.dayMonthYear`, `relativeDay` in
  `lib/core/presentation/utils/relative_day.dart`, `launchExternalUri` in `url_launching.dart`, `url_launcher` and
  the manifest's `tel` query, `DebtsLocalDataSource` (`_ledger()`, `watchDebtors()`, `watchStatement()`,
  `addCollection()`), `allocate()`, `DebtsCubit`, `StatementCubit`, `CollectionCubit`, `DeferredInvoiceCard` and its
  private `_PaymentProgressBar`, `PaymentAllocationPreview`, `SaleBadge.paidOff`, `AppRoutes.customerStatementPath`
  and its redirect to `AppRoutes.debtsPath`, the `plugins.flutter.io/url_launcher` channel.
- Produces: documentation only (the spec's "Rules and docs" table), then the verified branch and a debug APK.
  Nothing in `lib/` or `test/` changes.

No earlier task edits these seven files, so every "replace" below matches them as they are at the start of the
branch.

- [ ] **Step 1: `CLAUDE.md`**

The intro and "Current state" name Debts among the built features; the routes line drops debts from the
placeholders and adds `/customer-statement`; the Built list names `relative_day.dart` and `url_launching.dart` beside
`enum_localization.dart`, the debts feature and `url_launcher`; "Not built yet" makes home (01) next; the folder map's
`core/presentation` entry adds the relative day and URL launching.

Replace

```markdown
`oil` is an Arabic-first Flutter application for an Egyptian oil shop. The app shell, theme,
localization and the local database are built; Products and Sales are the features with data. The
architecture below is partly built and partly the **target** — see "Current state" for which is
which before assuming anything is there.
```

with

```markdown
`oil` is an Arabic-first Flutter application for an Egyptian oil shop. The app shell, theme,
localization and the local database are built; Products, Sales and Debts are the features with
data. The architecture below is partly built and partly the **target** — see "Current state" for
which is which before assuming anything is there.
```

Replace

```markdown
│   ├── presentation/       # Shared cubits: manager/<name>/, enum localization: utils/
```

with

```markdown
│   ├── presentation/       # Shared cubits: manager/<name>/; utils/: enum localization,
│   │                       # the relative day, URL launching
```

Replace

```markdown
The app shell, theme, localization, the Drift database, Products and Sales are built.
```

with

```markdown
The app shell, theme, localization, the Drift database, Products, Sales and Debts are built.
```

Replace

```markdown
- `lib/app/routes/` — the 5-tab shell (Sales and Products are live; the home, debts and settings
  tab views are placeholders under `lib/features/*/view/`), `/new-product`, `/new-sale`,
  `/invoice` (the sale id in `extra`), and the debug-only gallery at `/gallery`. See
  `.claude/rules/routing-and-navigation.md`.
- `lib/core/utils/money.dart`, `digits_input_formatter.dart`, `search_text.dart` and
  `lib/core/presentation/utils/enum_localization.dart`.
```

with

```markdown
- `lib/app/routes/` — the 5-tab shell (Sales, Products and Debts are live; the home and settings
  tab views are placeholders under `lib/features/*/view/`), `/new-product`, `/new-sale`,
  `/invoice` (the sale id in `extra`), `/customer-statement` (the customer id in `extra`), and the
  debug-only gallery at `/gallery`. See `.claude/rules/routing-and-navigation.md`.
- `lib/core/utils/money.dart`, `digits_input_formatter.dart` and `search_text.dart`; beside
  `lib/core/presentation/utils/enum_localization.dart`, `relative_day.dart` (`relativeDay`:
  «النهارده», «امبارح», else the day and month) and `url_launching.dart` (`launchExternalUri`).
  These three read `AppLocalizations` or show a widget, which `core/utils/` never does.
```

Replace

```markdown
- `pdf` 3.13.1 and `printing` 5.15.1 are dependencies. `printing` does not export its platform
  interface, so tests mock its method channel, `net.nfet.printing`.
```

with

```markdown
- `pdf` 3.13.1 and `printing` 5.15.1 are dependencies. `printing` does not export its platform
  interface, so tests mock its method channel, `net.nfet.printing`.
- `lib/features/debts/` — the debts tab (06), the customer statement (07, 07c) and the payment
  sheet (07b) end to end, over the tables Sales created: models with `allocate()`, one local data
  source whose one join (`_ledger()`) feeds both `watchDebtors()` and `watchStatement()` and whose
  `addCollection()` is one transaction, one repository, `DebtsCubit`, `StatementCubit`,
  `CollectionCubit`, views. Debts imports Sales' `Customer`; Sales never imports Debts. 02 marks a
  paid-off آجل sale «خالصة». Spec and plan:
  `docs/superpowers/specs/2026-10-09-debts-and-collections-design.md` and the matching plan.
- `url_launcher` is a dependency, for 07's dial; the manifest's `<queries>` declares the `tel`
  scheme. Tests mock its method channel, `plugins.flutter.io/url_launcher`.
```

Replace

```markdown
**Not built yet:** `core/network/` — so `ApiClient` and `ApiConstants` are still names the docs
use that the code has not defined. Debts adds collections on the `payments` and
`payment_allocations` tables Sales created; home and settings have no data yet and add their own
tables to `AppDatabase`. The invoice prints the shop's name only: its phone and address wait for
Settings (09), and thermal printing stays deferred. Issue #3 built the kit and the shell, issue #6
the database and Products, issue #12 Sales and issue #14 the invoice.
```

with

```markdown
**Not built yet:** `core/network/` — so `ApiClient` and `ApiConstants` are still names the docs
use that the code has not defined. Home (01) is next: its debt tiles reuse `watchDebtors()`. Home
and settings have no data yet and add their own tables to `AppDatabase`. The invoice prints the
shop's name only: its phone and address wait for Settings (09), and thermal printing stays
deferred. Picking which invoice a payment goes to («اختيار فاتورة معينة») and voiding or editing a
payment wait for a frame (debts spec D10). Issue #3 built the kit and the shell, issue #6 the
database and Products, issue #12 Sales, issue #14 the invoice and issue #16 Debts.
```

Replace

```markdown
- `/new-feature` — scaffold a full feature (model, data, view, view_model, DI) (still
  remote-first; Products and Sales are the two local-database features to rewrite it from, and
  that rewrite is not done — do not use yet)
```

with

```markdown
- `/new-feature` — scaffold a full feature (model, data, view, view_model, DI) (still
  remote-first; Products, Sales and Debts are the local-database features to rewrite it from, and
  that rewrite is not done — do not use yet)
```

- [ ] **Step 2: `.claude/rules/architecture.md`**

Debts imports sales' `Customer` (debts → sales → products), and one join can feed several streams (spec D2, D3).

Replace

```markdown
- **LocalDataSource** (`features/<f>/data/<f>_local_data_source.dart`) — `AppDatabase` +
  models only. Maps Drift rows to plain models; throws on failure, never catches.
```

with

```markdown
- **LocalDataSource** (`features/<f>/data/<f>_local_data_source.dart`) — `AppDatabase` +
  models only. Maps Drift rows to plain models; throws on failure, never catches. One query may
  feed several streams: `DebtsLocalDataSource` reads one join (`_ledger()`) and folds its rows in
  Dart into both `watchDebtors()` and `watchStatement(id)`, so 06 and 07 cannot disagree.
```

Replace

```markdown
A feature may import another feature's `model/`, its repository and its view text helpers
(`view/widgets/<name>_text.dart`), never its screens, sheets or ViewModels, and only one way:
sales imports products, products never imports sales. `NewSaleCubit` takes `ProductsRepository`
and reads `getAll()`; the sales views use `Product`, `SaleMode` and `ProductText` (`sizedTitle`,
`countsBottles`, `stockLine`), so no product wording is copied into sales. Wording a second feature
needs goes into the owner's text helper. The layer rules still hold across the line: a sales view
never imports `ProductsRepository`.
```

with

```markdown
A feature may import another feature's `model/`, its repository and its view text helpers
(`view/widgets/<name>_text.dart`), never its screens, sheets or ViewModels, and only one way:
debts → sales → products. Products never imports sales, and sales never imports debts.
`NewSaleCubit` takes `ProductsRepository` and reads `getAll()`; the sales views use `Product`,
`SaleMode` and `ProductText` (`sizedTitle`, `countsBottles`, `stockLine`), so no product wording
is copied into sales. Debts imports only sales' `Customer`: a statement's customer is the one a
sale saved. Wording a second feature needs goes into the owner's text helper. The layer rules
still hold across the line: a sales view never imports `ProductsRepository`.
```

- [ ] **Step 3: `.claude/rules/routing-and-navigation.md`**

`/customer-statement` is the second route with an `int` `extra`, and its redirect goes to the debts tab. The
Structure section already lists the customer statement among the root flows.

Replace

```markdown
- Typed arguments travel in `state.extra`. `/invoice` is the first route that takes one: the
  sale id, an `int`. A route-level `redirect` sends a missing or wrongly typed `extra` to the
  flow's origin tab (`/invoice` → the sales tab), so the page builder can cast safely:
  `redirect: (context, state) => state.extra is int ? null : AppRoutes.salesPath`. A `go`
  lands on that tab; a `push` stacks the tab's page over the current branch, so callers always
  pass the `int`.
```

with

```markdown
- Typed arguments travel in `state.extra`: `/invoice` takes the sale id and
  `/customer-statement` the customer id, each an `int`. A route-level `redirect` sends a missing
  or wrongly typed `extra` to the flow's origin tab (`/invoice` → the sales tab,
  `/customer-statement` → the debts tab), so the page builder can cast safely:
  `redirect: (context, state) => state.extra is int ? null : AppRoutes.salesPath`. A `go`
  lands on that tab; a `push` stacks the tab's page over the current branch, so callers always
  pass the `int`.
```

- [ ] **Step 4: `.claude/rules/localization.md`**

Under "Numbers and dates", after the money bullet:

Replace

```markdown
- Every amount goes through `AppFormat.money(Money)` (`MoneyText` does it). A negative carries
  U+200E so its sign stays on the left in RTL.
```

with

```markdown
- Every amount goes through `AppFormat.money(Money)` (`MoneyText` does it). A negative carries
  U+200E so its sign stays on the left in RTL.
- A sale's date on a card or a row is `AppFormat.dayMonthYear` («12 سبتمبر 2026»). A day told
  against today goes through `relativeDay(l10n, languageCode, day, today:)` in
  `core/presentation/utils/relative_day.dart`: «النهارده», «امبارح», else `AppFormat.dayMonth`
  («15 سبتمبر»). 02's `DayNavigator` and the debts screens share it; it sits beside
  `enum_localization.dart` because it reads `AppLocalizations`, which `core/utils/` never imports.
```

- [ ] **Step 5: `.claude/rules/widgets.md`**

Tone meanings gain the owed-amount row; it records what sales' `DeferredRemainderField` already does and what 07's
balance, the card's «المتبقي» and 07b's «يفضل» do.

Replace

```markdown
| آجل (deferred payment) | `warning` |
| كاش, sale mode, "on the invoice" | `info` |
| errors, negative stock, shortage threshold | `danger` |
```

with

```markdown
| آجل (deferred payment): its badge and label | `warning` |
| كاش, sale mode, "on the invoice" | `info` |
| errors, negative stock, shortage threshold | `danger` |
| an amount still owed (الباقي آجل, المتبقي, يفضل) | `danger` |
```

- [ ] **Step 6: `docs/review/2026-10-03-row-7-widget-audit.md`**

Replace

```markdown
| Group thousands while typing ("1,000") | sales (03), debts (07b) | Built in issue #12: a whole-number `CustomNumericInput` groups while typing and keeps the caret after the same digit; `DigitsInputFormatter.wholeNumber` reads it and `DigitsInputFormatter.grouped` writes a Cubit's value; debts reuses it |
| `AppFormat`: time, short date, relative day, numeric date | all | Spec P1: build with the first caller. `AppFormat.time` built in issue #12 and `AppFormat.numericDate` («25/09/2026», Latin digits) in issue #14, for the invoice; 02's «النهارده» and «امبارح» are strings in `DayNavigator`; the short date waits for its caller |
```

with

```markdown
| Group thousands while typing ("1,000") | sales (03), debts (07b) | Built in issue #12: a whole-number `CustomNumericInput` groups while typing and keeps the caret after the same digit; `DigitsInputFormatter.wholeNumber` reads it and `DigitsInputFormatter.grouped` writes a Cubit's value. Debts reuses it in issue #16: 07b's amount groups as it is typed, and a pill writes «1,000» through `grouped` |
| `AppFormat`: time, short date, relative day, numeric date | all | Spec P1: build with the first caller. `AppFormat.time` built in issue #12 and `AppFormat.numericDate` («25/09/2026», Latin digits) in issue #14, for the invoice. Issue #16 built the short date, `AppFormat.dayMonthYear` («12 سبتمبر 2026»), and the relative day, `relativeDay` in `core/presentation/utils/` («النهارده», «امبارح», else «15 سبتمبر»), which 02's `DayNavigator` now calls |
```

Replace

```markdown
| `PaymentAllocationPreview` | debts (07b) | Borderless grey panel: a `SectionHeader` with "اختيار فاتورة معينة" and allocation rows |
```

with

```markdown
| `PaymentAllocationPreview` (built, issue #16) | debts (07b) | Borderless grey panel: a `SectionHeader` and allocation rows. Built without "اختيار فاتورة معينة": no frame draws where picking an invoice goes (debts spec D10) |
```

- [ ] **Step 7: `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md`**

Replace

```markdown
**Tone meanings, fixed app-wide** (the Figma file disagrees with itself): آجل is `warning`
everywhere (the invoice's red آجل chip becomes amber); كاش and sale-mode chips are `info`;
`danger` is for errors, negative stock and shortage thresholds; plate and optional chips are
`neutral`.
```

with

```markdown
**Tone meanings, fixed app-wide** (the Figma file disagrees with itself): آجل is `warning`
everywhere (the invoice's red آجل chip becomes amber); كاش and sale-mode chips are `info`;
`danger` is for errors, negative stock and shortage thresholds; plate and optional chips are
`neutral`. An amount still owed (الباقي آجل, المتبقي, يفضل) is `danger` too, while the آجل badge
and label stay `warning`, as sales' `DeferredRemainderField` already drew it (issue #16).
```

Replace

```markdown
| debts | `DeferredInvoiceCard`, `PaymentProgressBar` (a `LinearProgressIndicator`, so it fills from the start) |
```

with

```markdown
| debts | `DeferredInvoiceCard`, whose progress bar is a private part of it (`_PaymentProgressBar`, a `LinearProgressIndicator`, so it fills from the start; one caller), and `PaymentAllocationPreview` (issue #16) |
```

- [ ] **Step 8: Verify everything**

```bash
dart format --output=none --set-exit-if-changed lib test
git status --short
flutter analyze
flutter test
```

Expected:
- `dart format` prints `Formatted <n> files (0 changed)` and exits 0. If it changes anything, an earlier task
  skipped its format step: run `dart format lib test` and commit the result with this task.
- `git status --short` lists the seven files from Steps 1–7 and nothing else.
- `flutter analyze` prints `No issues found!`
- `flutter test` ends with `All tests passed!`

- [ ] **Step 9: Build the debug APK**

CI builds no APK, so this is the only check of the Gradle side of `url_launcher` (Task 1): `url_launcher_android`
6.3.33 declares `minSdk = 24` and Flutter 3.44.6's `flutter.minSdkVersion` is 24 (`FlutterExtension.kt`), which
`android/app/build.gradle.kts` uses; the manifest's `<queries>` holds the `PROCESS_TEXT` intent and Task 1's `tel`
intent. This is the only task that builds an APK. `flutter clean` is not needed.

```bash
flutter build apk --debug --target-platform android-arm64
ls -lh build/app/outputs/flutter-apk/app-debug.apk
```

Expected: the build ends with `✓ Built build/app/outputs/flutter-apk/app-debug.apk`. The first Gradle run after
adding `url_launcher` compiles the plugin and can take several minutes. `ls -lh` prints the APK's size; #12's build
for the same target was 92,224,884 bytes (88 MB), before #14 added `pdf` and `printing`. Record the new size for the
PR description. If Gradle fails on an SDK level or a manifest merge, stop and report the error; do not raise
`minSdk` or edit the manifest in this task.

- [ ] **Step 10: Commit**

```bash
git add CLAUDE.md .claude/rules/architecture.md .claude/rules/routing-and-navigation.md .claude/rules/localization.md .claude/rules/widgets.md docs/review/2026-10-03-row-7-widget-audit.md docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md
git commit -m "Document debts, the statement route and the shared date helpers" -m "CLAUDE.md lists the debts feature, /customer-statement, url_launcher and the two new core/presentation helpers, and makes home next; architecture.md runs imports debts → sales → products and lets one join feed several streams; routing-and-navigation.md adds the statement's int extra and its redirect to the debts tab; localization.md explains relativeDay and dayMonthYear; widgets.md and the design-system spec make an amount still owed danger; the row 7 audit marks PaymentAllocationPreview, the short date, the relative day and 07b's grouping built." -m "Refs #16" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 11: Review reports (with the user)**

Once the branch is green, run `/code-review` and then `/simplify` on the branch. Save both reports under
`docs/review/`, named for the day they run and the issue: `<date>-issue-16-code-review.md` and
`<date>-issue-16-simplify.md`. Commit them with the fixes the user accepts. Then push, open the PR against `main`
with the user, and squash-merge it only when the user says so.

- [ ] **Step 12: Device run (the user)**

The schema did not change, so the app's data stays: no data clearing. Customers from #12's and #14's runs who still
owe (such as «محمد فتحي» and «مجدي الجنزوري» from #14's list) show on 06 too; the steps below use new customers.
Attach the phone and run `flutter run` (or install the APK from Step 9). Run the list in Arabic, then the English
check, then the large-text check. «N» and «M» stand for the invoice numbers the app gives.

1. **Set up:** on 03, save three آجل sales of one item each, noting each total:
   - «أحمد سعيد», phone «01012345678», plate «س ب ع 2190», «المدفوع دلوقتي» 200 (invoice N);
   - «أحمد سعيد» again (pick him from the suggestions), plate «ط م ر 441», nothing paid (invoice M);
   - «محمود عبد الله», no phone, plate «ق ط ر 1234», nothing paid; then a second sale to him, plate
     «ق ط ر 1234», nothing paid.
2. **06:** tap «المديونيات». The summary shows «إجمالي الديون» in red and «عدد العملاء». Rows run from the largest
   debt down. أحمد's row reads «01012345678 · فاتورتين» with his remaining in red and a chevron; محمود's row has the
   grey «بدون تليفون» badge on its title line and «فاتورتين» under it.
3. **Search:** type «احمد» (no hamza): أحمد shows. Type «٠١٠١٢» in Arabic digits: أحمد shows and محمود does not,
   with no error. Type «441»: أحمد shows (an open plate). Type «zzz»: «مفيش نتايج», and the summary keeps every
   debtor. Clear the search.
4. **07:** tap أحمد. The screen covers the tab bar. The title is «أحمد سعيد», the subtitle «01012345678», with a blue
   phone button. The card reads «المتبقي عليه» in red, «فاتورتين مفتوحتين» and «آخر دفعة النهارده», then
   «+ تسجيل دفعة» full width and the grey «الدفعة بتتوزع تلقائي…» caption. «الفواتير المفتوحة» lists N first: today's
   date with the year, the «لوحة س ب ع 2190» badge, «الإجمالي», «المدفوع» 200 in green, «المتبقي» in red, a green bar
   part filled and «دفعة 200 ج.م · النهارده»; M's bar is empty and its footer «لسه مفيش دفعات». «سجل الدفعات» lists
   «200 ج.م · النهارده» over «على N».
5. **Dial:** tap the phone button. The dialer opens with 01012345678 ready; do not call. Come back to the app.
6. **Open an invoice:** tap N's card. Its invoice (08) opens, «فاتورة N». Back returns to 07.
7. **07b, a payment that closes one invoice and leaves one:**
   - Tap «تسجيل دفعة». The sheet reads «تسجيل دفعة», «أحمد سعيد · عليه … ج.م». The pills are «كل المتبقي · …», then
     «500» and «1,000», each only when below the remaining.
   - Tap «تأكيد الدفعة» with the field empty: «مطلوب». Type 0: «رقم مش صحيح» on confirm. Type more than the
     remaining: «أكبر من المتبقي عليه» on confirm. Each error clears as you type.
   - Type N's remaining plus 100. The field groups thousands as you type. «التوزيع · الأقدم الأول» lists N with
     «هتتقفل» (dark text on light green) and M with 100 and «يفضل … ج.م» in red; «المتبقي عليه بعد الدفعة» shows the
     rest. Tap «تأكيد الدفعة».
   - The sheet closes and a green snackbar reads «اتسجلت دفعة … ج.م · فاتورة N اتقفلت». 07 now reads «فاتورة واحدة
     مفتوحة», the caption is gone, «فواتير خالصة» lists «فاتورة N» with «… · لوحة س ب ع 2190» and «خالصة», and
     «سجل الدفعات» starts with the new payment, «… على N · 100 على M».
8. **Pay the rest:** tap «تسجيل دفعة», then the «كل المتبقي» pill: the field fills with the amount, grouped.
   Confirm. The snackbar reads «… · فاتورة M اتقفلت». 07 shows 0, «مفيش فواتير مفتوحة», no button, no caption and
   no «الفواتير المفتوحة», and stays open. Back: 06 no longer lists أحمد.
9. **A customer without a phone, cleared in one payment:** tap محمود. 07 has no subtitle and no phone button. Pay
   «كل المتبقي». The snackbar reads «… · فاتورتين اتقفلوا». Back: 06 drops him (or shows «مفيش ديون» if no one else
   owes).
10. **02:** tap «المبيعات». Today's four sales to أحمد and محمود show a green «خالصة» badge and no paid line.
11. **English:** Settings → English. 06, 07 and the payment sheet read in English, with dates as «9 October 2026»
    style. Switch back to Arabic.
12. **Large text:** at the largest system font, 06's summary and rows, 07's summary, cards and lists, and the
    payment sheet fit without overflow stripes in the debug build.

Note anything that differs in the PR description.

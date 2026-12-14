import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/view/widgets/reminder_tile.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/reminders.dart';

final _today = DateTime(2026, 7, 10, 15, 30);

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Widget tile(
    Reminder reminder, {
    VoidCallback? onMenu,
    VoidCallback? onAction,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
    double width = 340,
  }) => testApp(
    SizedBox(
      width: width,
      child: ReminderTile(
        reminder: reminder,
        today: _today,
        onMenu: onMenu ?? () {},
        onAction: onAction,
      ),
    ),
    locale: locale,
    textScale: textScale,
  );

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  final sendable = sampleReminder(
    phone: '01012345678',
    remindOn: DateTime(2026, 7, 11),
  );

  testWidgets('a row with a phone shows who, what, which invoice and when', (
    tester,
  ) async {
    await tester.pumpWidget(tile(sendable, onAction: () {}));

    expect(find.text('أحمد سعيد'), findsOneWidget);
    expect(
      find.text(
        '${AppFormat.isolate('Castrol 10W-40')} · فاتورة 1078 · ${AppFormat.isolate('ق ط ر 1234')}',
      ),
      findsOneWidget,
    );
    expect(find.text('المعاد بكره'), findsOneWidget);
    expect(find.text('واتساب'), findsOneWidget);
    expect(find.text('زوّد رقمه'), findsNothing);
    await expectMeetsGuidelines(tester);
  });

  testWidgets('a sent row reads «تم التنبيه» in place of its day', (
    tester,
  ) async {
    await tester.pumpWidget(
      tile(
        sampleReminder(
          phone: '01012345678',
          remindOn: DateTime(2026, 7, 9),
          sentAt: DateTime(2026, 7, 10, 9),
        ),
        onAction: () {},
      ),
    );

    expect(find.text('تم التنبيه'), findsOneWidget);
    expect(find.text('المعاد عدّى من يوم'), findsNothing);
    expect(find.text('واتساب'), findsOneWidget);
    await expectMeetsGuidelines(tester);
  });

  testWidgets('a row with no phone offers to add the number instead', (
    tester,
  ) async {
    await tester.pumpWidget(tile(sampleReminder(), onAction: () {}));

    expect(find.text('زوّد رقمه'), findsOneWidget);
    expect(find.text('واتساب'), findsNothing);
    await expectMeetsGuidelines(tester);
  });

  testWidgets('the button and the row are two taps', (tester) async {
    var menu = 0;
    var action = 0;
    await tester.pumpWidget(
      tile(sendable, onMenu: () => menu++, onAction: () => action++),
    );

    await tester.tap(find.text('واتساب'));
    expect(action, 1);
    expect(menu, 0);

    await tester.tap(find.text('أحمد سعيد'));
    expect(menu, 1);
    expect(action, 1);

    await tester.longPress(find.text('أحمد سعيد'));
    expect(menu, 2);
  });

  testWidgets('a null action disables the button while a send is in flight', (
    tester,
  ) async {
    await tester.pumpWidget(tile(sendable));

    final button = tester.widget<CustomElevatedButton>(
      find.byType(CustomElevatedButton),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('no plate leaves the plate and its separator out', (
    tester,
  ) async {
    await tester.pumpWidget(tile(sampleReminder(plate: null)));

    expect(
      find.text('${AppFormat.isolate('Castrol 10W-40')} · فاتورة 1078'),
      findsOneWidget,
    );
  });

  testWidgets('a blank plate is the same as none', (tester) async {
    await tester.pumpWidget(tile(sampleReminder(plate: '  ')));

    expect(
      find.text('${AppFormat.isolate('Castrol 10W-40')} · فاتورة 1078'),
      findsOneWidget,
    );
  });

  testWidgets('an own-oil row reads «زيت العميل» and no invoice', (
    tester,
  ) async {
    await tester.pumpWidget(
      tile(sampleReminder(saleId: null, oilBrand: '', oilGrade: '')),
    );

    expect(
      find.text('زيت العميل · ${AppFormat.isolate('ق ط ر 1234')}'),
      findsOneWidget,
    );
    expect(find.textContaining('فاتورة'), findsNothing);

    await tester.pumpWidget(tile(sampleReminder(saleId: null)));

    expect(
      find.text(
        '${AppFormat.isolate('Castrol 10W-40')} · زيت العميل · ${AppFormat.isolate('ق ط ر 1234')}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a gearbox row starts «فتيس · »', (tester) async {
    await tester.pumpWidget(
      tile(sampleReminder(kind: OilKind.gearbox, oilGrade: '80W-90')),
    );

    expect(
      find.text(
        'فتيس · ${AppFormat.isolate('Castrol 80W-90')} · فاتورة 1078 · ${AppFormat.isolate('ق ط ر 1234')}',
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(
      tile(
        sampleReminder(
          kind: OilKind.gearbox,
          saleId: null,
          oilBrand: '',
          oilGrade: '',
        ),
      ),
    );

    expect(
      find.text('فتيس · زيت العميل · ${AppFormat.isolate('ق ط ر 1234')}'),
      findsOneWidget,
    );
  });

  testWidgets('an engine sale row is unchanged', (tester) async {
    await tester.pumpWidget(tile(sampleReminder()));

    expect(
      find.text(
        '${AppFormat.isolate('Castrol 10W-40')} · فاتورة 1078 · ${AppFormat.isolate('ق ط ر 1234')}',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('فتيس'), findsNothing);
  });

  testWidgets('an edited product leaves no empty label or stray separator', (
    tester,
  ) async {
    await tester.pumpWidget(
      tile(sampleReminder(oilBrand: '', oilGrade: '', plate: null)),
    );

    expect(find.text('فاتورة 1078'), findsOneWidget);
    expect(find.textContaining('·'), findsNothing);

    await tester.pumpWidget(tile(sampleReminder(oilBrand: '', oilGrade: '')));

    expect(
      find.text('فاتورة 1078 · ${AppFormat.isolate('ق ط ر 1234')}'),
      findsOneWidget,
    );
  });

  testWidgets('the badge is red once the day passed, amber today, blue ahead', (
    tester,
  ) async {
    await tester.pumpWidget(
      tile(sampleReminder(remindOn: DateTime(2026, 7, 5))),
    );
    expect(colorOf(tester, 'المعاد عدّى من 5 أيام'), AppColors.red700);

    await tester.pumpWidget(
      tile(sampleReminder(remindOn: DateTime(2026, 7, 10))),
    );
    expect(colorOf(tester, 'المعاد النهارده'), AppColors.amber700);

    await tester.pumpWidget(
      tile(sampleReminder(remindOn: DateTime(2026, 7, 12))),
    );
    expect(colorOf(tester, 'المعاد بعد يومين'), AppColors.blue700);
  });

  for (final locale in testLocales) {
    for (final (label, width, scale) in [
      ('phone', 340.0, 1.0),
      ('narrow, large text', 288.0, 1.3),
    ]) {
      testWidgets(
        '${locale.languageCode} $label holds with a long name and no overflow',
        (tester) async {
          await tester.pumpWidget(
            tile(
              sampleReminder(
                name: 'عبد الرحمن أبو العلا الشناوي',
                phone: '01012345678',
                remindOn: DateTime(2026, 7, 5),
              ),
              onAction: () {},
              locale: locale,
              textScale: scale,
              width: width,
            ),
          );

          expect(tester.takeException(), isNull);
          await expectMeetsGuidelines(tester);
        },
      );
    }
  }
}

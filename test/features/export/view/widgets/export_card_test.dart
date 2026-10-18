import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/view/widgets/export_card.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';
import 'package:oil/features/sales/model/profit.dart';

import '../../../../support/export.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

const _arabic = ['المخزون', 'النواقص', 'العملاء', 'المبيعات', 'الأرباح'];
const _english = ['Stock', 'Shortages', 'Customers', 'Sales', 'Profits'];

final _buttons = find.byType(CustomElevatedButton);

final _ready = ExportState(
  status: ExportStatus.ready,
  kind: ExportKind.profits,
  data: ProfitsExport(
    month: DateTime(2026, 9),
    profit: Profit(sales: [sampleCostedSale()], expenses: const []),
  ),
);

List<int> _perRow(WidgetTester tester) {
  final rows = <double, int>{};
  for (var index = 0; index < ExportKind.values.length; index++) {
    final top = tester.getTopLeft(_buttons.at(index)).dy;
    rows[top] = (rows[top] ?? 0) + 1;
  }
  return rows.values.toList();
}

void _expectOneLine(WidgetTester tester, String label) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
  expect(
    paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: label.length),
    ),
    hasLength(1),
    reason: label,
  );
}

void main() {
  setUpAll(loadAppFonts);

  Future<FakeExportCubit> pump(
    WidgetTester tester, {
    double width = 412,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = FakeExportCubit();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<ExportCubit>.value(
        value: cubit,
        child: testApp(
          const ExportCard(),
          locale: locale,
          textScale: textScale,
        ),
      ),
    );
    return cubit;
  }

  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';
    final labels = arabic ? _arabic : _english;

    testWidgets(
      'shows the title and the five labels in order, ${locale.languageCode}',
      (tester) async {
        await pump(tester, locale: locale);

        expect(
          find.text(arabic ? 'تصدير Excel' : 'Export to Excel'),
          findsOneWidget,
        );
        final buttons = tester.widgetList<CustomElevatedButton>(_buttons);
        expect([
          for (final button in buttons) (button.child as Text).data,
        ], labels);
        for (final button in buttons) {
          expect(button.icon, AppIcons.spreadsheet);
          expect(button.variant, ButtonVariant.tonal);
          expect(button.tone, AppTone.success);
          expect(button.size, ButtonSize.compact);
        }
      },
    );

    testWidgets('meets the guidelines at 390 wide, ${locale.languageCode}', (
      tester,
    ) async {
      await pump(tester, width: 390, locale: locale);

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }

  testWidgets('a tap exports its kind', (tester) async {
    final cubit = await pump(tester);

    for (final label in _arabic) {
      await tester.tap(find.text(label));
    }

    expect(cubit.exported, ExportKind.values);
  });

  testWidgets('busy disables all five and spins the tapped one', (
    tester,
  ) async {
    final cubit = await pump(tester);

    cubit.push(
      const ExportState(
        status: ExportStatus.inProgress,
        kind: ExportKind.sales,
      ),
    );
    await tester.pump();

    final buttons = tester.widgetList<CustomElevatedButton>(_buttons);
    expect([
      for (final button in buttons) button.onPressed,
    ], everyElement(isNull));
    expect(
      [for (final button in buttons) button.isLoading],
      [false, false, false, true, false],
    );
    expect(
      find.descendant(
        of: _buttons.at(3),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    expect(find.text('المبيعات'), findsNothing);

    await tester.tap(find.text('المخزون'));
    expect(cubit.exported, isEmpty);
  });

  testWidgets('ready shares the file, then calls done', (tester) async {
    final calls = mockShare();
    final cubit = await pump(tester);

    cubit.push(_ready);
    await tester.pump();

    expect([
      for (final button in tester.widgetList<CustomElevatedButton>(_buttons))
        button.onPressed,
    ], everyElement(isNull));

    await settleShare(tester, calls);

    expect(calls, hasLength(1));
    expect(calls.single.method, 'share');
    final paths = calls.single.arguments['paths'] as List;
    final path = paths.single as String;
    expect(path, endsWith('/الأرباح_سبتمبر_2026.xlsx'));
    expect(calls.single.arguments['mimeTypes'], [xlsxMimeType]);
    expect(decodeXlsx(File(path).readAsBytesSync()).tables.keys, [
      'ملخص يومي',
      'الأرباح بالفاتورة',
      'المصروفات',
    ]);
    expect(cubit.doneCalls, 1);
    expect(find.text('حصلت مشكلة، حاول تاني'), findsNothing);
    expect([
      for (final button in tester.widgetList<CustomElevatedButton>(_buttons))
        button.onPressed,
    ], everyElement(isNotNull));
  });

  testWidgets('a refused share shows the generic error and calls done', (
    tester,
  ) async {
    final calls = mockShare(error: PlatformException(code: 'refused'));
    final cubit = await pump(tester);

    cubit.push(_ready);
    await settleShare(tester, calls);

    expect(calls, hasLength(1));
    expect(find.text('حصلت مشكلة، حاول تاني'), findsOneWidget);
    expect(cubit.doneCalls, 1);
    expect([
      for (final button in tester.widgetList<CustomElevatedButton>(_buttons))
        button.onPressed,
    ], everyElement(isNotNull));
    await settleSnackBar(tester);
  });

  testWidgets('a failed export shows the localized failure', (tester) async {
    final cubit = await pump(tester);

    cubit.push(
      const ExportState(
        status: ExportStatus.failed,
        kind: ExportKind.stock,
        failure: DatabaseFailure('x'),
      ),
    );
    await tester.pump();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect([
      for (final button in tester.widgetList<CustomElevatedButton>(_buttons))
        button.onPressed,
    ], everyElement(isNotNull));
    await settleSnackBar(tester);
  });

  for (final (locale, width, textScale, rows) in [
    (AppLocales.arabic, 412.0, 1.0, [3, 2]),
    (AppLocales.arabic, 700.0, 1.0, [3, 2]),
    (AppLocales.arabic, 390.0, 1.0, [2, 2, 1]),
    (AppLocales.arabic, 320.0, 1.0, [2, 2, 1]),
    (AppLocales.arabic, 360.0, 2.0, [1, 1, 1, 1, 1]),
    (AppLocales.english, 412.0, 1.0, [2, 2, 1]),
    (AppLocales.english, 390.0, 1.0, [2, 2, 1]),
    (AppLocales.english, 360.0, 2.0, [1, 1, 1, 1, 1]),
  ]) {
    testWidgets(
      '${locale.languageCode} at $width wide and ${textScale}x: $rows, equal widths, one line each',
      (tester) async {
        await pump(tester, width: width, locale: locale, textScale: textScale);

        expect(tester.getSize(find.byType(Wrap)).width, width - 60);
        expect(_perRow(tester), rows);
        final widths = {
          for (var index = 0; index < ExportKind.values.length; index++)
            tester.getSize(_buttons.at(index)).width,
        };
        expect(widths, hasLength(1));
        for (final label in locale.languageCode == 'ar' ? _arabic : _english) {
          _expectOneLine(tester, label);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('rows leave 12 between the visible fills', (tester) async {
    await pump(tester, width: 390);

    final fill = find.descendant(
      of: _buttons.at(0),
      matching: find.byType(Material),
    );
    final below = find.descendant(
      of: _buttons.at(2),
      matching: find.byType(Material),
    );
    expect(_perRow(tester), [2, 2, 1]);
    expect(
      tester.getTopLeft(below.first).dy - tester.getBottomLeft(fill.first).dy,
      12,
    );
  });

  testWidgets('an English app still shares the Arabic file', (tester) async {
    final calls = mockShare();
    final cubit = await pump(tester, locale: AppLocales.english);

    cubit.push(_ready);
    await settleShare(tester, calls);

    final path = (calls.single.arguments['paths'] as List).single as String;
    expect(path, endsWith('/الأرباح_سبتمبر_2026.xlsx'));
    expect(decodeXlsx(File(path).readAsBytesSync()).tables.keys, [
      'ملخص يومي',
      'الأرباح بالفاتورة',
      'المصروفات',
    ]);
    await settleSnackBar(tester);
  });
}

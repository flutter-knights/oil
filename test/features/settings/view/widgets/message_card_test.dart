import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/settings/model/message_settings.dart';
import 'package:oil/features/settings/view/widgets/message_card.dart';
import 'package:oil/features/settings/view_model/message_settings_cubit.dart';

import '../../../../support/hydrated_storage_stub.dart';
import '../../../../support/pump_app.dart';

const _cash = 'إجمالي الحساب في فاتورة الكاش';
const _debt = 'إجمالي الحساب في فاتورة الآجل';
const _line = 'نص السطر';
const _default = 'إجمالي حسابك لحد النهارده: 6,840 ج.م';

void main() {
  late MessageSettingsCubit cubit;

  setUpAll(loadAppFonts);

  setUp(() {
    installHydratedStorageStub();
    cubit = MessageSettingsCubit();
    addTearDown(cubit.close);
  });

  Future<void> pump(WidgetTester tester, {double textScale = 1}) =>
      tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: testApp(
            const SingleChildScrollView(child: MessageCard()),
            framed: false,
            textScale: textScale,
          ),
        ),
      );

  final field = find.descendant(
    of: find.byType(CustomTextInput),
    matching: find.byType(TextField),
  );

  testWidgets('shows both switches on and the default line', (tester) async {
    await pump(tester);

    expect(find.text('رسالة الواتساب'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch).at(0)).value, isTrue);
    expect(tester.widget<Switch>(find.byType(Switch).at(1)).value, isTrue);
    expect(find.text(_default), findsOneWidget);
  });

  testWidgets('each switch changes its own setting', (tester) async {
    await pump(tester);

    await tester.tap(find.byType(Switch).at(0));
    await tester.pump();
    expect(cubit.state.onCash, isFalse);
    expect(cubit.state.onDebt, isTrue);

    await tester.tap(find.byType(Switch).at(1));
    await tester.pump();
    expect(cubit.state.onDebt, isFalse);
  });

  testWidgets('with both switches off the line row is disabled and says why', (
    tester,
  ) async {
    cubit
      ..cashChanged(false)
      ..debtChanged(false);
    await pump(tester);

    expect(find.text('شغّل واحد من الاتنين الأول'), findsOneWidget);
    await tester.tap(find.text(_line));
    await tester.pumpAndSettle();
    expect(find.byType(CustomTextInput), findsNothing);
  });

  testWidgets('the row opens a sheet with the default text and a preview', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text(_line));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(field).controller!.text,
      'إجمالي حسابك لحد النهارده: {owed} ج.م',
    );
    expect(find.text(_default), findsWidgets);
  });

  testWidgets('saving a changed line stores it and the row shows it', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text(_line));
    await tester.pumpAndSettle();

    await tester.enterText(field, 'حسابك معانا: {owed} جنيه');
    await tester.pump();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(cubit.state.balanceLine, 'حسابك معانا: {owed} جنيه');
    expect(find.text('حسابك معانا: 6,840 جنيه'), findsOneWidget);
    expect(find.byType(CustomTextInput), findsNothing);
  });

  testWidgets('a line without the amount shows the error and cannot be saved', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text(_line));
    await tester.pumpAndSettle();

    await tester.enterText(field, 'حسابك معانا');
    await tester.pump();

    expect(find.text('لازم يكون فيه {owed} عشان المبلغ يظهر'), findsOneWidget);
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(cubit.state.balanceLine, isNull);
    expect(find.byType(CustomTextInput), findsOneWidget);
  });

  testWidgets('an empty line is required', (tester) async {
    await pump(tester);
    await tester.tap(find.text(_line));
    await tester.pumpAndSettle();

    await tester.enterText(field, '');
    await tester.pump();

    expect(find.text('مطلوب'), findsOneWidget);
  });

  testWidgets('«إدراج المبلغ» puts the tag where the cursor is', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text(_line));
    await tester.pumpAndSettle();
    await tester.enterText(field, 'حسابك ');
    await tester.pump();

    await tester.tap(find.text('إدراج المبلغ'));
    await tester.pump();

    expect(tester.widget<TextField>(field).controller!.text, 'حسابك {owed}');
    expect(find.text('حسابك 6,840'), findsOneWidget);
  });

  testWidgets('the field refuses asterisks and new lines', (tester) async {
    await pump(tester);
    await tester.tap(find.text(_line));
    await tester.pumpAndSettle();

    await tester.enterText(field, '*حسابك* {owed}');
    await tester.pump();

    expect(tester.widget<TextField>(field).controller!.text, 'حسابك {owed}');
  });

  testWidgets('«رجّع الأصلي» is off until a line was saved, then restores', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text(_line));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OutlinedButton>(
            find.ancestor(
              of: find.text('رجّع الأصلي'),
              matching: find.byType(OutlinedButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    cubit.lineSaved('حسابك {owed}');
    await tester.pump();
    await tester.tap(find.text(_line));
    await tester.pumpAndSettle();
    await tester.tap(find.text('رجّع الأصلي'));
    await tester.pumpAndSettle();

    expect(cubit.state, const MessageSettings());
    expect(find.text(_default), findsOneWidget);
  });

  testWidgets('holds at 1.3x text', (tester) async {
    await pump(tester, textScale: 1.3);

    expect(tester.takeException(), isNull);
    expect(find.text(_cash), findsOneWidget);
    expect(find.text(_debt), findsOneWidget);
  });
}

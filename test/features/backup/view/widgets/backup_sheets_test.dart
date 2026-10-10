import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/features/backup/view/widgets/backup_copies_sheet.dart';
import 'package:oil/features/backup/view/widgets/found_copies_sheet.dart';
import 'package:oil/features/backup/view/widgets/restore_confirm_sheet.dart';

import '../../../../support/backup.dart';
import '../../../../support/pump_app.dart';

final _today = DateTime(2026, 10, 10);

final _copies = [
  sampleCopy(id: 'copy-3', createdAt: DateTime(2026, 10, 10, 14, 14)),
  sampleCopy(id: 'copy-2', createdAt: DateTime(2026, 10, 9, 21, 5)),
  sampleCopy(id: 'copy-1', createdAt: DateTime(2026, 10, 7, 9, 30)),
];

const _arabic = (
  when: ['النهارده 2:14 م', 'امبارح 9:05 م', '7 أكتوبر 9:30 ص'],
  choose: 'اختار نسخة',
  confirmTitle: 'ترجّع النسخة دي؟',
  confirmBody:
      'كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.',
  warning: 'في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.',
  foundTitle: 'في نسخ على الحساب ده',
  foundBody:
      'آخر نسخة: النهارده 2:14 م. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.',
  restore: 'استرجاع نسخة',
  cancel: 'إلغاء',
  thisPhone: 'نسخ الموبايل ده',
);

const _english = (
  when: ['Today 2:14 PM', 'Yesterday 9:05 PM', '7 October 9:30 AM'],
  choose: 'Choose a copy',
  confirmTitle: 'Restore this copy?',
  confirmBody:
      "All the shop's data on this phone will be replaced with this copy's.",
  warning:
      "This phone has changes that aren't backed up yet; they will be lost.",
  foundTitle: 'This account already has copies',
  foundBody:
      'Last copy: Today 2:14 PM. Backing up this phone replaces the old copies.',
  restore: 'Restore a copy',
  cancel: 'Cancel',
  thisPhone: 'Back up this phone',
);

Future<List<Object?>> _open(
  WidgetTester tester,
  Future<Object?> Function(BuildContext context) show, {
  Locale locale = AppLocales.arabic,
}) async {
  final results = <Object?>[];
  await tester.pumpWidget(
    launcherApp(
      (context) async => results.add(await show(context)),
      locale: locale,
    ),
  );
  await tester.tap(find.text('افتح'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  for (final locale in testLocales) {
    final text = locale.languageCode == 'ar' ? _arabic : _english;

    testWidgets(
      'the copies sheet lists them in order and pops the tapped one, ${locale.languageCode}',
      (tester) async {
        final results = await _open(
          tester,
          (context) =>
              showBackupCopiesSheet(context, copies: _copies, today: _today),
          locale: locale,
        );

        expect(find.text(text.choose), findsOneWidget);
        expect([
          for (final tile in tester.widgetList<AppListTile>(
            find.byType(AppListTile),
          ))
            tile.title,
        ], text.when);
        await expectMeetsGuidelines(tester);

        await tester.tap(find.text(text.when[1]));
        await tester.pumpAndSettle();

        expect(results, [_copies[1]]);
      },
    );

    testWidgets(
      'the confirmation names the copy and warns while pending, ${locale.languageCode}',
      (tester) async {
        await _open(
          tester,
          (context) => showRestoreConfirmSheet(
            context,
            _copies[1],
            today: _today,
            pending: true,
          ),
          locale: locale,
        );

        expect(find.text(text.confirmTitle), findsOneWidget);
        expect(find.text(text.when[1]), findsOneWidget);
        expect(find.text(text.confirmBody), findsOneWidget);
        expect(
          tester.widget<Text>(find.text(text.warning)).style?.color,
          AppTone.danger.colors.color,
        );
        expect(find.text(text.restore), findsOneWidget);
        expect(find.text(text.cancel), findsOneWidget);
        await expectMeetsGuidelines(tester);
      },
    );

    testWidgets('the question names the latest copy, ${locale.languageCode}', (
      tester,
    ) async {
      await _open(
        tester,
        (context) =>
            showFoundCopiesSheet(context, _copies.first, today: _today),
        locale: locale,
      );

      expect(find.text(text.foundTitle), findsOneWidget);
      expect(find.text(text.foundBody), findsOneWidget);
      expect(find.text(text.restore), findsOneWidget);
      expect(find.text(text.thisPhone), findsOneWidget);
      await expectMeetsGuidelines(tester);
    });
  }

  testWidgets('the confirmation does not warn without pending', (tester) async {
    await _open(
      tester,
      (context) => showRestoreConfirmSheet(
        context,
        _copies[1],
        today: _today,
        pending: false,
      ),
    );

    expect(find.text(_arabic.confirmBody), findsOneWidget);
    expect(find.text(_arabic.warning), findsNothing);
  });

  for (final (button, expected) in [
    (_arabic.restore, true),
    (_arabic.cancel, false),
  ]) {
    testWidgets('«$button» closes the confirmation with $expected', (
      tester,
    ) async {
      final results = await _open(
        tester,
        (context) => showRestoreConfirmSheet(
          context,
          _copies[1],
          today: _today,
          pending: false,
        ),
      );

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();

      expect(results, [expected]);
    });
  }

  for (final (button, expected) in [
    (_arabic.restore, true),
    (_arabic.thisPhone, false),
  ]) {
    testWidgets('«$button» closes the question with $expected', (tester) async {
      final results = await _open(
        tester,
        (context) =>
            showFoundCopiesSheet(context, _copies.first, today: _today),
      );

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();

      expect(results, [expected]);
    });
  }
}

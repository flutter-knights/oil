import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/app/theme/typography_styles.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/widgets/app_bottom_sheet.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/section_card.dart';
import 'package:oil/features/backup/model/backup_copy.dart';
import 'package:oil/features/backup/view/widgets/backup_card.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';

import '../../../../support/backup.dart';
import '../../../../support/pump_app.dart';

final _today = DateTime(2026, 10, 10);
final _copies = [
  sampleCopy(id: 'copy-2', createdAt: DateTime(2026, 10, 10, 14, 14)),
  sampleCopy(id: 'copy-1', createdAt: DateTime(2026, 10, 9, 21, 5)),
];

final _buttons = find.byType(CustomElevatedButton);
final _cardColumn = find
    .descendant(of: find.byType(SectionCard), matching: find.byType(Column))
    .first;
final _headerIcon = find.byWidgetPredicate(
  (widget) =>
      widget is Icon && widget.icon == AppIcons.backup && widget.size == 22,
);

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(AppBottomSheet), matching: find.text(text));

Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

BackupState _state({
  DateTime? today,
  BackupStatus status = BackupStatus.idle,
  DateTime? lastBackupAt,
  bool pending = false,
  BackupHealth health = BackupHealth.ok,
  Failure? failure,
  List<BackupCopy> copies = const [],
}) => BackupState(
  today: today ?? _today,
  lastBackupAt: lastBackupAt,
  linked: true,
  pending: pending,
  health: health,
  status: status,
  failure: failure,
  copies: copies,
);

void main() {
  setUpAll(loadAppFonts);

  Future<FakeBackupCubit> pump(
    WidgetTester tester, {
    BackupState? state,
    double width = 412,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = FakeBackupCubit(state ?? _state());
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<BackupCubit>.value(
        value: cubit,
        child: testApp(
          const BackupCard(),
          locale: locale,
          textScale: textScale,
        ),
      ),
    );
    return cubit;
  }

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  for (final (locale, title, note, now, restore, last) in [
    (
      AppLocales.arabic,
      'النسخ الاحتياطي · Google Drive',
      'بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع',
      'نسخ دلوقتي',
      'استرجاع نسخة',
      'آخر نسخة: النهارده 2:14 م',
    ),
    (
      AppLocales.english,
      'Backup · Google Drive',
      'Keeps the last 3 copies · resumes on its own when the internet is back',
      'Back up now',
      'Restore a copy',
      'Last backup: Today 2:14 PM',
    ),
  ]) {
    testWidgets(
      'shows the header, the line, the note and both buttons, ${locale.languageCode}',
      (tester) async {
        await pump(
          tester,
          state: _state(lastBackupAt: DateTime(2026, 10, 10, 14, 14)),
          locale: locale,
        );

        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(label: title, isHeader: true),
        );
        expect(colorOf(tester, last), AppTone.success.colors.color);
        expect(find.text(note), findsOneWidget);
        final [backUp, choose] = tester
            .widgetList<CustomElevatedButton>(_buttons)
            .toList();
        expect((backUp.child as Text).data, now);
        expect(backUp.variant, ButtonVariant.tonal);
        expect(backUp.tone, AppTone.info);
        expect(backUp.icon, AppIcons.backup);
        expect((choose.child as Text).data, restore);
        expect(choose.variant, ButtonVariant.ghost);
        expect(choose.icon, AppIcons.restore);
        await expectMeetsGuidelines(tester);
      },
    );
  }

  for (final (name, state, line, color) in [
    (
      'never',
      _state(),
      'لسه ما اتعملتش نسخة',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'today',
      _state(lastBackupAt: DateTime(2026, 10, 10, 14, 14)),
      'آخر نسخة: النهارده 2:14 م',
      AppTone.success.colors.color,
    ),
    (
      'yesterday',
      _state(lastBackupAt: DateTime(2026, 10, 9, 21, 5)),
      'آخر نسخة: امبارح 9:05 م',
      AppTone.success.colors.color,
    ),
    (
      'checking',
      _state(status: BackupStatus.checking),
      'بيتنسخ دلوقتي…',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'backing up',
      _state(
        status: BackupStatus.backingUp,
        lastBackupAt: DateTime(2026, 10, 9, 21, 5),
      ),
      'بيتنسخ دلوقتي…',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'automatic',
      _state(
        status: BackupStatus.autoBackingUp,
        pending: true,
        health: BackupHealth.offline,
      ),
      'بيتنسخ دلوقتي…',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'restoring',
      _state(status: BackupStatus.restoring, health: BackupHealth.failed),
      'بيسترجع النسخة…',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'offline and pending',
      _state(
        lastBackupAt: DateTime(2026, 10, 9, 21, 5),
        pending: true,
        health: BackupHealth.offline,
      ),
      'هيتنسخ أول ما النت يرجع',
      AppTone.warning.colors.color,
    ),
    (
      'offline with nothing pending',
      _state(
        lastBackupAt: DateTime(2026, 10, 9, 21, 5),
        health: BackupHealth.offline,
      ),
      'آخر نسخة: امبارح 9:05 م',
      AppTone.success.colors.color,
    ),
    (
      'failed',
      _state(
        lastBackupAt: DateTime(2026, 10, 9, 21, 5),
        pending: true,
        health: BackupHealth.failed,
      ),
      'آخر محاولة نسخ ما نجحتش',
      AppTone.danger.colors.color,
    ),
  ]) {
    testWidgets('the line when $name: «$line»', (tester) async {
      await pump(tester, state: state);

      expect(colorOf(tester, line), color);
      expect(
        tester.widget<Icon>(_headerIcon).color,
        AppTone.success.colors.color,
      );
    });
  }

  const unsaved = 'في تغييرات لسه ما اتنسختش';
  for (final (name, state, shown) in [
    (
      'changes wait after a good run',
      _state(lastBackupAt: DateTime(2026, 10, 10, 14, 14), pending: true),
      true,
    ),
    ('changes wait with no copy yet', _state(pending: true), true),
    (
      'changes wait after a failed run',
      _state(
        lastBackupAt: DateTime(2026, 10, 9, 21, 5),
        pending: true,
        health: BackupHealth.failed,
      ),
      true,
    ),
    (
      'nothing waits',
      _state(lastBackupAt: DateTime(2026, 10, 10, 14, 14)),
      false,
    ),
    (
      'offline, whose line already says it waits',
      _state(pending: true, health: BackupHealth.offline),
      false,
    ),
    (
      'an upload runs',
      _state(pending: true, status: BackupStatus.autoBackingUp),
      false,
    ),
    ('unlinked', BackupState(today: _today, pending: true), false),
  ]) {
    testWidgets('«$unsaved» ${shown ? 'shows' : 'hides'} when $name', (
      tester,
    ) async {
      await pump(tester, state: state);

      if (shown) {
        expect(colorOf(tester, unsaved), lightColorScheme.onSurfaceVariant);
      } else {
        expect(find.text(unsaved), findsNothing);
      }
    });
  }

  testWidgets('the line follows a change that keeps the status', (
    tester,
  ) async {
    final cubit = await pump(tester);
    final last = DateTime(2026, 10, 10, 14, 14);
    final tomorrow = DateTime(2026, 10, 11);

    cubit.push(_state(lastBackupAt: last));
    await _settle(tester);
    expect(find.text('آخر نسخة: النهارده 2:14 م'), findsOneWidget);

    cubit.push(_state(today: tomorrow, lastBackupAt: last));
    await _settle(tester);
    expect(find.text('آخر نسخة: امبارح 2:14 م'), findsOneWidget);

    cubit.push(
      _state(today: tomorrow, lastBackupAt: last, health: BackupHealth.offline),
    );
    await _settle(tester);
    expect(find.text('آخر نسخة: امبارح 2:14 م'), findsOneWidget);

    cubit.push(
      _state(
        today: tomorrow,
        lastBackupAt: last,
        health: BackupHealth.offline,
        pending: true,
      ),
    );
    await _settle(tester);
    expect(find.text('هيتنسخ أول ما النت يرجع'), findsOneWidget);

    cubit.push(
      _state(
        today: tomorrow,
        lastBackupAt: last,
        health: BackupHealth.failed,
        pending: true,
      ),
    );
    await _settle(tester);
    expect(find.text('آخر محاولة نسخ ما نجحتش'), findsOneWidget);
  });

  testWidgets('the buttons back up and choose a copy', (tester) async {
    final cubit = await pump(tester);

    await tester.tap(find.text('نسخ دلوقتي'));
    await tester.tap(find.text('استرجاع نسخة'));

    expect(cubit.calls, ['backUp', 'chooseCopy']);
  });

  for (final (status, spinning) in [
    (BackupStatus.checking, [true, false]),
    (BackupStatus.backingUp, [true, false]),
    (BackupStatus.found, [true, false]),
    (BackupStatus.listing, [false, true]),
    (BackupStatus.choosing, [false, true]),
    (BackupStatus.restoring, [false, true]),
    (BackupStatus.autoBackingUp, [false, false]),
  ]) {
    testWidgets('${status.name} disables both and spins $spinning', (
      tester,
    ) async {
      final cubit = await pump(
        tester,
        state: _state(status: status, copies: _copies),
      );

      final buttons = tester.widgetList<CustomElevatedButton>(_buttons);
      expect([
        for (final button in buttons) button.onPressed,
      ], everyElement(isNull));
      expect([for (final button in buttons) button.isLoading], spinning);

      await tester.tap(_buttons.first, warnIfMissed: false);
      await tester.tap(_buttons.last, warnIfMissed: false);
      expect(cubit.calls, isEmpty);
    });
  }

  for (final (name, state, message, icon) in [
    (
      'backed up',
      _state(status: BackupStatus.backedUp),
      'اتعملت نسخة احتياطية',
      AppIcons.success,
    ),
    (
      'restored',
      _state(status: BackupStatus.restored),
      'اترجعت النسخة',
      AppIcons.success,
    ),
    (
      'failed offline',
      _state(status: BackupStatus.failed, failure: const NetworkFailure('x')),
      'مفيش نت، اتأكد من الاتصال وحاول تاني',
      AppIcons.error,
    ),
    (
      'failed authorization',
      _state(
        status: BackupStatus.failed,
        failure: const UnauthorizedFailure('x'),
      ),
      'ما قدرناش نوصل لحساب جوجل، حاول تاني',
      AppIcons.error,
    ),
  ]) {
    testWidgets('$name shows «$message»', (tester) async {
      final cubit = await pump(tester);

      cubit.push(state);
      await _settle(tester);

      expect(find.text(message), findsOneWidget);
      expect(find.byIcon(icon), findsOneWidget);
      await settleSnackBar(tester);
    });
  }

  testWidgets('a change that keeps the status shows no second snackbar', (
    tester,
  ) async {
    final cubit = await pump(tester);

    cubit.push(_state(status: BackupStatus.backedUp));
    await _settle(tester);
    expect(find.text('اتعملت نسخة احتياطية'), findsOneWidget);
    await settleSnackBar(tester);
    expect(find.text('اتعملت نسخة احتياطية'), findsNothing);

    cubit.push(_state(status: BackupStatus.backedUp, pending: true));
    await _settle(tester);

    expect(find.text('اتعملت نسخة احتياطية'), findsNothing);
    expect(find.byIcon(AppIcons.success), findsNothing);
  });

  testWidgets('a cancelled failure says nothing', (tester) async {
    final cubit = await pump(tester);

    cubit.push(
      _state(status: BackupStatus.failed, failure: const CancelledFailure('x')),
    );
    await _settle(tester);

    expect(find.byIcon(AppIcons.error), findsNothing);
    expect(find.byIcon(AppIcons.success), findsNothing);
  });

  for (final (name, answer, call) in [
    (
      'restoring instead',
      (WidgetTester tester) => tester.tap(_inSheet('استرجاع نسخة')),
      'restoreInstead',
    ),
    (
      'backing this phone up',
      (WidgetTester tester) => tester.tap(_inSheet('نسخ الموبايل ده')),
      'backUpOver',
    ),
    (
      'dismissing',
      (WidgetTester tester) => tester.tapAt(const Offset(200, 20)),
      'cancelRestore',
    ),
  ]) {
    testWidgets('found asks with the latest copy; $name calls $call', (
      tester,
    ) async {
      final cubit = await pump(tester);

      cubit.push(_state(status: BackupStatus.found, copies: _copies));
      await _settle(tester);

      expect(
        _inSheet(
          'آخر نسخة: النهارده 2:14 م. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.',
        ),
        findsOneWidget,
      );

      await answer(tester);
      await _settle(tester);

      expect(cubit.calls, [call]);
      expect(find.byType(AppBottomSheet), findsNothing);
    });
  }

  testWidgets('choosing lists the copies, confirms and restores the pick', (
    tester,
  ) async {
    final cubit = await pump(tester);

    cubit.push(
      _state(status: BackupStatus.choosing, copies: _copies, pending: true),
    );
    await _settle(tester);
    expect(_inSheet('النهارده 2:14 م'), findsOneWidget);

    await tester.tap(_inSheet('امبارح 9:05 م'));
    await _settle(tester);
    expect(_inSheet('ترجّع النسخة دي؟'), findsOneWidget);
    expect(
      _inSheet('في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.'),
      findsOneWidget,
    );

    await tester.tap(_inSheet('استرجاع نسخة'));
    await _settle(tester);

    expect(cubit.calls, ['restore']);
    expect(cubit.restored, [_copies[1]]);
  });

  testWidgets('a cancelled confirmation cancels the restore', (tester) async {
    final cubit = await pump(tester);

    cubit.push(_state(status: BackupStatus.choosing, copies: _copies));
    await _settle(tester);
    await tester.tap(_inSheet('النهارده 2:14 م'));
    await _settle(tester);
    expect(
      _inSheet('في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.'),
      findsNothing,
    );

    await tester.tap(_inSheet('إلغاء'));
    await _settle(tester);

    expect(cubit.calls, ['cancelRestore']);
  });

  testWidgets('a dismissed list cancels the restore', (tester) async {
    final cubit = await pump(tester);

    cubit.push(_state(status: BackupStatus.choosing, copies: _copies));
    await _settle(tester);
    await tester.tapAt(const Offset(200, 20));
    await _settle(tester);

    expect(cubit.calls, ['cancelRestore']);
    expect(cubit.restored, isEmpty);
    expect(find.byType(AppBottomSheet), findsNothing);
  });

  testWidgets('a dismissed confirmation never restores', (tester) async {
    final cubit = await pump(tester);

    cubit.push(_state(status: BackupStatus.choosing, copies: _copies));
    await _settle(tester);
    await tester.tap(_inSheet('امبارح 9:05 م'));
    await _settle(tester);
    expect(_inSheet('ترجّع النسخة دي؟'), findsOneWidget);

    await tester.tapAt(const Offset(200, 20));
    await _settle(tester);

    expect(cubit.calls, ['cancelRestore']);
    expect(cubit.restored, isEmpty);
    expect(find.byType(AppBottomSheet), findsNothing);
  });

  testWidgets('choosing with no copies says so and cancels', (tester) async {
    final cubit = await pump(tester);

    cubit.push(_state(status: BackupStatus.choosing));
    await _settle(tester);

    expect(find.text('مفيش نسخ على حساب جوجل ده'), findsOneWidget);
    expect(find.byType(AppBottomSheet), findsNothing);
    expect(cubit.calls, ['cancelRestore']);
    cubit.push(_state());
    await settleSnackBar(tester);
  });

  for (final (locale, title) in [
    (AppLocales.arabic, 'النسخ الاحتياطي · Google Drive'),
    (AppLocales.english, 'Backup · Google Drive'),
  ]) {
    for (final (textScale, lines) in [(1.0, 1), (2.0, 2)]) {
      testWidgets(
        '${locale.languageCode} at 320 wide and ${textScale}x fits, a $lines-line title',
        (tester) async {
          await pump(
            tester,
            state: _state(lastBackupAt: DateTime(2026, 10, 9, 21, 5)),
            width: 320,
            locale: locale,
            textScale: textScale,
          );

          expect(tester.takeException(), isNull);
          expect(
            tester
                .renderObject<RenderParagraph>(find.text(title))
                .didExceedMaxLines,
            isFalse,
          );
          expect(
            tester.getSize(find.text(title)).height,
            closeTo(
              TS.bold15.fontSize! * TS.bold15.height! * textScale * lines,
              1,
            ),
          );
          expect(
            tester.getSize(_buttons.first).width,
            tester.getSize(_buttons.last).width,
          );
        },
      );
    }
  }

  for (final locale in [AppLocales.arabic, AppLocales.english]) {
    for (final (width, textScale, stacked) in [
      (390.0, 1.0, false),
      (320.0, 1.0, false),
      (320.0, 1.5, true),
      (360.0, 2.0, true),
    ]) {
      testWidgets('${locale.languageCode} at $width wide and ${textScale}x '
          '${stacked ? 'stacks' : 'sets side by side'} the buttons', (
        tester,
      ) async {
        await pump(tester, width: width, locale: locale, textScale: textScale);

        expect(tester.takeException(), isNull);
        final backUp = tester.getRect(_buttons.first);
        final choose = tester.getRect(_buttons.last);
        final inside = tester.getSize(_cardColumn).width;
        if (stacked) {
          expect(choose.top, greaterThan(backUp.bottom));
          expect(backUp.width, inside);
          expect(choose.width, inside);
        } else {
          expect(choose.top, backUp.top);
          expect(backUp.width, choose.width);
          expect(backUp.width, lessThan(inside / 2));
        }
      });
    }
  }
}

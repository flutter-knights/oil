import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_radii.dart';
import 'package:oil/app/theme/app_spacing.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';
import 'package:oil/features/home/view/widgets/backup_status_chip.dart';
import 'package:oil/features/home/view/widgets/home_header.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  final lastBackupAt = DateTime(2026, 9, 25, 14, 14);

  BackupState linked({
    DateTime? lastBackupAt,
    BackupHealth health = BackupHealth.ok,
    bool pending = false,
    BackupStatus status = BackupStatus.idle,
  }) => BackupState(
    today: sampleToday,
    linked: true,
    lastBackupAt: lastBackupAt,
    health: health,
    pending: pending,
    status: status,
  );

  Future<void> pump(
    WidgetTester tester, {
    String shopName = 'زيوت التحرير',
    BackupState? backup,
    VoidCallback? onBackupTap,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => tester.pumpWidget(
    testApp(
      Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomeHeader(
              shopName: shopName,
              today: sampleToday,
              backup: backup ?? linked(),
              onBackupTap: onBackupTap ?? () {},
            ),
          ],
        ),
      ),
      framed: false,
      locale: locale,
      textScale: textScale,
    ),
  );

  Finder pill() => find.byType(BackupStatusChip);

  for (final (locale, name, date) in [
    (AppLocales.arabic, 'Tahrir Oils', 'الجمعة 25 سبتمبر 2026'),
    (AppLocales.english, 'زيوت التحرير', 'Friday 25 September 2026'),
  ]) {
    testWidgets(
      'the given name heads today\'s date as typed, white on blue, ${locale.languageCode}',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pump(tester, shopName: name, locale: locale);

        expect(
          tester.getSemantics(find.text(name)),
          isSemantics(label: name, isHeader: true, namesRoute: true),
        );
        expect(
          tester.widget<Text>(find.text(name)).style!.color,
          AppColors.white,
        );
        expect(
          tester.widget<Text>(find.text(date)).style!.color,
          AppColors.white,
        );
        expect(
          tester
              .widget<ColoredBox>(
                find.descendant(
                  of: find.byType(HomeHeader),
                  matching: find.byType(ColoredBox),
                ),
              )
              .color,
          AppColors.blue600,
        );
        await expectMeetsGuidelines(tester);
        handle.dispose();
      },
    );
  }

  testWidgets('light status-bar icons over a transparent bar', (tester) async {
    await pump(tester);

    const expected = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    );
    expect(SystemChrome.latestStyle, expected);
    expect(
      tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .value,
      expected,
    );
  });

  testWidgets('the blue runs under the status bar and the text below it', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 141);
    tester.view.viewPadding = const FakeViewPadding(top: 141);
    addTearDown(tester.view.reset);
    await pump(tester);

    final inset = 141 / tester.view.devicePixelRatio;
    expect(tester.getTopLeft(find.byType(HomeHeader)).dy, 0);
    expect(tester.getTopLeft(pill()).dy, inset + AppSpacing.s16);
    expect(
      tester.getTopLeft(find.text('زيوت التحرير')).dy,
      greaterThan(inset + AppSpacing.s16),
    );
  });

  testWidgets('the blue runs under a side cutout and the text clears it', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(left: 141);
    tester.view.viewPadding = const FakeViewPadding(left: 141);
    addTearDown(tester.view.reset);
    await pump(tester, shopName: 'Tahrir Oils', locale: AppLocales.english);

    final inset = 141 / tester.view.devicePixelRatio;
    expect(tester.getTopLeft(find.byType(HomeHeader)).dx, 0);
    expect(
      tester.getTopLeft(find.text('Tahrir Oils')).dx,
      inset + AppSpacing.s16,
    );
  });

  const off = 'فعّل النسخ';
  const failed = 'النسخ واقف';
  const waiting = 'في انتظار النسخ';
  const running = 'بيتنسخ…';
  const last = 'آخر نسخة 2:14 م';
  for (final (why, backup, label) in [
    (
      'changes wait after a good run',
      linked(lastBackupAt: lastBackupAt, pending: true),
      waiting,
    ),
    (
      'changes wait while offline: the Cubit retries on its own',
      linked(
        lastBackupAt: lastBackupAt,
        health: BackupHealth.offline,
        pending: true,
      ),
      waiting,
    ),
    ('a restore with no copy of its own yet', linked(pending: true), waiting),
    (
      'an automatic upload',
      linked(
        lastBackupAt: lastBackupAt,
        pending: true,
        status: BackupStatus.autoBackingUp,
      ),
      running,
    ),
    (
      'the first tapped upload',
      linked(status: BackupStatus.backingUp),
      running,
    ),
    (
      'a retry after a failed run',
      linked(
        lastBackupAt: lastBackupAt,
        health: BackupHealth.failed,
        pending: true,
        status: BackupStatus.autoBackingUp,
      ),
      running,
    ),
    (
      'unlinked while the first tap checks Drive',
      BackupState(today: sampleToday, status: BackupStatus.checking),
      off,
    ),
    ('unlinked', BackupState(today: sampleToday), off),
    (
      'unlinked, whatever its health or last copy',
      BackupState(
        today: sampleToday,
        lastBackupAt: lastBackupAt,
        health: BackupHealth.failed,
      ),
      off,
    ),
    (
      'linked with no copy and nothing failed (a dismissed first upload)',
      linked(),
      off,
    ),
    (
      'a failed run while changes wait',
      linked(
        lastBackupAt: lastBackupAt,
        health: BackupHealth.failed,
        pending: true,
      ),
      failed,
    ),
    ('a failed run with no copy', linked(health: BackupHealth.failed), failed),
    ('offline with no copy', linked(health: BackupHealth.offline), failed),
    (
      'a failed run with nothing unsaved: the last copy holds it all',
      linked(lastBackupAt: lastBackupAt, health: BackupHealth.failed),
      last,
    ),
    (
      'offline: the Cubit retries on its own',
      linked(lastBackupAt: lastBackupAt, health: BackupHealth.offline),
      last,
    ),
  ]) {
    testWidgets('$why reads «$label»', (tester) async {
      await pump(tester, backup: backup);

      for (final text in [off, failed, waiting, running, last]) {
        expect(find.text(text), text == label ? findsOneWidget : findsNothing);
      }
    });
  }

  testWidgets(
    'the pill reads the time today, else the day, white on a solid blue700 pill',
    (tester) async {
      await pump(tester, backup: linked(lastBackupAt: lastBackupAt));

      expect(find.text('آخر نسخة 2:14 م'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('آخر نسخة 2:14 م')).style!.color,
        AppColors.white,
      );
      final icon = tester.widget<Icon>(
        find.descendant(of: pill(), matching: find.byType(Icon)),
      );
      expect(icon.icon, AppIcons.backup);
      expect(icon.size, 16);
      expect(icon.color, AppColors.white);
      final decoration =
          tester
                  .widget<Container>(
                    find.descendant(
                      of: pill(),
                      matching: find.byType(Container),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.blue700);
      expect(decoration.borderRadius, BorderRadius.circular(AppRadii.pill));

      await pump(
        tester,
        backup: linked(lastBackupAt: DateTime(2026, 9, 24, 9, 30)),
      );
      expect(find.text('آخر نسخة امبارح'), findsOneWidget);

      await pump(
        tester,
        backup: linked(lastBackupAt: DateTime(2026, 9, 20, 9, 30)),
      );
      expect(find.text('آخر نسخة 20 سبتمبر'), findsOneWidget);
    },
  );

  for (final (locale, text) in [
    (AppLocales.arabic, off),
    (AppLocales.english, 'Turn on backup'),
  ]) {
    testWidgets(
      '«$text» is one 48-high button named by its text, tapped or keyed, ${locale.languageCode}',
      (tester) async {
        final handle = tester.ensureSemantics();
        var taps = 0;
        await pump(
          tester,
          backup: BackupState(today: sampleToday),
          onBackupTap: () => taps++,
          locale: locale,
        );

        expect(
          tester.getSemantics(pill()),
          isSemantics(label: text, isButton: true, hasTapAction: true),
        );
        expect(tester.getSize(pill()).height, 48);
        await expectMeetsGuidelines(tester);

        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
        expect(taps, 1);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(taps, 2);
        handle.dispose();
      },
    );
  }

  testWidgets('a key focus rings the pill itself in white, its size kept', (
    tester,
  ) async {
    await pump(tester, backup: linked(lastBackupAt: lastBackupAt));
    final box = find.descendant(of: pill(), matching: find.byType(Container));
    final size = tester.getSize(box);
    expect(tester.widget<Container>(box).foregroundDecoration, isNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    expect(
      tester.widget<Container>(box).foregroundDecoration,
      BoxDecoration(
        border: Border.all(color: AppColors.white, width: 2),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
    );
    expect(tester.getSize(box), size);
  });

  for (final (locale, name, text) in [
    (AppLocales.arabic, 'زيوت التحرير', 'آخر نسخة 2:14 م'),
    (AppLocales.english, 'Tahrir Oils', 'Last backup 2:14 PM'),
  ]) {
    testWidgets(
      'at 1x the pill sits opposite the name, at the hero\'s end padding, ${locale.languageCode}',
      (tester) async {
        await pump(
          tester,
          shopName: name,
          backup: linked(lastBackupAt: lastBackupAt),
          locale: locale,
        );

        expect(find.text(text), findsOneWidget);
        final width = tester.getSize(find.byType(HomeHeader)).width;
        final chip = tester.getRect(pill());
        final title = tester.getRect(find.text(name));
        if (locale == AppLocales.arabic) {
          expect(chip.left, AppSpacing.s16);
          expect(title.right, width - AppSpacing.s16);
        } else {
          expect(chip.right, width - AppSpacing.s16);
          expect(title.left, AppSpacing.s16);
        }
        expect(chip.center.dy, moreOrLessEquals(title.center.dy));
        await expectMeetsGuidelines(tester);
      },
    );

    testWidgets(
      'at 320 wide and 2x text a pill moves under the name without overflow, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        for (final backup in [
          linked(lastBackupAt: DateTime(2026, 9, 20, 9, 30)),
          BackupState(today: sampleToday),
          linked(health: BackupHealth.failed),
        ]) {
          await pump(
            tester,
            shopName: name,
            backup: backup,
            locale: locale,
            textScale: 2,
          );

          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(pill()).top,
            tester.getRect(find.text(name)).bottom + AppSpacing.s8,
          );
        }
      },
    );
  }
}

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_spacing.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/divided_list.dart';
import 'package:oil/core/widgets/quantity_stepper.dart';
import 'package:oil/features/settings/view/settings_view.dart';
import 'package:oil/features/settings/view/widgets/message_card.dart';
import 'package:oil/features/settings/view_model/message_settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';
import 'package:oil/features/settings/view_model/shop_cubit.dart';

import '../../../support/hydrated_storage_stub.dart';
import '../../../support/pump_app.dart';
import '../../../support/settings.dart';

const _failure = DatabaseFailure('x');
const _failureText = 'حصلت مشكلة في بيانات المحل، حاول تاني';
const _firstKey = Key('first');
const _secondKey = Key('second');

SettingsLoaded _loaded({
  String? shopPhone = '01000000000',
  int defaultMinSealed = 3,
  SettingsWrite write = SettingsWrite.idle,
  Failure? writeFailure,
}) => SettingsLoaded(
  settings: sampleSettings(
    shopPhone: shopPhone,
    defaultMinSealed: defaultMinSealed,
  ),
  write: write,
  writeFailure: writeFailure,
);

Finder get _preferences => find.byType(DividedList).at(1);

Finder get _message => find.byType(MessageCard);

Finder get _gallery => find.widgetWithText(DividedList, 'معرض المكونات');

Finder _chevronOf(String title) => find.descendant(
  of: find.widgetWithText(AppListTile, title),
  matching: find.byIcon(AppIcons.forward),
);

IconButton _button(WidgetTester tester, IconData icon) =>
    tester.widget<IconButton>(find.widgetWithIcon(IconButton, icon));

void _expectWholeWords(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
  var start = 0;
  for (final word in text.split(' ')) {
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: start + word.length),
    );
    expect(boxes, hasLength(1), reason: word);
    start += word.length + 1;
  }
}

void main() {
  late MockSettingsRepository repository;

  setUpAll(loadAppFonts);

  setUp(() async {
    installHydratedStorageStub();
    repository = MockSettingsRepository();
    await sl.reset();
    sl.registerFactory(() => ShopCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<FakeSettingsCubit> pump(
    WidgetTester tester,
    SettingsState state, {
    List<Widget> extraCards = const [],
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final locales = LocaleCubit();
    addTearDown(locales.close);
    final cubit = FakeSettingsCubit(state);
    addTearDown(cubit.close);
    final messages = MessageSettingsCubit();
    addTearDown(messages.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: locales),
          BlocProvider<SettingsCubit>.value(value: cubit),
          BlocProvider.value(value: messages),
        ],
        child: testApp(
          SettingsView(extraCards: extraCards),
          locale: locale,
          framed: false,
          textScale: textScale,
        ),
      ),
    );
    return cubit;
  }

  testWidgets('loading shows a spinner', (tester) async {
    await pump(tester, const SettingsLoading());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('بيانات المحل'), findsNothing);
  });

  testWidgets('an error shows the message and retries', (tester) async {
    final cubit = await pump(tester, const SettingsError(failure: _failure));

    expect(find.text(_failureText), findsOneWidget);
    expect(find.text('اللغة'), findsNothing);

    await tester.tap(find.text('حاول تاني'));
    expect(cubit.watches, 1);
  });

  testWidgets(
    'the shop row shows the name and phone, the invoice badge and a chevron',
    (tester) async {
      await pump(tester, _loaded());

      expect(find.text('بيانات المحل'), findsOneWidget);
      expect(
        find.text('\u2068زيوت التحرير\u2069 · \u206801000000000\u2069'),
        findsOneWidget,
      );
      final badge = tester.widget<CustomBadge>(find.byType(CustomBadge));
      expect(badge.text, 'على الفاتورة');
      expect(badge.tone, AppTone.info);
      expect(_chevronOf('بيانات المحل'), findsOneWidget);
    },
  );

  testWidgets('without a phone the shop row shows the name alone', (
    tester,
  ) async {
    await pump(tester, _loaded(shopPhone: null));

    expect(find.text('زيوت التحرير'), findsOneWidget);
  });

  testWidgets('the currency row reads the pound and is not a button', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, _loaded());

    expect(find.text('العملة'), findsOneWidget);
    expect(find.text('جنيه مصري · ج.م'), findsOneWidget);
    expect(_chevronOf('العملة'), findsNothing);
    expect(
      tester.getSemantics(find.text('العملة')),
      isSemantics(isButton: false, hasTapAction: false),
    );
    handle.dispose();
  });

  testWidgets('the currency and the threshold labels each read as one', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, _loaded());

    expect(
      tester.getSemantics(find.text('العملة')),
      same(tester.getSemantics(find.text('جنيه مصري · ج.م'))),
    );
    expect(
      tester.getSemantics(find.text('حد النقص الافتراضي')),
      same(tester.getSemantics(find.text('للمنتجات الجديدة · بالجراكن'))),
    );
    handle.dispose();
  });

  testWidgets('the stepper shows the default and each step asks to save it', (
    tester,
  ) async {
    final cubit = await pump(tester, _loaded());

    expect(find.text('حد النقص الافتراضي'), findsOneWidget);
    expect(find.text('للمنتجات الجديدة · بالجراكن'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byTooltip('زوّد'));
    await tester.tap(find.byTooltip('قلّل'));

    expect(cubit.steps, [4, 2]);
  });

  testWidgets('the stepper stops at 0 and at 99, its actions too', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final cubit = await pump(tester, _loaded(defaultMinSealed: 0));
    await tester.tap(find.byTooltip('قلّل'), warnIfMissed: false);

    expect(_button(tester, AppIcons.remove).onPressed, isNull);
    expect(_button(tester, AppIcons.add).onPressed, isNotNull);
    expect(
      tester.getSemantics(find.byType(QuantityStepper)),
      isSemantics(
        label: 'حد النقص الافتراضي',
        value: '0',
        hasIncreaseAction: true,
        hasDecreaseAction: false,
      ),
    );

    cubit.push(_loaded(defaultMinSealed: 99));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('زوّد'), warnIfMissed: false);

    expect(_button(tester, AppIcons.remove).onPressed, isNotNull);
    expect(_button(tester, AppIcons.add).onPressed, isNull);
    expect(
      tester.getSemantics(find.byType(QuantityStepper)),
      isSemantics(
        label: 'حد النقص الافتراضي',
        value: '99',
        hasIncreaseAction: false,
        hasDecreaseAction: true,
      ),
    );
    expect(cubit.steps, isEmpty);
    handle.dispose();
  });

  testWidgets('a failed step shows the failure', (tester) async {
    final cubit = await pump(tester, _loaded());

    cubit.push(_loaded(write: SettingsWrite.inProgress));
    await tester.pumpAndSettle();
    expect(find.text(_failureText), findsNothing);

    cubit.push(_loaded(write: SettingsWrite.failed, writeFailure: _failure));
    await tester.pumpAndSettle();

    expect(find.text(_failureText), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('a settings emission while failed shows no second error', (
    tester,
  ) async {
    final cubit = await pump(tester, _loaded());
    cubit.push(_loaded(write: SettingsWrite.failed, writeFailure: _failure));
    await tester.pumpAndSettle();
    expect(find.text(_failureText), findsOneWidget);
    await settleSnackBar(tester);

    cubit.push(
      _loaded(
        defaultMinSealed: 4,
        write: SettingsWrite.failed,
        writeFailure: _failure,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('4'), findsOneWidget);
    expect(find.text(_failureText), findsNothing);
  });

  testWidgets(
    'the extra cards show once settings load, in order, between the preferences and the WhatsApp card',
    (tester) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = await pump(
        tester,
        const SettingsLoading(),
        extraCards: const [
          SizedBox(key: _firstKey, height: 40),
          SizedBox(key: _secondKey, height: 40),
        ],
      );

      expect(find.byKey(_firstKey), findsNothing);
      expect(find.byKey(_secondKey), findsNothing);

      cubit.push(_loaded());
      await tester.pumpAndSettle();

      final first = tester.getRect(find.byKey(_firstKey));
      final second = tester.getRect(find.byKey(_secondKey));
      expect(first.top, tester.getRect(_preferences).bottom + AppSpacing.s12);
      expect(second.top, first.bottom + AppSpacing.s12);
      expect(tester.getRect(_message).top, second.bottom + AppSpacing.s12);
      expect(
        tester.getRect(_gallery).top,
        tester.getRect(_message).bottom + AppSpacing.s12,
      );
    },
  );

  testWidgets('without extra cards the gallery row follows the preferences', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, _loaded());

    expect(find.byType(DividedList), findsNWidgets(4));
    expect(
      tester.getRect(_message).top,
      tester.getRect(_preferences).bottom + AppSpacing.s12,
    );
    expect(
      tester.getRect(_gallery).top,
      tester.getRect(_message).bottom + AppSpacing.s12,
    );
  });

  testWidgets('dismissing the shop sheet says nothing', (tester) async {
    await pump(tester, _loaded());

    await tester.tap(find.text('بيانات المحل'));
    await tester.pumpAndSettle();
    expect(find.text('اسم المحل'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('اسم المحل'), findsNothing);
    expect(find.text('اتحفظت بيانات المحل'), findsNothing);
  });

  testWidgets('the shop row opens the sheet, and a save says so', (
    tester,
  ) async {
    when(
      () => repository.updateShop(
        name: any(named: 'name'),
        phone: any(named: 'phone'),
        address: any(named: 'address'),
      ),
    ).thenAnswer((_) async => const Right(unit));
    await pump(tester, _loaded());

    await tester.tap(find.text('بيانات المحل'));
    await tester.pumpAndSettle();
    expect(find.text('اسم المحل'), findsOneWidget);

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    verify(
      () => repository.updateShop(
        name: 'زيوت التحرير',
        phone: '01000000000',
        address: 'شارع التحرير، الجيزة',
      ),
    ).called(1);
    expect(find.text('اسم المحل'), findsNothing);
    expect(find.text('اتحفظت بيانات المحل'), findsOneWidget);
    await settleSnackBar(tester);
  });

  for (final locale in testLocales) {
    final titles = locale.languageCode == 'ar'
        ? ['اللغة', 'حد النقص الافتراضي']
        : ['Language', 'Default low-stock threshold'];

    for (final textScale in [1.3, 2.0]) {
      testWidgets(
        '${locale.languageCode} ${textScale}x: the language and threshold titles keep their words',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pump(tester, _loaded(), locale: locale, textScale: textScale);

          for (final title in titles) {
            _expectWholeWords(tester, title);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'holds at 320 wide and meets the guidelines, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(tester, _loaded(), locale: locale);

        expect(tester.takeException(), isNull);
        await expectMeetsGuidelines(tester);
      },
    );
  }
}

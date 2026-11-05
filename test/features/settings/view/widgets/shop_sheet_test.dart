import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:oil/features/settings/view/widgets/shop_sheet.dart';
import 'package:oil/features/settings/view_model/shop_cubit.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/settings.dart';

Finder _field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(CustomTextInput),
  ),
  matching: find.byType(TextField),
);

void main() {
  late MockSettingsRepository repository;
  late List<bool?> results;

  Future<Either<Failure, Unit>> anyUpdate() => repository.updateShop(
    name: any(named: 'name'),
    phone: any(named: 'phone'),
    address: any(named: 'address'),
  );

  setUpAll(loadAppFonts);

  setUp(() async {
    repository = MockSettingsRepository();
    when(anyUpdate).thenAnswer((_) async => const Right(unit));
    results = [];
    await sl.reset();
    sl.registerFactory(() => ShopCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    ShopSettings? settings,
    Locale locale = AppLocales.arabic,
    String? picked,
  }) async {
    await tester.pumpWidget(
      launcherApp(
        (context) async => results.add(
          await showShopSheet(
            context,
            settings: settings ?? sampleSettings(),
            pickPhone: () async => picked,
          ),
        ),
        locale: locale,
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
  }

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(_field(label)).controller!.text;

  testWidgets('the fields start from the stored details', (tester) async {
    await open(tester);

    expect(find.text('بيانات المحل'), findsOneWidget);
    expect(textOf(tester, 'اسم المحل'), 'زيوت التحرير');
    expect(textOf(tester, 'التليفون'), '01000000000');
    expect(textOf(tester, 'العنوان'), 'شارع التحرير، الجيزة');
  });

  testWidgets('a missing phone and address start empty', (tester) async {
    await open(
      tester,
      settings: sampleSettings(shopPhone: null, shopAddress: null),
    );

    expect(textOf(tester, 'التليفون'), '');
    expect(textOf(tester, 'العنوان'), '');
  });

  testWidgets(
    'the phone is typed left to right on the phone keyboard, in Latin digits and ungrouped',
    (tester) async {
      await open(tester);

      final phone = tester.widget<TextField>(_field('التليفون'));
      expect(phone.textDirection, TextDirection.ltr);
      expect(phone.keyboardType, TextInputType.phone);

      await tester.enterText(_field('التليفون'), '٠١٠١٢٣٤٥٦٧٨');
      expect(textOf(tester, 'التليفون'), '01012345678');
    },
  );

  testWidgets(
    'a save trims the name, sends a cleared phone and address as null and pops true',
    (tester) async {
      await open(tester);

      await tester.enterText(_field('اسم المحل'), '  زيوت الهرم  ');
      await tester.enterText(_field('التليفون'), '');
      await tester.enterText(_field('العنوان'), '   ');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      verify(
        () => repository.updateShop(
          name: 'زيوت الهرم',
          phone: null,
          address: null,
        ),
      ).called(1);
      expect(results, [true]);
      expect(find.text('اسم المحل'), findsNothing);
    },
  );

  testWidgets('the contacts button replaces the phone with the picked number', (
    tester,
  ) async {
    await open(tester, picked: '01112345678');

    await tester.tap(find.byTooltip('اختار من جهات الاتصال'));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'التليفون'), '01112345678');

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    verify(
      () => repository.updateShop(
        name: 'زيوت التحرير',
        phone: '01112345678',
        address: 'شارع التحرير، الجيزة',
      ),
    ).called(1);
  });

  testWidgets('a closed contacts picker keeps the stored phone', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.byTooltip('اختار من جهات الاتصال'));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'التليفون'), '01000000000');
  });

  testWidgets('a blank name is required, saves nothing and clears on typing', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(_field('اسم المحل'), '   ');
    await tester.tap(find.text('حفظ'));
    await tester.pump();

    expect(find.text('مطلوب'), findsOneWidget);
    expect(find.text('بيانات المحل'), findsOneWidget);
    verifyNever(anyUpdate);
    expect(results, isEmpty);

    await tester.enterText(_field('اسم المحل'), 'زيوت الهرم');
    await tester.pump();

    expect(find.text('مطلوب'), findsNothing);
  });

  testWidgets('a failed save shows the failure and stays open', (tester) async {
    when(anyUpdate).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('بيانات المحل'), findsOneWidget);
    expect(textOf(tester, 'اسم المحل'), 'زيوت التحرير');
    expect(results, isEmpty);
    await settleSnackBar(tester);
  });

  for (final locale in testLocales) {
    testWidgets(
      'holds at 320 wide and meets the guidelines, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final arabic = locale.languageCode == 'ar';
        await open(tester, locale: locale);
        await tester.enterText(_field(arabic ? 'اسم المحل' : 'Shop name'), '');
        await tester.tap(find.text(arabic ? 'حفظ' : 'Save'));
        await tester.pump();

        expect(find.text(arabic ? 'مطلوب' : 'Required'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectMeetsGuidelines(tester);
      },
    );
  }
}

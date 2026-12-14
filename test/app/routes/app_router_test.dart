import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/core/widgets/app_bottom_sheet.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/app/gallery/gallery_view.dart';
import 'package:oil/app/routes/app_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/app/routes/route_error_view.dart';
import 'package:oil/app/widgets/main_nav_scaffold.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/custom_numeric_input.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/backup/view/widgets/backup_card.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/debts/view/opening_debt_view.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
import 'package:oil/features/debts/view/statement_view.dart';
import 'package:oil/features/export/view/widgets/export_card.dart';
import 'package:oil/features/home/view/home_view.dart';
import 'package:oil/features/home/view/widgets/low_stock_card.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/view/new_product_view.dart';
import 'package:oil/features/products/view/products_view.dart';
import 'package:oil/features/products/view/edit_product_view.dart';
import 'package:oil/features/products/view/recount_view.dart';
import 'package:oil/features/products/view/restock_view.dart';
import 'package:oil/features/products/view/widgets/product_tile.dart';
import 'package:oil/features/profits/view/profits_view.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/view/invoice_view.dart';
import 'package:oil/features/sales/model/opening_debt_draft.dart';
import 'package:oil/features/sales/view/new_reminder_view.dart';
import 'package:oil/features/sales/view/new_sale_view.dart';
import 'package:oil/features/sales/view/reminders_view.dart';
import 'package:oil/features/sales/view/sales_view.dart';
import 'package:oil/features/sales/view/widgets/reminders_card.dart';
import 'package:oil/features/sales/view_model/new_sale_cubit.dart';
import 'package:oil/features/sales/view_model/new_sale_state.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/suppliers/data/suppliers_repository.dart';
import 'package:oil/features/suppliers/model/supplier_drafts.dart';
import 'package:oil/features/suppliers/view/supplier_view.dart';
import 'package:oil/features/suppliers/view/suppliers_view.dart';

import '../../support/dependencies.dart';
import '../../support/export.dart';
import '../../support/products.dart';
import '../../support/pump_app.dart';
import '../../support/sales.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await initTestDependencies();
  });

  String profitRow(WidgetTester tester) => tester
      .getSemantics(find.widgetWithText(AppListTile, 'صافي ربح النهارده'))
      .label;

  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    final router = AppRouter.create();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: sl<LocaleCubit>()),
          BlocProvider.value(value: sl<SettingsCubit>()),
          BlocProvider.value(value: sl<BackupCubit>()),
          BlocProvider.value(value: sl<RemindersCubit>()),
        ],
        child: testRouterApp(router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('boots into five tabs, Home first in reading order', (
    tester,
  ) async {
    await pumpRouter(tester);

    final xs = [
      for (final label in [
        'الرئيسية',
        'المبيعات',
        'المنتجات',
        'المديونيات',
        'الإعدادات',
      ])
        tester.getCenter(navLabel(label)).dx,
    ];
    expect(xs, [...xs]..sort((a, b) => b.compareTo(a)));
    expect(find.byType(HomeView), findsOneWidget);
  });

  testWidgets('switching tabs keeps the other branches alive', (tester) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('المبيعات'));
    await tester.pumpAndSettle();
    expect(find.byType(SalesView), findsOneWidget);
    await tester.tap(navLabel('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(SalesView, skipOffstage: false), findsOneWidget);
  });

  testWidgets('routes are MaterialPages, so pushes animate', (tester) async {
    await pumpRouter(tester);

    expect(
      ModalRoute.of(tester.element(find.byType(HomeView)))!.settings,
      isA<MaterialPage<void>>(),
    );
    expect(
      ModalRoute.of(tester.element(find.byType(MainNavScaffold)))!.settings,
      isA<MaterialPage<void>>(),
    );
  });

  testWidgets('the gallery covers the bar', (tester) async {
    final router = await pumpRouter(tester);

    router.push(AppRoutes.galleryPath);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GalleryView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(
      ModalRoute.of(tester.element(find.byType(GalleryView)))!.settings,
      isA<MaterialPage<void>>(),
    );
  });

  testWidgets('«الأرباح» covers the bar as a MaterialPage', (tester) async {
    final router = await pumpRouter(tester);

    router.push(AppRoutes.profitsPath);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(ProfitsView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(
      ModalRoute.of(tester.element(find.byType(ProfitsView)))!.settings,
      isA<MaterialPage<void>>(),
    );
    expect(find.text('النهارده'), findsOneWidget);
  });

  testWidgets(
    '/oil-reminders covers the bar as a MaterialPage and back lands on home',
    (tester) async {
      final router = await pumpRouter(tester);

      router.push(AppRoutes.oilRemindersPath);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(RemindersView), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing);
      expect(
        ModalRoute.of(tester.element(find.byType(RemindersView)))!.settings,
        isA<MaterialPage<void>>(),
      );
      expect(find.text('معادهم للتغيير'), findsOneWidget);
      expect(find.text('محدش معاده دلوقتي'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(RemindersView), findsNothing);
      expect(find.byType(HomeView), findsOneWidget);
    },
  );

  testWidgets('/oil-reminders opens straight from a go', (tester) async {
    final router = await pumpRouter(tester);

    router.go(AppRoutes.oilRemindersPath);
    await tester.pumpAndSettle();

    expect(find.byType(RemindersView), findsOneWidget);
    expect(find.text('محدش معاده دلوقتي'), findsOneWidget);
  });

  testWidgets('/new-reminder opens with no extra and with a customer id', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.push(AppRoutes.newReminderPath);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(NewReminderView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(
      ModalRoute.of(tester.element(find.byType(NewReminderView)))!.settings,
      isA<MaterialPage<void>>(),
    );
    expect(find.text('أحمد سعيد'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final sales = sl<SalesLocalDataSource>();
    await sales.addOpeningDebt(
      OpeningDebtDraft(
        customerName: 'أحمد سعيد',
        phone: '01012345678',
        amount: Money.pounds(100),
        owedSince: DateTime(2026, 1, 1),
      ),
    );
    final id = (await sales.getCustomers()).single.id;

    router.push(AppRoutes.newReminderPath, extra: id);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(NewReminderView), findsOneWidget);
    expect(find.text('أحمد سعيد'), findsOneWidget);
    expect(find.text('01012345678'), findsOneWidget);
  });

  testWidgets(
    'home shows the reminders card for a sendable reminder and «عرض الكل» opens the list',
    (tester) async {
      await pumpRouter(tester);
      expect(find.byType(RemindersCard), findsNWidgets(2));
      expect(find.text('معادهم للتغيير'), findsNothing);

      final products = sl<ProductsLocalDataSource>();
      await products.add(sampleDraft());
      final product = (await products.getAll()).single;
      final today = DateTime.now();
      await sl<SalesLocalDataSource>().add(
        sampleSaleDraft(
          customerName: 'أحمد سعيد',
          phone: '01012345678',
          lines: [sampleLine(product: product, qty: 1)],
          remindOn: DateTime(today.year, today.month, today.day + 1),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('معادهم للتغيير'), findsOneWidget);
      expect(find.text('المعاد بكره'), findsOneWidget);
      expect(find.text('واتساب'), findsOneWidget);

      await tester.tap(find.text('عرض الكل'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(RemindersView), findsOneWidget);
      expect(find.text('أحمد سعيد'), findsWidgets);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    },
  );

  testWidgets(
    'a reminder with no phone, hidden from home, is reached from the sales tab',
    (tester) async {
      await pumpRouter(tester);
      final products = sl<ProductsLocalDataSource>();
      await products.add(sampleDraft());
      final product = (await products.getAll()).single;
      final today = DateTime.now();
      await sl<SalesLocalDataSource>().add(
        sampleSaleDraft(
          customerName: 'أحمد سعيد',
          lines: [sampleLine(product: product, qty: 1)],
          remindOn: DateTime(today.year, today.month, today.day + 1),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('معادهم للتغيير'), findsNothing);

      await tester.tap(navLabel('المبيعات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('معادهم للتغيير'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(RemindersView), findsOneWidget);
      expect(find.text('أحمد سعيد'), findsOneWidget);
      expect(find.text('زوّد رقمه'), findsOneWidget);
    },
  );

  testWidgets('settings opens the gallery in debug builds', (tester) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('معرض المكونات', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('معرض المكونات'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GalleryView), findsOneWidget);
  });

  testWidgets('an unknown location shows the error view', (tester) async {
    final router = await pumpRouter(tester);

    router.go('/nowhere');
    await tester.pumpAndSettle();
    expect(find.byType(RouteErrorView), findsOneWidget);
  });

  testWidgets('the home tab follows a deferred sale and its collection', (
    tester,
  ) async {
    await pumpRouter(tester);

    expect(find.text('محل الجنزوري للزيوت'), findsOneWidget);
    expect(find.bySemanticsLabel('0 جنيه'), findsNWidgets(3));
    expect(find.text('مفيش ديون'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(5));
    expect(find.text('قرب يخلص'), findsNothing);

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

    expect(find.text('كاش 0 · آجل 950'), findsOneWidget);
    expect(find.text('أكتر بـ 130'), findsOneWidget);
    expect(find.text('كريم'), findsOneWidget);
    expect(find.text('على عميل واحد'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('قرب يخلص'), findsNothing);
    expect(profitRow(tester), contains('130 جنيه'));

    final karim = (await sl<SalesLocalDataSource>().getCustomers()).single;
    await sl<DebtsLocalDataSource>().addCollection(
      karim.id,
      const Money.pounds(950),
    );
    await tester.pumpAndSettle();

    expect(find.text('كريم'), findsNothing);
    expect(find.bySemanticsLabel('0 جنيه'), findsOneWidget);
    expect(find.text('مفيش ديون'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('كاش 0 · آجل 950'), findsOneWidget);
    expect(find.text('أكتر بـ 130'), findsOneWidget);
    expect(profitRow(tester), contains('130 جنيه'));
  });

  testWidgets(
    'home\'s profit row opens «الأرباح» on today with the same sale; back lands on home',
    (tester) async {
      await pumpRouter(tester);

      final products = sl<ProductsLocalDataSource>();
      await products.add(sampleDraft());
      final product = (await products.getAll()).single;
      await sl<SalesLocalDataSource>().add(
        sampleSaleDraft(lines: [sampleLine(product: product, qty: 1)]),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('صافي ربح النهارده'));
      await tester.tap(find.text('صافي ربح النهارده'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(ProfitsView), findsOneWidget);
      expect(find.byType(NavigationBar).hitTestable(), findsNothing);
      expect(
        tester.getSemantics(find.text('الصافي')).label,
        contains('130 جنيه'),
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(ProfitsView), findsNothing);
      expect(find.byType(HomeView), findsOneWidget);
    },
  );

  testWidgets('home\'s quick actions open new sale and the debts tab', (
    tester,
  ) async {
    await pumpRouter(tester);

    await tester.tap(find.text('بيع جديد'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(NewSaleView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('تسجيل دفعة'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
  });

  testWidgets(
    'a new install\'s pill on home opens the settings tab on the backup card',
    (tester) async {
      await pumpRouter(tester);

      await tester.tap(find.text('فعّل النسخ'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        4,
      );
      expect(find.byType(HomeView), findsNothing);
      expect(find.byType(BackupCard).hitTestable(), findsOneWidget);
      expect(find.text('نسخ دلوقتي').hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'a product at its threshold shows on home until it is stopped, and «عرض الكل» opens the products tab',
    (tester) async {
      await pumpRouter(tester);

      final products = sl<ProductsLocalDataSource>();
      await products.add(sampleDraft(sealedQty: 3));
      await tester.pumpAndSettle();

      expect(find.text('قرب يخلص'), findsOneWidget);
      expect(find.text('الحد 3'), findsOneWidget);

      await tester.ensureVisible(find.text('عرض الكل'));
      await tester.tap(find.text('عرض الكل'));
      await tester.pumpAndSettle();

      expect(find.byType(ProductsView), findsOneWidget);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      expect(find.byType(HomeView), findsNothing);
      expect(find.byType(HomeView, skipOffstage: false), findsOneWidget);

      await products.stop((await products.getAll()).single.id);
      await tester.tap(navLabel('الرئيسية'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeView), findsOneWidget);
      expect(find.text('قرب يخلص'), findsNothing);
    },
  );

  testWidgets('the products tab reads the database', (tester) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('المنتجات'));
    await tester.pumpAndSettle();

    expect(find.text('لسه مفيش منتجات'), findsOneWidget);
  });

  testWidgets('the settings tab reads the database', (tester) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('الإعدادات'));
    await tester.pumpAndSettle();

    expect(find.text('بيانات المحل'), findsOneWidget);
    expect(find.text('محل الجنزوري للزيوت'), findsOneWidget);
    expect(find.text('جنيه مصري · ج.م'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('النسخ الاحتياطي · Google Drive'), findsOneWidget);
    expect(find.text('لسه ما اتعملتش نسخة'), findsOneWidget);
    expect(find.text('تصدير Excel', skipOffstage: false), findsOneWidget);
    expect(
      tester.getRect(find.byType(BackupCard)).bottom,
      lessThan(
        tester.getRect(find.byType(ExportCard, skipOffstage: false)).top,
      ),
    );
  });

  testWidgets('«المخزون» on the settings tab shares today\'s stock file', (
    tester,
  ) async {
    final shares = mockShare();
    final today = DateTime.now();
    await sl<ProductsLocalDataSource>().add(sampleDraft());
    await pumpRouter(tester);

    await tester.tap(navLabel('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('المخزون', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المخزون'));
    await settleShare(tester, shares);
    await tester.pumpAndSettle();

    final arguments = shares.single.arguments as Map;
    final path = (arguments['paths'] as List).single as String;
    expect(path, endsWith('/المخزون_${AppFormat.fileDate(today)}.xlsx'));
    expect(arguments['mimeTypes'], [xlsxMimeType]);
    final sheet = decodeXlsx(File(path).readAsBytesSync()).tables['المخزون']!;
    expect(sheet.maxRows, 2);
    expect(
      sheet.rows[1].first?.value.toString(),
      '\u2068Mobil 5W-30\u2069 — 4 لتر',
    );
    expect(
      tester
          .widget<CustomElevatedButton>(
            find.widgetWithText(CustomElevatedButton, 'المخزون'),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('a step of the default threshold seeds the next new product', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    await tester.tap(navLabel('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('زوّد'));
    await tester.pumpAndSettle();

    expect(find.text('4'), findsOneWidget);

    router.push(AppRoutes.newProductPath);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.widgetWithText(CustomNumericInput, 'حد النقص'),
        matching: find.text('4'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('saving the shop sheet renames home\'s hero', (tester) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بيانات المحل'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.widgetWithText(CustomTextInput, 'اسم المحل'),
        matching: find.byType(TextField),
      ),
      'زيوت الدقي',
    );
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('اتحفظت بيانات المحل'), findsOneWidget);
    expect(find.text('زيوت الدقي'), findsOneWidget);
    await settleSnackBar(tester);

    await tester.tap(navLabel('الرئيسية'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsOneWidget);
    expect(find.text('زيوت الدقي'), findsOneWidget);
    expect(find.text('محل الجنزوري للزيوت'), findsNothing);
  });

  testWidgets('the sales tab reads the database', (tester) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('المبيعات'));
    await tester.pumpAndSettle();

    expect(find.text('النهارده'), findsOneWidget);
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
    expect(find.text('\u206801012345678\u2069'), findsOneWidget);
    expect(find.text('750'), findsNWidgets(2));
    expect(find.text('فاتورة 1'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(StatementView), findsNothing);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
    expect(find.text('محمود عبد الله'), findsOneWidget);
  });

  testWidgets('06\'s store button opens the supplier list over the bar', (
    tester,
  ) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('المديونيات'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('الموردين'));
    await tester.pumpAndSettle();

    expect(find.byType(SuppliersView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(find.text('حسابات الموردين'), findsOneWidget);
    expect(find.text('لسه مفيش موردين'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SuppliersView), findsNothing);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
    expect(find.text('مفيش ديون'), findsOneWidget);
  });

  testWidgets('a supplier row opens its page over the bar', (tester) async {
    await sl<SuppliersRepository>().addSupplier(
      SupplierDraft(
        name: 'شركة النيل لتوزيع الزيوت',
        phone: '01001234567',
        owedSince: DateTime(2026, 9, 1),
      ),
    );
    final router = await pumpRouter(tester);

    router.push(AppRoutes.suppliersPath);
    await tester.pumpAndSettle();
    await tester.tap(find.text('شركة النيل لتوزيع الزيوت'));
    await tester.pumpAndSettle();

    expect(find.byType(SupplierView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(find.text('شركة النيل لتوزيع الزيوت'), findsOneWidget);
    expect(find.text('\u206801001234567\u2069'), findsOneWidget);
    expect(find.text('مفيش فواتير مفتوحة'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SupplierView), findsNothing);
    expect(find.byType(SuppliersView), findsOneWidget);
  });

  testWidgets('/supplier without an int id lands on the debts tab', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    for (final extra in [null, '3']) {
      router.go(AppRoutes.homePath);
      await tester.pumpAndSettle();

      router.go(AppRoutes.supplierPath, extra: extra);
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.debtsPath,
      );
      expect(find.text('مفيش ديون'), findsOneWidget);
      expect(find.byType(SupplierView), findsNothing);
    }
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

  testWidgets(
    'paying all of two open invoices on 07 closes both through the database',
    (tester) async {
      final products = sl<ProductsLocalDataSource>();
      await products.add(sampleDraft());
      final line = sampleLine(
        product: (await products.getAll()).single,
        qty: 1,
      );
      final sales = sl<SalesLocalDataSource>();
      await sales.add(
        sampleSaleDraft(
          customerName: 'سامي',
          isDebt: true,
          plate: 'س ب ع 2190',
          lines: [line],
        ),
      );
      final sami = (await sales.getCustomers()).single;
      await sales.add(
        sampleSaleDraft(
          customerId: sami.id,
          customerName: sami.name,
          isDebt: true,
          plate: 'ط م ر 441',
          lines: [line],
        ),
      );
      await pumpRouter(tester);

      await tester.tap(navLabel('المديونيات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('سامي'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'الدفعة بتتوزع تلقائي من الأقدم للأحدث، أو على فاتورة تختارها',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('تسجيل دفعة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('كل المتبقي · 1,900'));
      await tester.pump();
      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pumpAndSettle();

      expect(
        find.text('اتسجلت دفعة 1,900 ج.م · فاتورتين اتقفلوا'),
        findsOneWidget,
      );
      expect(find.text('0'), findsOneWidget);
      expect(find.textContaining('الدفعة بتتوزع'), findsNothing);
      expect(find.text('تسجيل دفعة'), findsNothing);
      expect(find.text('الفواتير المفتوحة'), findsNothing);
      expect(find.text('فواتير خالصة'), findsOneWidget);
      expect(find.text('فاتورة 1'), findsOneWidget);
      expect(find.text('فاتورة 2'), findsOneWidget);
      expect(find.text('خالصة'), findsNWidgets(2));
      await settleSnackBar(tester);
    },
  );

  void stubPrinting() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('net.nfet.printing');
    messenger.setMockMethodCallHandler(
      channel,
      (call) async =>
          call.method == 'printingInfo' ? {'canRaster': false} : null,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  testWidgets('a saved sale opens its invoice; back lands on the sales tab', (
    tester,
  ) async {
    stubPrinting();
    await sl<ProductsLocalDataSource>().add(sampleDraft());
    await pumpRouter(tester);

    await tester.tap(navLabel('المبيعات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بيع جديد'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final newSale = tester
        .element(find.byType(NewSaleView))
        .read<NewSaleCubit>();
    newSale
      ..fieldChanged(SaleField.customerName, 'كريم')
      ..addLine(sampleLine(product: newSale.state.products.single, qty: 1));
    await tester.pump();
    await tester.tap(find.text('حفظ وإصدار الفاتورة'));
    await tester.pumpAndSettle();

    expect(find.text('فاتورة 1'), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(find.byType(NewSaleView, skipOffstage: false), findsNothing);

    await tester.tap(find.byTooltip('رجوع'));
    await tester.pumpAndSettle();

    expect(find.byType(SalesView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
    expect(find.text('كريم'), findsOneWidget);
  });

  testWidgets('a sale and an expense added on yesterday land on yesterday', (
    tester,
  ) async {
    stubPrinting();
    await sl<ProductsLocalDataSource>().add(sampleDraft());
    await pumpRouter(tester);
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    bool onYesterday(DateTime at) =>
        DateTime(at.year, at.month, at.day) == yesterday;

    await tester.tap(navLabel('المبيعات'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('اليوم اللي قبله'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('مصروف'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find
          .descendant(
            of: find.byType(AppBottomSheet),
            matching: find.byType(EditableText),
          )
          .first,
      '50',
    );
    await tester.pump();
    await tester.tap(find.text('حفظ المصروف'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('بيع جديد'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('بتاريخ'), findsOneWidget);
    final newSale = tester
        .element(find.byType(NewSaleView))
        .read<NewSaleCubit>();
    newSale
      ..fieldChanged(SaleField.customerName, 'كريم')
      ..addLine(sampleLine(product: newSale.state.products.single, qty: 1));
    await newSale.submit();
    await tester.pumpAndSettle();
    expect(find.text('فاتورة 1'), findsOneWidget);

    final db = sl<AppDatabase>();
    expect(
      onYesterday((await db.select(db.expenses).getSingle()).spentAt),
      isTrue,
    );
    expect(
      onYesterday((await db.select(db.sales).getSingle()).createdAt),
      isTrue,
    );
  });

  testWidgets('an invoice row on the sales tab opens its invoice', (
    tester,
  ) async {
    stubPrinting();
    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft());
    final product = (await products.getAll()).single;
    final id = await sl<SalesLocalDataSource>().add(
      sampleSaleDraft(
        customerName: 'كريم',
        lines: [sampleLine(product: product, qty: 1)],
      ),
    );
    await pumpRouter(tester);

    await tester.tap(navLabel('المبيعات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('كريم'));
    await tester.pumpAndSettle();

    expect(find.text('فاتورة $id'), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SalesView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
  });

  testWidgets('new product covers the bar', (tester) async {
    final router = await pumpRouter(tester);

    router.push(AppRoutes.newProductPath);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(NewProductView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
  });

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

  testWidgets('an invoice covers the bar and reads the database', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    router.push(AppRoutes.invoicePath, extra: 1065);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(InvoiceView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(find.text('فاتورة 1065'), findsOneWidget);
    expect(find.text('حاول تاني'), findsOneWidget);
  });

  testWidgets('/invoice without an int id lands on the sales tab', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    for (final extra in [null, '1065']) {
      router.go(AppRoutes.homePath);
      await tester.pumpAndSettle();

      router.go(AppRoutes.invoicePath, extra: extra);
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.salesPath,
      );
      expect(find.byType(SalesView), findsOneWidget);
      expect(find.byType(InvoiceView), findsNothing);
    }
  });

  testWidgets(
    'a push to /invoice without an id shows the sales view, not a crash',
    (tester) async {
      final router = await pumpRouter(tester);

      router.push(AppRoutes.invoicePath);
      await tester.pumpAndSettle();

      expect(find.byType(SalesView), findsOneWidget);
      expect(find.byType(InvoiceView), findsNothing);
    },
  );

  testWidgets('/restock without an int id lands on the products tab', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    for (final extra in [null, '5']) {
      router.go(AppRoutes.homePath);
      await tester.pumpAndSettle();

      router.go(AppRoutes.restockPath, extra: extra);
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.productsPath,
      );
      expect(find.byType(ProductsView), findsOneWidget);
      expect(find.byType(RestockView), findsNothing);
    }
  });

  testWidgets('/restock with a product id shows the restock screen', (
    tester,
  ) async {
    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft());
    final product = (await products.getAll()).single;
    final router = await pumpRouter(tester);

    router.push(AppRoutes.restockPath, extra: product.id);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(RestockView), findsOneWidget);
  });

  testWidgets('the product-row menu reaches restock', (tester) async {
    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft());
    final router = await pumpRouter(tester);
    router.go(AppRoutes.productsPath);
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(ProductTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('توريد'));
    await tester.pumpAndSettle();

    expect(find.byType(RestockView), findsOneWidget);
  });

  testWidgets('the product-row menu reaches edit', (tester) async {
    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft());
    final router = await pumpRouter(tester);
    router.go(AppRoutes.productsPath);
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(ProductTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تعديل المنتج'));
    await tester.pumpAndSettle();

    expect(find.byType(EditProductView), findsOneWidget);
  });

  testWidgets('the product-row menu reaches recount', (tester) async {
    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft());
    final router = await pumpRouter(tester);
    router.go(AppRoutes.productsPath);
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(ProductTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('جرد المخزون'));
    await tester.pumpAndSettle();

    expect(find.byType(RecountView), findsOneWidget);
  });

  testWidgets('/recount without an int id lands on the products tab', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    for (final extra in [null, '5']) {
      router.go(AppRoutes.homePath);
      await tester.pumpAndSettle();

      router.go(AppRoutes.recountPath, extra: extra);
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.productsPath,
      );
      expect(find.byType(RecountView), findsNothing);
    }
  });

  testWidgets('/recount with a product id shows the recount screen', (
    tester,
  ) async {
    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft());
    final product = (await products.getAll()).single;
    final router = await pumpRouter(tester);

    router.push(AppRoutes.recountPath, extra: product.id);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(RecountView), findsOneWidget);
  });

  testWidgets('a home low-stock item reaches restock', (tester) async {
    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft(sealedQty: 3));
    await pumpRouter(tester);
    await tester.pumpAndSettle();

    final item = find
        .descendant(
          of: find.byType(LowStockCard),
          matching: find.byType(AppListTile),
        )
        .first;
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();

    expect(find.byType(RestockView), findsOneWidget);
  });

  testWidgets('/edit-product without an int id lands on the products tab', (
    tester,
  ) async {
    final router = await pumpRouter(tester);

    for (final extra in [null, '5']) {
      router.go(AppRoutes.homePath);
      await tester.pumpAndSettle();

      router.go(AppRoutes.editProductPath, extra: extra);
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.productsPath,
      );
      expect(find.byType(EditProductView), findsNothing);
    }
  });

  testWidgets('/edit-product with a product id shows the edit screen', (
    tester,
  ) async {
    final products = sl<ProductsLocalDataSource>();
    await products.add(sampleDraft());
    final product = (await products.getAll()).single;
    final router = await pumpRouter(tester);

    router.push(AppRoutes.editProductPath, extra: product.id);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(EditProductView), findsOneWidget);
  });

  testWidgets(
    '06 records an old debt and lands on that customer\'s statement',
    (tester) async {
      final router = await pumpRouter(tester);
      router.go(AppRoutes.debtsPath);
      await tester.pumpAndSettle();

      await tester.tap(find.text('مديونية قديمة'));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(OpeningDebtView), findsOneWidget);

      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(0), 'حسن علي');
      await tester.enterText(fields.at(3), '1500');
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(StatementView), findsOneWidget);
      expect(find.text('مديونية قديمة'), findsOneWidget);
      expect(find.text('حسن علي'), findsWidgets);
    },
  );
}

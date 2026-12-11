import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_spacing.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/divided_list.dart';
import 'package:oil/core/widgets/metric_tile.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/home/view/home_view.dart';
import 'package:oil/features/home/view/widgets/backup_status_chip.dart';
import 'package:oil/features/home/view/widgets/home_header.dart';
import 'package:oil/features/home/view/widgets/low_stock_card.dart';
import 'package:oil/features/home/view/widgets/top_debtors_card.dart';
import 'package:oil/features/home/view_model/home_cubit.dart';
import 'package:oil/features/home/view_model/home_state.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/reminders/view/widgets/reminders_card.dart';
import 'package:oil/features/reminders/view_model/reminders_cubit.dart';
import 'package:oil/features/reminders/view_model/reminders_state.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';

import '../../../support/backup.dart';
import '../../../support/debts.dart';
import '../../../support/products.dart';
import '../../../support/pump_app.dart';
import '../../../support/reminders.dart';
import '../../../support/settings.dart';

class _FakeHomeCubit extends Cubit<HomeState> implements HomeCubit {
  _FakeHomeCubit(super.initialState);

  final calls = <String>[];

  @override
  ProductsRepository get productsRepository => throw UnimplementedError();

  @override
  DebtsRepository get debtsRepository => throw UnimplementedError();

  @override
  SalesRepository get salesRepository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void watch() => calls.add('watch');

  @override
  void refreshDay() => calls.add('refresh');

  void push(HomeState state) => emit(state);
}

final _castrol = sampleProduct(
  brand: 'Castrol',
  grade: 'GTX 20W-50',
  sealedQty: 0,
  looseMl: -2000,
);
final _mobil = sampleProduct(
  id: 2,
  brand: 'Mobil 1',
  grade: '0W-20',
  sizeMl: 1000,
  sealedQty: 2,
  looseMl: 0,
  minSealed: 5,
);
final _valvoline = sampleProduct(
  id: 3,
  brand: 'Valvoline',
  grade: '10W-40',
  sealedQty: 2,
  looseMl: 1500,
);
final _lowStock = [_castrol, _mobil, _valvoline];

HomeLoaded _loaded({
  DateTime? today,
  Money debt = const Money.pounds(14490),
  int debtors = 6,
  int customers = 143,
  Money profit = Money.zero,
  List<Product>? lowStock,
  List<Statement> topDebtors = const [],
  int todaySalesCount = 0,
  Money todayCash = Money.zero,
  Money todayDebt = Money.zero,
  Money monthNet = Money.zero,
  Money lastMonthNet = Money.zero,
}) => HomeLoaded(
  today: today ?? sampleToday,
  debt: debt,
  debtors: debtors,
  customers: customers,
  profit: profit,
  lowStock: lowStock ?? _lowStock,
  topDebtors: topDebtors,
  todaySalesCount: todaySalesCount,
  todayCash: todayCash,
  todayDebt: todayDebt,
  monthNet: monthNet,
  lastMonthNet: lastMonthNet,
);

RemindersState _remindersState([List<Reminder> due = const []]) =>
    RemindersState(
      today: sampleToday,
      reminders: Reminders(due: due),
    );

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!.color;

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  late FakeSettingsCubit settingsCubit;
  late FakeBackupCubit backupCubit;
  late FakeRemindersCubit remindersCubit;

  Future<_FakeHomeCubit> pump(
    WidgetTester tester,
    HomeState state, {
    SettingsState? settings,
    RemindersState? reminders,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = _FakeHomeCubit(state);
    addTearDown(cubit.close);
    settingsCubit = FakeSettingsCubit(
      settings ?? SettingsLoaded(settings: sampleSettings()),
    );
    addTearDown(settingsCubit.close);
    backupCubit = FakeBackupCubit(BackupState(today: sampleToday));
    addTearDown(backupCubit.close);
    remindersCubit = FakeRemindersCubit(reminders ?? _remindersState());
    addTearDown(remindersCubit.close);
    await tester.pumpWidget(
      testApp(
        MultiBlocProvider(
          providers: [
            BlocProvider<SettingsCubit>.value(value: settingsCubit),
            BlocProvider<BackupCubit>.value(value: backupCubit),
            BlocProvider<RemindersCubit>.value(value: remindersCubit),
            BlocProvider<HomeCubit>.value(value: cubit),
          ],
          child: const HomeView(),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  Future<FakeBackupCubit> pumpRouted(
    WidgetTester tester,
    List<GoRoute> routes, {
    HomeState? state,
  }) async {
    final cubit = _FakeHomeCubit(state ?? _loaded());
    addTearDown(cubit.close);
    final settings = FakeSettingsCubit(
      SettingsLoaded(settings: sampleSettings()),
    );
    addTearDown(settings.close);
    final backup = FakeBackupCubit(BackupState(today: sampleToday));
    addTearDown(backup.close);
    final reminders = FakeRemindersCubit(_remindersState());
    addTearDown(reminders.close);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => MultiBlocProvider(
            providers: [
              BlocProvider<SettingsCubit>.value(value: settings),
              BlocProvider<BackupCubit>.value(value: backup),
              BlocProvider<RemindersCubit>.value(value: reminders),
              BlocProvider<HomeCubit>.value(value: cubit),
            ],
            child: const HomeView(),
          ),
        ),
        ...routes,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router));
    return backup;
  }

  GoRoute stub(String path, String text) =>
      GoRoute(path: path, builder: (context, _) => Text(text));

  testWidgets('loading shows the hero over a spinner', (tester) async {
    await pump(tester, HomeLoading(today: sampleToday));

    expect(find.text('زيوت التحرير'), findsOneWidget);
    expect(find.text('الجمعة 25 سبتمبر 2026'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(MetricTile), findsNothing);
  });

  testWidgets('an error keeps the hero, shows the message and retries', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      HomeError(today: sampleToday, failure: const DatabaseFailure('x')),
    );

    expect(find.text('زيوت التحرير'), findsOneWidget);
    expect(find.text('الجمعة 25 سبتمبر 2026'), findsOneWidget);
    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);

    await tester.tap(find.text('حاول تاني'));
    expect(cubit.calls, ['watch']);
  });

  testWidgets('the tiles show the debts first, then this month\'s customers', (
    tester,
  ) async {
    await pump(tester, _loaded());

    expect(find.text('زيوت التحرير'), findsOneWidget);
    expect(find.text('الجمعة 25 سبتمبر 2026'), findsOneWidget);
    expect(find.text('الديون المستحقة'), findsOneWidget);
    expect(find.bySemanticsLabel('14,490 جنيه'), findsOneWidget);
    expect(_colorOf(tester, '14,490'), AppColors.red700);
    expect(find.text('على 6 عملاء'), findsOneWidget);
    expect(_colorOf(tester, 'على 6 عملاء'), AppColors.red700);
    expect(find.text('العملاء'), findsOneWidget);
    expect(find.text('143'), findsOneWidget);
    expect(find.text('الشهر ده'), findsOneWidget);
    expect(
      tester.getCenter(find.text('الديون المستحقة')).dx,
      greaterThan(tester.getCenter(find.text('العملاء')).dx),
    );
  });

  testWidgets('the hero takes the top inset once, and the tiles sit under it', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 141);
    tester.view.viewPadding = const FakeViewPadding(top: 141);
    addTearDown(tester.view.reset);
    await pump(tester, _loaded());

    final inset = 141 / tester.view.devicePixelRatio;
    expect(tester.getTopLeft(find.byType(HomeHeader)).dy, 0);
    expect(
      tester.getTopLeft(find.byType(BackupStatusChip)).dy,
      inset + AppSpacing.s16,
    );
    expect(
      tester.getTopLeft(find.byType(CustomElevatedButton).first).dy,
      tester.getBottomLeft(find.byType(HomeHeader)).dy + AppSpacing.s12,
    );
    expect(
      tester.getTopLeft(find.byType(MetricTile).first).dy,
      greaterThan(
        tester.getTopLeft(find.byType(CustomElevatedButton).first).dy,
      ),
    );
  });

  testWidgets(
    'the hero shows appTitle until settings load, then the stored name',
    (tester) async {
      await pump(tester, _loaded(), settings: const SettingsLoading());

      expect(find.text('محل الجنزوري للزيوت'), findsOneWidget);
      expect(find.text('زيوت التحرير'), findsNothing);

      settingsCubit.push(SettingsLoaded(settings: sampleSettings()));
      await tester.pumpAndSettle();

      expect(find.text('زيوت التحرير'), findsOneWidget);
      expect(find.text('محل الجنزوري للزيوت'), findsNothing);
    },
  );

  testWidgets('a settings error keeps appTitle on the hero', (tester) async {
    await pump(
      tester,
      _loaded(),
      settings: const SettingsError(failure: DatabaseFailure('x')),
    );

    expect(find.text('محل الجنزوري للزيوت'), findsOneWidget);
  });

  testWidgets('a rename redraws the hero alone, and a new threshold nothing', (
    tester,
  ) async {
    await pump(tester, _loaded());
    final tile = tester.widget(find.byType(MetricTile).first);

    settingsCubit.push(
      SettingsLoaded(settings: sampleSettings(shopName: 'زيوت الدقي')),
    );
    await tester.pumpAndSettle();

    expect(find.text('زيوت الدقي'), findsOneWidget);
    expect(find.text('زيوت التحرير'), findsNothing);
    expect(tester.widget(find.byType(MetricTile).first), same(tile));

    final header = tester.widget(find.byType(HomeHeader));
    settingsCubit.push(
      SettingsLoaded(
        settings: sampleSettings(shopName: 'زيوت الدقي', defaultMinSealed: 5),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.widget(find.byType(HomeHeader)), same(header));
  });

  testWidgets(
    'the pill follows the link, the unsaved changes, the health, an upload and the last backup and redraws the hero alone, another status nothing',
    (tester) async {
      await pump(tester, _loaded());
      final tile = tester.widget(find.byType(MetricTile).first);

      expect(find.text('فعّل النسخ'), findsOneWidget);

      backupCubit.push(BackupState(today: sampleToday, linked: true));
      await tester.pumpAndSettle();

      expect(find.text('فعّل النسخ'), findsOneWidget);

      final at = DateTime(2026, 9, 25, 14, 14);
      final backedUp = BackupState(
        today: sampleToday,
        linked: true,
        lastBackupAt: at,
      );
      backupCubit.push(backedUp);
      await tester.pumpAndSettle();

      expect(find.text('آخر نسخة 2:14 م'), findsOneWidget);
      expect(tester.widget(find.byType(MetricTile).first), same(tile));

      final unsaved = backedUp.copyWith(pending: true);
      backupCubit.push(unsaved);
      await tester.pumpAndSettle();

      expect(find.text('في انتظار النسخ'), findsOneWidget);

      final failing = unsaved.copyWith(health: BackupHealth.failed);
      backupCubit.push(failing);
      await tester.pumpAndSettle();

      expect(find.text('النسخ واقف'), findsOneWidget);
      expect(find.text('في انتظار النسخ'), findsNothing);
      expect(tester.widget(find.byType(MetricTile).first), same(tile));

      final retrying = failing.copyWith(status: BackupStatus.autoBackingUp);
      backupCubit.push(retrying);
      await tester.pumpAndSettle();

      expect(find.text('بيتنسخ…'), findsOneWidget);
      expect(tester.widget(find.byType(MetricTile).first), same(tile));

      backupCubit.push(failing.copyWith(status: BackupStatus.idle));
      await tester.pumpAndSettle();

      expect(find.text('النسخ واقف'), findsOneWidget);

      final header = tester.widget(find.byType(HomeHeader));
      backupCubit.push(failing.copyWith(status: BackupStatus.listing));
      await tester.pumpAndSettle();

      expect(tester.widget(find.byType(HomeHeader)), same(header));
    },
  );

  testWidgets('the pill goes to the settings tab and starts nothing', (
    tester,
  ) async {
    final backup = await pumpRouted(tester, [
      stub(AppRoutes.settingsPath, 'settings'),
    ]);

    await tester.tap(find.text('فعّل النسخ'));
    await tester.pumpAndSettle();

    expect(find.text('settings'), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
    expect(backup.calls, isEmpty);
  });

  testWidgets('no debtor reads «مفيش ديون» without the danger tone', (
    tester,
  ) async {
    await pump(
      tester,
      _loaded(
        debt: Money.zero,
        debtors: 0,
        profit: const Money.pounds(1240),
        todayCash: const Money.pounds(300),
        monthNet: const Money.pounds(500),
      ),
    );

    expect(find.bySemanticsLabel('0 جنيه'), findsOneWidget);
    expect(_colorOf(tester, '0'), lightColorScheme.onSurface);
    expect(find.text('مفيش ديون'), findsOneWidget);
    expect(_colorOf(tester, 'مفيش ديون'), lightColorScheme.onSurfaceVariant);
  });

  testWidgets('the card lists the low products and goes when none is low', (
    tester,
  ) async {
    final cubit = await pump(tester, _loaded());

    expect(find.text('قرب يخلص'), findsOneWidget);
    expect(
      tester.widget<LowStockCard>(find.byType(LowStockCard)).products,
      _lowStock,
    );

    cubit.push(_loaded(lowStock: const []));
    await tester.pumpAndSettle();

    expect(find.byType(LowStockCard), findsNothing);
    expect(find.text('قرب يخلص'), findsNothing);
    expect(find.byType(MetricTile), findsNWidgets(2));
  });

  testWidgets('a new day moves the hero\'s date and keeps the tiles', (
    tester,
  ) async {
    final cubit = await pump(tester, _loaded());
    final tile = tester.widget(find.byType(MetricTile).first);

    cubit.push(_loaded(today: DateTime(2026, 9, 26)));
    await tester.pumpAndSettle();

    expect(find.text('السبت 26 سبتمبر 2026'), findsOneWidget);
    expect(find.text('الجمعة 25 سبتمبر 2026'), findsNothing);
    expect(tester.widget(find.byType(MetricTile).first), same(tile));

    cubit.push(_loaded(today: DateTime(2026, 9, 26), customers: 144));
    await tester.pumpAndSettle();

    expect(find.text('144'), findsOneWidget);
    expect(tester.widget(find.byType(MetricTile).first), isNot(same(tile)));
  });

  testWidgets('«عرض الكل» switches to the products tab', (tester) async {
    await pumpRouted(tester, [stub(AppRoutes.productsPath, 'products')]);

    await tester.ensureVisible(find.text('عرض الكل'));
    await tester.tap(find.text('عرض الكل'));
    await tester.pumpAndSettle();

    expect(find.text('products'), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
  });

  testWidgets('today\'s net profit sits under the tiles with a chevron', (
    tester,
  ) async {
    await pump(tester, _loaded(profit: const Money.pounds(1240)));
    final row = find.widgetWithText(AppListTile, 'صافي ربح النهارده');

    expect(tester.getSemantics(row).label, contains('1,240 جنيه'));
    expect(
      find.descendant(of: row, matching: find.byIcon(AppIcons.forward)),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(row).dy,
      greaterThan(tester.getBottomLeft(find.byType(MetricTile).last).dy),
    );
    expect(
      tester.getBottomLeft(row).dy,
      lessThan(tester.getTopLeft(find.byType(LowStockCard)).dy),
    );
  });

  testWidgets(
    'a losing day reads «خسارة النهارده» with the amount unsigned, in red',
    (tester) async {
      await pump(tester, _loaded(profit: const Money.pounds(-200)));
      final label = tester
          .getSemantics(find.widgetWithText(AppListTile, 'خسارة النهارده'))
          .label;

      expect(label, contains('200 جنيه'));
      expect(label, isNot(contains('-')));
      expect(_colorOf(tester, '200'), AppTone.danger.colors.color);
      expect(find.text('صافي ربح النهارده'), findsNothing);
    },
  );

  testWidgets('a tap on the row pushes /profits', (tester) async {
    await pumpRouted(tester, [stub(AppRoutes.profitsPath, 'profits')]);

    await tester.ensureVisible(find.text('صافي ربح النهارده'));
    await tester.tap(find.text('صافي ربح النهارده'));
    await tester.pumpAndSettle();

    expect(find.text('profits'), findsOneWidget);
  });

  testWidgets('a profit-only emit rebuilds the body', (tester) async {
    final cubit = await pump(tester, _loaded());

    cubit.push(_loaded(profit: const Money.pounds(130)));
    await tester.pumpAndSettle();

    expect(find.text('130'), findsOneWidget);
  });

  testWidgets('coming back to the app refreshes the day', (tester) async {
    final cubit = await pump(tester, _loaded());

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(cubit.calls, isEmpty);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(cubit.calls, ['refresh']);
  });

  testWidgets('the quick actions push new sale and go to debts', (
    tester,
  ) async {
    await pumpRouted(tester, [
      stub(AppRoutes.newSalePath, 'new sale'),
      stub(AppRoutes.debtsPath, 'debts'),
    ]);

    await tester.tap(find.text('بيع جديد'));
    await tester.pumpAndSettle();
    expect(find.text('new sale'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('تسجيل دفعة'));
    await tester.pumpAndSettle();
    expect(find.text('debts'), findsOneWidget);
  });

  testWidgets(
    '«النهارده لحد دلوقتي» shows the count, the split and the total',
    (tester) async {
      await pump(
        tester,
        _loaded(
          todaySalesCount: 3,
          todayCash: const Money.pounds(1200),
          todayDebt: const Money.pounds(950),
        ),
      );
      final row = find.widgetWithText(AppListTile, 'النهارده لحد دلوقتي');

      expect(
        find.descendant(of: row, matching: find.text('3 فواتير')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('كاش 1,200 · آجل 950')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('2,150 جنيه'), findsOneWidget);
    },
  );

  testWidgets('a quiet «النهارده لحد دلوقتي» reads zeros', (tester) async {
    await pump(tester, _loaded());
    final row = find.widgetWithText(AppListTile, 'النهارده لحد دلوقتي');

    expect(
      find.descendant(of: row, matching: find.text('0 فاتورة')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('كاش 0 · آجل 0')),
      findsOneWidget,
    );
  });

  testWidgets(
    '«الشهر ده مقابل اللي فات» words the delta above, below and equal',
    (tester) async {
      final cubit = await pump(
        tester,
        _loaded(
          monthNet: const Money.pounds(900),
          lastMonthNet: const Money.pounds(700),
        ),
      );
      final row = find.widgetWithText(AppListTile, 'الشهر ده مقابل اللي فات');

      expect(
        find.descendant(of: row, matching: find.text('أكتر بـ 200')),
        findsOneWidget,
      );
      expect(
        _colorOf(tester, 'أكتر بـ 200'),
        lightColorScheme.onSurfaceVariant,
      );
      expect(
        find.descendant(of: row, matching: find.text('الشهر اللي فات 700')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('900 جنيه'), findsOneWidget);

      cubit.push(
        _loaded(
          monthNet: const Money.pounds(700),
          lastMonthNet: const Money.pounds(900),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: row, matching: find.text('أقل بـ 200')),
        findsOneWidget,
      );
      expect(_colorOf(tester, 'أقل بـ 200'), lightColorScheme.onSurfaceVariant);

      cubit.push(
        _loaded(
          monthNet: const Money.pounds(700),
          lastMonthNet: const Money.pounds(700),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: row, matching: find.text('زي اللي فات')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a losing month reads the absolute in danger, last month «خسارة …», no minus',
    (tester) async {
      await pump(
        tester,
        _loaded(
          monthNet: const Money.pounds(-200),
          lastMonthNet: const Money.pounds(-50),
          lowStock: const [],
        ),
      );
      final row = find.widgetWithText(AppListTile, 'الشهر ده مقابل اللي فات');

      expect(find.bySemanticsLabel('200 جنيه'), findsOneWidget);
      expect(_colorOf(tester, '200'), AppTone.danger.colors.color);
      expect(
        find.descendant(
          of: row,
          matching: find.text('الشهر اللي فات خسارة 50'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('-'), findsNothing);
    },
  );

  testWidgets('the top-debtors list shows with debtors and is gone with none', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _loaded(
        topDebtors: [sampleDebtor(id: 1, name: 'كريم فؤاد', pounds: 5200)],
      ),
    );

    expect(find.byType(TopDebtorsCard), findsOneWidget);
    expect(find.text('كريم فؤاد'), findsOneWidget);

    cubit.push(_loaded());
    await tester.pumpAndSettle();

    expect(find.byType(TopDebtorsCard), findsNothing);
  });

  testWidgets('a top-debtor row opens that customer\'s statement', (
    tester,
  ) async {
    await pumpRouted(
      tester,
      [
        GoRoute(
          path: AppRoutes.customerStatementPath,
          builder: (context, state) => Text('statement ${state.extra}'),
        ),
      ],
      state: _loaded(
        topDebtors: [sampleDebtor(id: 7, name: 'كريم فؤاد', pounds: 5200)],
      ),
    );

    await tester.ensureVisible(find.text('كريم فؤاد'));
    await tester.tap(find.text('كريم فؤاد'));
    await tester.pumpAndSettle();

    expect(find.text('statement 7'), findsOneWidget);
  });

  testWidgets('the reminders card sits between the tiles and the debtors', (
    tester,
  ) async {
    await pump(
      tester,
      _loaded(
        topDebtors: [sampleDebtor(id: 1, name: 'كريم فؤاد', pounds: 5200)],
      ),
      reminders: _remindersState([sampleReminder()]),
    );

    expect(find.byType(RemindersCard), findsOneWidget);
    expect(find.text('معادهم للتغيير'), findsOneWidget);
    expect(find.text('خالد منصور'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(RemindersCard)).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.byType(MetricTile).first).dy,
      ),
    );
    expect(
      tester.getTopLeft(find.byType(TopDebtorsCard)).dy,
      greaterThan(tester.getBottomLeft(find.byType(RemindersCard)).dy),
    );
  });

  testWidgets('a hidden card adds no gap and a shown one adds one', (
    tester,
  ) async {
    await pump(tester, _loaded());
    final tilesBottom = tester.getBottomLeft(find.byType(MetricTile).first).dy;
    final today = find.widgetWithText(AppListTile, 'النهارده لحد دلوقتي');
    final hiddenGap = tester.getTopLeft(find.byType(DividedList).first).dy;

    remindersCubit.push(_remindersState([sampleReminder()]));
    await tester.pumpAndSettle();
    final card = find.descendant(
      of: find.byType(RemindersCard),
      matching: find.byType(DividedList),
    );

    expect(today, findsOneWidget);
    expect(hiddenGap - tilesBottom, AppSpacing.s12);
    expect(tester.getTopLeft(card).dy - tilesBottom, AppSpacing.s12);
    expect(
      tester.getTopLeft(find.byType(DividedList).at(1)).dy -
          tester.getBottomLeft(card).dy,
      AppSpacing.s12,
    );
  });

  testWidgets('the reminders card follows its cubit and never moves home', (
    tester,
  ) async {
    await pump(tester, _loaded());
    final tile = tester.widget(find.byType(MetricTile).first);

    expect(find.text('معادهم للتغيير'), findsNothing);

    remindersCubit.push(_remindersState([sampleReminder()]));
    await tester.pumpAndSettle();

    expect(find.text('معادهم للتغيير'), findsOneWidget);
    expect(tester.widget(find.byType(MetricTile).first), same(tile));

    remindersCubit.push(_remindersState());
    await tester.pumpAndSettle();

    expect(find.text('معادهم للتغيير'), findsNothing);
    expect(tester.widget(find.byType(MetricTile).first), same(tile));
  });

  for (final (label, state, text) in [
    (
      'top debtors',
      _loaded(
        topDebtors: [sampleDebtor(id: 1, name: 'وليد سمير', pounds: 400)],
      ),
      'وليد سمير',
    ),
    ('the day count', _loaded(todaySalesCount: 5), '5 فواتير'),
    (
      'today\'s cash',
      _loaded(todayCash: const Money.pounds(300)),
      'كاش 300 · آجل 0',
    ),
    (
      'today\'s debt',
      _loaded(todayDebt: const Money.pounds(800)),
      'كاش 0 · آجل 800',
    ),
    ('this month', _loaded(monthNet: const Money.pounds(500)), 'أكتر بـ 500'),
    (
      'last month',
      _loaded(lastMonthNet: const Money.pounds(400)),
      'أقل بـ 400',
    ),
  ]) {
    testWidgets('buildWhen repaints when only $label changes', (tester) async {
      final cubit = await pump(tester, _loaded());

      cubit.push(state);
      await tester.pumpAndSettle();

      expect(find.text(text), findsOneWidget);
    });
  }

  for (final locale in testLocales) {
    testWidgets(
      'holds at 320 wide and 1.3x text with tiles of one height, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(
          tester,
          _loaded(
            debt: const Money.pounds(123450),
            topDebtors: [
              sampleDebtor(
                id: 1,
                name: 'عبد الرحمن أبو العلا الشناوي',
                pounds: 98760,
              ),
              sampleDebtor(
                id: 2,
                name: 'محمود عبد الفتاح القصبي',
                pounds: 54320,
              ),
              sampleDebtor(
                id: 3,
                name: 'سمية عبد الحكيم الدسوقي',
                pounds: 21000,
              ),
            ],
            todaySalesCount: 12,
            todayCash: const Money.pounds(45600),
            todayDebt: const Money.pounds(78900),
            monthNet: const Money.pounds(654300),
            lastMonthNet: const Money.pounds(123400),
          ),
          reminders: _remindersState([
            sampleReminder(name: 'عبد الرحمن أبو العلا الشناوي'),
            sampleReminder(key: 'b', name: 'خالد منصور', ownGap: true),
          ]),
          locale: locale,
          textScale: 1.3,
        );

        expect(tester.takeException(), isNull);
        final tiles = find.byType(MetricTile);
        expect(
          tester.getSize(tiles.first).height,
          tester.getSize(tiles.last).height,
        );
        final buttons = find.byType(CustomElevatedButton);
        expect(
          tester.getSize(buttons.at(0)).height,
          tester.getSize(buttons.at(1)).height,
        );
        await expectMeetsGuidelines(tester);
      },
    );
  }

  for (final (locale, title, viewAll) in [
    (AppLocales.arabic, 'قرب يخلص', 'عرض الكل'),
    (AppLocales.english, 'Running low', 'View all'),
  ]) {
    testWidgets(
      'at 320 wide and 2x text «عرض الكل» moves under the title, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(
          tester,
          _loaded(
            monthNet: const Money.pounds(900),
            lastMonthNet: const Money.pounds(700),
          ),
          locale: locale,
          textScale: 2,
        );

        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text(viewAll));
        expect(
          tester.getTopLeft(find.text(viewAll)).dy,
          greaterThan(tester.getBottomLeft(find.text(title)).dy),
        );
      },
    );
  }
}

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_icon_button.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/statement_view.dart';
import 'package:oil/features/debts/view/widgets/deferred_invoice_card.dart';
import 'package:oil/features/debts/view_model/collection_cubit.dart';
import 'package:oil/features/debts/view_model/statement_cubit.dart';
import 'package:oil/features/debts/view_model/statement_state.dart';
import 'package:oil/features/debts/view_model/void_collection_cubit.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';

import '../../../support/debts.dart';
import '../../../support/export.dart';
import '../../../support/pump_app.dart';
import '../../../support/sales.dart';
import '../../../support/settings.dart';
import '../../../support/whatsapp.dart';

class _FakeStatementCubit extends Cubit<StatementState>
    implements StatementCubit {
  _FakeStatementCubit(super.initialState);

  final watches = <int>[];
  final sends = <bool>[];
  final plates = <String?>[];
  var doneCalls = 0;

  @override
  DebtsRepository get repository => throw UnimplementedError();

  @override
  SalesRepository get sales => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void watch(int customerId) => watches.add(customerId);

  @override
  Future<void> send({required bool full, String? plate}) async {
    sends.add(full);
    plates.add(plate);
  }

  @override
  void done() => doneCalls++;

  void push(StatementState state) => emit(state);
}

const _launcher = MethodChannel('plugins.flutter.io/url_launcher');
const _genericError = 'حصلت مشكلة، حاول تاني';
const _whatsapp = 'واتساب';
const _addReminder = 'ضيف تذكير';
final _oct18 = DateTime(2026, 10, 18);

final _paidOff = sampleDebtInvoice(
  paid: const Money.pounds(500),
  latest: (amount: const Money.pounds(300), paidAt: DateTime(2026, 9, 25, 14)),
);
final _collection = samplePayment(
  id: 8,
  createdAt: DateTime(2026, 9, 25, 14),
  amount: const Money.pounds(1000),
  allocations: const [
    Allocation(saleId: 1042, amount: Money.pounds(300)),
    Allocation(saleId: 1057, amount: Money.pounds(700)),
  ],
);
final _afterCollection = sampleStatement(
  open: [
    sampleDebtInvoice(
      id: 1057,
      createdAt: DateTime(2026, 9, 20, 10),
      plate: 'ط م ر 441',
      total: const Money.pounds(1000),
      paid: const Money.pounds(700),
      latest: (
        amount: const Money.pounds(700),
        paidAt: DateTime(2026, 9, 25, 14),
      ),
    ),
  ],
  paidOff: [_paidOff],
  payments: [_collection, samplePayment()],
);

StatementLoaded _loaded([Statement? statement]) => StatementLoaded(
  statement: statement ?? sampleStatement(),
  today: sampleToday,
);

StatementLoaded _ready({
  required bool full,
  String? plate,
  Statement? statement,
  List<Invoice> invoices = const [],
}) => StatementLoaded(
  statement: statement ?? sampleStatement(),
  today: _oct18,
  send: StatementSend.ready,
  full: full,
  plate: plate,
  invoices: invoices,
);

String _owing(String shop, String amount) =>
    'أهلًا يا \u2068أحمد سعيد\u2069، ده كشف حسابك عند \u2068$shop\u2069. المتبقي عليك $amount ج.م';

String _settled(String shop) =>
    'أهلًا يا \u2068أحمد سعيد\u2069، ده كشف حسابك عند \u2068$shop\u2069. حسابك خالص';

Finder _appBarTexts() =>
    find.descendant(of: find.byType(AppBar), matching: find.byType(Text));

List<String> _actions(WidgetTester tester) => [
  for (final button in tester.widgetList<CustomIconButton>(
    find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(CustomIconButton),
    ),
  ))
    button.tooltip,
];

CustomIconButton _whatsappButton(WidgetTester tester) => tester
    .widgetList<CustomIconButton>(find.byType(CustomIconButton))
    .firstWhere((button) => button.tooltip == _whatsapp);

void main() {
  late MockDebtsRepository repository;
  late List<MethodCall> launches;
  late bool dialerAnswers;
  late FakeSettingsCubit settings;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  setUp(() async {
    repository = MockDebtsRepository();
    await sl.reset();
    sl.registerFactory(() => CollectionCubit(repository: repository));
    sl.registerFactory(() => VoidCollectionCubit(repository: repository));
    launches = [];
    dialerAnswers = true;
    settings = FakeSettingsCubit(SettingsLoaded(settings: sampleSettings()));
    addTearDown(settings.close);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_launcher, (call) async {
          launches.add(call);
          return dialerAnswers;
        });
  });

  tearDown(() => sl.reset());

  _FakeStatementCubit cubitWith(StatementState state) {
    final cubit = _FakeStatementCubit(state);
    addTearDown(cubit.close);
    return cubit;
  }

  Future<_FakeStatementCubit> pump(
    WidgetTester tester,
    StatementState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = cubitWith(state);
    await tester.pumpWidget(
      testApp(
        MultiBlocProvider(
          providers: [
            BlocProvider<SettingsCubit>.value(value: settings),
            BlocProvider<StatementCubit>.value(value: cubit),
          ],
          child: const StatementView(id: 12),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  Future<_FakeStatementCubit> sendReady(
    WidgetTester tester,
    StatementLoaded ready,
    List<MethodCall> channel, {
    Locale locale = AppLocales.arabic,
  }) async {
    final cubit = await pump(
      tester,
      StatementLoaded(statement: ready.statement, today: ready.today),
      locale: locale,
    );
    cubit.push(ready);
    await settleShare(tester, channel);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    return cubit;
  }

  testWidgets('loading shows «كشف حساب» over a spinner, with no actions', (
    tester,
  ) async {
    await pump(tester, const StatementLoading());

    expect(find.text('كشف حساب'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byTooltip('اتصال'), findsNothing);
    expect(find.byTooltip(_whatsapp), findsNothing);
    expect(find.byTooltip(_addReminder), findsNothing);
  });

  testWidgets(
    'an error shows the localized message, watches again and no actions',
    (tester) async {
      final cubit = await pump(
        tester,
        const StatementError(failure: DatabaseFailure('x')),
      );

      expect(find.text('كشف حساب'), findsOneWidget);
      expect(
        find.text('حصلت مشكلة في بيانات المحل، حاول تاني'),
        findsOneWidget,
      );
      expect(find.byTooltip(_whatsapp), findsNothing);
      expect(find.byTooltip(_addReminder), findsNothing);

      await tester.tap(find.text('حاول تاني'));
      expect(cubit.watches, [12]);
    },
  );

  testWidgets(
    '07: the balance, two open invoices with the rule, and the history',
    (tester) async {
      await pump(tester, _loaded());

      expect(find.text('أحمد سعيد'), findsOneWidget);
      expect(find.text('\u206801012345678\u2069'), findsOneWidget);
      expect(find.byTooltip('اتصال'), findsOneWidget);
      expect(find.text('المتبقي عليه'), findsOneWidget);
      expect(find.text('1,300'), findsOneWidget);
      expect(find.text('فاتورتين مفتوحتين'), findsOneWidget);
      expect(find.text('آخر دفعة 15 سبتمبر'), findsOneWidget);
      expect(find.text('تسجيل دفعة'), findsOneWidget);
      expect(
        find.text(
          'الدفعة بتتوزع تلقائي من الأقدم للأحدث، أو على فاتورة تختارها',
        ),
        findsOneWidget,
      );
      expect(find.text('الفواتير المفتوحة'), findsOneWidget);
      expect(find.byType(DeferredInvoiceCard), findsNWidgets(2));
      expect(find.text('فواتير خالصة'), findsNothing);
      expect(find.text('سجل الدفعات'), findsOneWidget);
      expect(find.text('200 ج.م · 15 سبتمبر'), findsOneWidget);
      expect(find.text('على 1042'), findsOneWidget);
    },
  );

  testWidgets(
    '07c: one open invoice drops the rule; a paid-off row and the split show',
    (tester) async {
      await pump(tester, _loaded(_afterCollection));

      expect(find.text('300'), findsNWidgets(2));
      expect(find.text('فاتورة واحدة مفتوحة'), findsOneWidget);
      expect(find.text('آخر دفعة النهارده'), findsOneWidget);
      expect(find.text('تسجيل دفعة'), findsOneWidget);
      expect(find.textContaining('الدفعة بتتوزع'), findsNothing);
      expect(find.byType(DeferredInvoiceCard), findsOneWidget);
      expect(find.text('فواتير خالصة'), findsOneWidget);
      expect(find.text('فاتورة 1042'), findsOneWidget);
      expect(
        find.text('12 سبتمبر 2026 · لوحة \u2068س ب ع 2190\u2069'),
        findsOneWidget,
      );
      expect(find.text('خالصة'), findsOneWidget);
      expect(find.text('1,000 ج.م · النهارده'), findsOneWidget);
      expect(find.text('300 على 1042 · 700 على 1057'), findsOneWidget);
      expect(find.text('200 ج.م · 15 سبتمبر'), findsOneWidget);
    },
  );

  testWidgets(
    'nothing left keeps the screen, hides «تسجيل دفعة» but still offers «واتساب»',
    (tester) async {
      await pump(
        tester,
        _loaded(
          sampleStatement(
            open: const [],
            paidOff: [
              _paidOff,
              sampleDebtInvoice(
                id: 1057,
                createdAt: DateTime(2026, 9, 20, 10),
                plate: 'ط م ر 441',
                total: const Money.pounds(1000),
                paid: const Money.pounds(1000),
              ),
            ],
          ),
        ),
      );

      expect(find.text('0'), findsOneWidget);
      expect(find.text('مفيش فواتير مفتوحة'), findsOneWidget);
      expect(find.text('تسجيل دفعة'), findsNothing);
      expect(find.textContaining('الدفعة بتتوزع'), findsNothing);
      expect(find.text('الفواتير المفتوحة'), findsNothing);
      expect(find.byType(DeferredInvoiceCard), findsNothing);
      expect(find.text('خالصة'), findsNWidgets(2));
      expect(_actions(tester), ['اتصال', _addReminder, _whatsapp]);
    },
  );

  testWidgets(
    'a customer without a phone has no dial but still offers «واتساب»',
    (tester) async {
      await pump(
        tester,
        _loaded(
          sampleStatement(
            customer: sampleCustomer(id: 14),
            open: [sampleDebtInvoice(paid: Money.zero)],
            payments: const [],
          ),
        ),
      );

      expect(find.text('محمد فتحي'), findsOneWidget);
      expect(_appBarTexts(), findsOneWidget);
      expect(find.byTooltip('اتصال'), findsNothing);
      expect(_actions(tester), [_addReminder, _whatsapp]);
      expect(find.textContaining('آخر دفعة'), findsNothing);
      expect(find.text('سجل الدفعات'), findsNothing);
    },
  );

  testWidgets('the dial opens tel: with the phone in the dialer', (
    tester,
  ) async {
    await pump(tester, _loaded());

    await tester.tap(find.byTooltip('اتصال'));
    await tester.pump();

    expect(launches.single.method, 'launch');
    expect(launches.single.arguments, containsPair('url', 'tel:01012345678'));
    expect(find.text(_genericError), findsNothing);
  });

  testWidgets(
    'a phone with spaces and a «+» is isolated in the app bar and dialled as saved',
    (tester) async {
      await pump(
        tester,
        _loaded(
          sampleStatement(
            customer: sampleCustomer(
              id: 12,
              name: 'أحمد سعيد',
              phone: '+20 101 234 5678',
            ),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('\u2068+20 101 234 5678\u2069'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('اتصال'));
      await tester.pump();

      expect(
        launches.single.arguments,
        containsPair('url', 'tel:+20%20101%20234%205678'),
      );
    },
  );

  testWidgets('a dial nothing can answer shows the error', (tester) async {
    dialerAnswers = false;
    await pump(tester, _loaded());

    await tester.tap(find.byTooltip('اتصال'));
    await tester.pump();

    expect(find.text(_genericError), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('«واتساب» is the filled success button after «اتصال»', (
    tester,
  ) async {
    await pump(tester, _loaded());

    expect(_actions(tester), ['اتصال', _addReminder, _whatsapp]);
    final button = _whatsappButton(tester);
    expect(button.style, CustomIconButtonStyle.filled);
    expect(button.tone, AppTone.success);
  });

  testWidgets('a dashed phone keeps the dial and still offers «واتساب»', (
    tester,
  ) async {
    await pump(
      tester,
      _loaded(
        sampleStatement(
          customer: sampleCustomer(id: 12, name: 'أحمد سعيد', phone: '-'),
        ),
      ),
    );

    expect(_actions(tester), ['اتصال', _addReminder, _whatsapp]);
  });

  testWidgets('«ضيف تذكير» pushes /new-reminder with the customer id', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = cubitWith(_loaded());
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => BlocProvider<StatementCubit>.value(
            value: cubit,
            child: const StatementView(id: 12),
          ),
        ),
        GoRoute(
          path: AppRoutes.newReminderPath,
          builder: (context, state) => Text('new reminder ${state.extra}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router));

    expect(find.text('أحمد سعيد').hitTestable(), findsOneWidget);
    expect(find.byIcon(AppIcons.droplet), findsOneWidget);

    await tester.tap(find.byTooltip(_addReminder));
    await tester.pumpAndSettle();

    expect(find.text('new reminder 12'), findsOneWidget);
  });

  testWidgets('while sending «واتساب» is disabled', (tester) async {
    await pump(tester, _loaded().copyWith(send: StatementSend.inProgress));

    expect(_whatsappButton(tester).onTap, isNull);
  });

  for (final (label, full) in [
    ('الفواتير اللي عليه', false),
    ('كشف حساب كامل', true),
  ]) {
    testWidgets('owing, «$label» starts send(full: $full)', (tester) async {
      final cubit = await pump(tester, _loaded());

      await tester.tap(find.byTooltip(_whatsapp));
      await tester.pumpAndSettle();
      expect(find.text('تبعت إيه على واتساب؟'), findsOneWidget);

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(cubit.sends, [full]);
    });
  }

  testWidgets('owing on two cars, the sheet sends one car\'s invoices', (
    tester,
  ) async {
    final cubit = await pump(tester, _loaded());

    await tester.tap(find.byTooltip(_whatsapp));
    await tester.pumpAndSettle();
    expect(find.text('فواتير عربية \u2068س ب ع 2190\u2069'), findsOneWidget);

    await tester.tap(find.text('فواتير عربية \u2068ط م ر 441\u2069'));
    await tester.pumpAndSettle();

    expect(cubit.sends, [false]);
    expect(cubit.plates, ['ط م ر 441']);
  });

  testWidgets(
    'owing on two cars, a plate pill shows only that car\'s invoices',
    (tester) async {
      await pump(tester, _loaded());
      expect(find.byType(DeferredInvoiceCard), findsNWidgets(2));

      await tester.ensureVisible(find.text('ط م ر 441'));
      await tester.tap(find.text('ط م ر 441'));
      await tester.pump();
      expect(find.byType(DeferredInvoiceCard), findsOneWidget);

      await tester.tap(find.text('الكل'));
      await tester.pump();
      expect(find.byType(DeferredInvoiceCard), findsNWidgets(2));
    },
  );

  testWidgets('owing on one car, there are no plate pills or rows', (
    tester,
  ) async {
    await pump(tester, _loaded(_afterCollection));

    expect(find.text('الكل'), findsNothing);
    await tester.tap(find.byTooltip(_whatsapp));
    await tester.pumpAndSettle();
    expect(find.textContaining('فواتير عربية'), findsNothing);
  });

  testWidgets('a ready one-car statement names the file and caption for it', (
    tester,
  ) async {
    final sends = mockWhatsapp();
    mockShare();
    await sendReady(
      tester,
      _ready(full: false, plate: 'ط م ر 441', invoices: [sampleInvoice()]),
      sends,
    );

    final args = sends.single.arguments as Map;
    expect(
      args['path'],
      endsWith('/whatsapp/فواتير عربية ط م ر 441 18-10-2026.pdf'),
    );
    expect(
      args['text'],
      'أهلًا يا \u2068أحمد سعيد\u2069، دي فواتير عربية \u2068ط م ر 441\u2069 عند \u2068زيوت التحرير\u2069. المتبقي عليها 1,000 ج.م',
    );
  });

  testWidgets('owing, dismissing the sheet sends nothing', (tester) async {
    final cubit = await pump(tester, _loaded());

    await tester.tap(find.byTooltip(_whatsapp));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(400, 10));
    await tester.pumpAndSettle();

    expect(cubit.sends, isEmpty);
  });

  testWidgets(
    'at a zero balance a tap sends the full statement with no sheet',
    (tester) async {
      final cubit = await pump(
        tester,
        _loaded(
          sampleStatement(
            open: const [],
            paidOff: [_paidOff],
            payments: const [],
          ),
        ),
      );

      await tester.tap(find.byTooltip(_whatsapp));
      await tester.pumpAndSettle();

      expect(find.text('تبعت إيه على واتساب؟'), findsNothing);
      expect(cubit.sends, [true]);
    },
  );

  testWidgets(
    'a ready open statement sends the open PDF on WhatsApp and marks done',
    (tester) async {
      final sends = mockWhatsapp();
      mockShare();
      final cubit = await sendReady(
        tester,
        _ready(full: false, invoices: [sampleInvoice()]),
        sends,
      );

      expect(sends, hasLength(1));
      final args = sends.single.arguments as Map;
      expect(
        args['path'],
        endsWith('/whatsapp/الفواتير المفتوحة 18-10-2026.pdf'),
      );
      expect(args['phone'], '201012345678');
      expect(args['text'], _owing('زيوت التحرير', '1,300'));
      expect(cubit.doneCalls, 1);
    },
  );

  testWidgets('a ready full statement names the file «كشف حساب»', (
    tester,
  ) async {
    final sends = mockWhatsapp();
    mockShare();
    await sendReady(
      tester,
      _ready(full: true, invoices: [sampleInvoice()]),
      sends,
    );

    expect(
      (sends.single.arguments as Map)['path'],
      endsWith('/whatsapp/كشف حساب 18-10-2026.pdf'),
    );
  });

  testWidgets('a ready statement at a zero balance sends the settled caption', (
    tester,
  ) async {
    final sends = mockWhatsapp();
    mockShare();
    await sendReady(
      tester,
      _ready(
        full: true,
        statement: sampleStatement(
          open: const [],
          paidOff: [_paidOff],
          payments: const [],
        ),
        invoices: [sampleInvoice()],
      ),
      sends,
    );

    expect((sends.single.arguments as Map)['text'], _settled('زيوت التحرير'));
  });

  testWidgets('a ready statement with no usable phone sends no jid', (
    tester,
  ) async {
    final sends = mockWhatsapp();
    mockShare();
    await sendReady(
      tester,
      _ready(
        full: false,
        statement: sampleStatement(customer: sampleCustomer(id: 14)),
        invoices: [sampleInvoice()],
      ),
      sends,
    );

    expect((sends.single.arguments as Map)['phone'], isNull);
  });

  testWidgets('a ready statement normalizes a «+20 …» phone to 201…', (
    tester,
  ) async {
    final sends = mockWhatsapp();
    mockShare();
    await sendReady(
      tester,
      _ready(
        full: false,
        statement: sampleStatement(
          customer: sampleCustomer(
            id: 12,
            name: 'أحمد سعيد',
            phone: '+20 101 234 5678',
          ),
        ),
        invoices: [sampleInvoice()],
      ),
      sends,
    );

    expect((sends.single.arguments as Map)['phone'], '201012345678');
  });

  testWidgets('in English the sheet is English and starts send(full: false)', (
    tester,
  ) async {
    final cubit = await pump(tester, _loaded(), locale: AppLocales.english);

    await tester.tap(find.byTooltip('WhatsApp'));
    await tester.pumpAndSettle();
    expect(find.text('What to send on WhatsApp?'), findsOneWidget);
    expect(find.text('Invoices still owed'), findsOneWidget);
    expect(find.text('Full statement'), findsOneWidget);

    await tester.tap(find.text('Invoices still owed'));
    await tester.pumpAndSettle();

    expect(cubit.sends, [false]);
  });

  testWidgets(
    'a ready statement in English still sends an Arabic file name and caption',
    (tester) async {
      final sends = mockWhatsapp();
      mockShare();
      await sendReady(
        tester,
        _ready(full: false, invoices: [sampleInvoice()]),
        sends,
        locale: AppLocales.english,
      );

      final args = sends.single.arguments as Map;
      expect(
        args['path'],
        endsWith('/whatsapp/الفواتير المفتوحة 18-10-2026.pdf'),
      );
      expect(args['text'], _owing('زيوت التحرير', '1,300'));
    },
  );

  testWidgets('with settings loading the caption names «محل الجنزوري للزيوت»', (
    tester,
  ) async {
    settings.push(const SettingsLoading());
    final sends = mockWhatsapp();
    mockShare();
    await sendReady(
      tester,
      _ready(full: false, invoices: [sampleInvoice()]),
      sends,
    );

    expect(
      (sends.single.arguments as Map)['text'],
      _owing('محل الجنزوري للزيوت', '1,300'),
    );
  });

  testWidgets('a failed send shows the localized error and sends nothing', (
    tester,
  ) async {
    final sends = mockWhatsapp();
    mockShare();
    final cubit = await pump(tester, _loaded());

    cubit.push(
      _loaded().copyWith(
        send: StatementSend.failed,
        sendFailure: const DatabaseFailure('x'),
      ),
    );
    await tester.pump();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(sends, isEmpty);
    await settleSnackBar(tester);
  });

  testWidgets('a false channel reply shares the same file and caption', (
    tester,
  ) async {
    final shares = mockShare();
    mockWhatsapp(reply: false);
    final cubit = await sendReady(
      tester,
      _ready(full: false, invoices: [sampleInvoice()]),
      shares,
    );

    expect(shares, hasLength(1));
    final paths = shares.single.arguments['paths'] as List;
    expect(
      paths.single,
      endsWith('/whatsapp/الفواتير المفتوحة 18-10-2026.pdf'),
    );
    expect(shares.single.arguments['text'], _owing('زيوت التحرير', '1,300'));
    expect(cubit.doneCalls, 1);
  });

  testWidgets('a statement re-emission while ready does not send twice', (
    tester,
  ) async {
    final sends = mockWhatsapp();
    mockShare();
    final ready = _ready(full: false, invoices: [sampleInvoice()]);
    final cubit = await sendReady(tester, ready, sends);

    cubit.push(
      ready.copyWith(
        statement: sampleStatement(payments: [samplePayment(id: 9)]),
      ),
    );
    await tester.pump();

    expect(sends, hasLength(1));
  });

  testWidgets('a history row reads as one node', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, _loaded());

    await tester.ensureVisible(find.text('200 ج.م · 15 سبتمبر'));
    await tester.pump();

    expect(
      tester.getSemantics(find.text('200 ج.م · 15 سبتمبر')).label,
      allOf(contains('200 ج.م · 15 سبتمبر'), contains('على 1042')),
    );
    semantics.dispose();
  });

  testWidgets(
    'a card and a paid-off row open their invoice; a collection opens its void',
    (tester) async {
      final cubit = cubitWith(_loaded(_afterCollection));
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => BlocProvider<StatementCubit>.value(
              value: cubit,
              child: const StatementView(id: 12),
            ),
          ),
          GoRoute(
            path: AppRoutes.invoicePath,
            builder: (context, state) => Text('invoice ${state.extra}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(testRouterApp(router));

      await tester.ensureVisible(find.text('فاتورة 1057'));
      await tester.tap(find.text('فاتورة 1057'));
      await tester.pumpAndSettle();
      expect(find.text('invoice 1057'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('فاتورة 1042'));
      await tester.tap(find.text('فاتورة 1042'));
      await tester.pumpAndSettle();
      expect(find.text('invoice 1042'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('300 على 1042 · 700 على 1057'));
      await tester.tap(find.text('300 على 1042 · 700 على 1057'));
      await tester.pumpAndSettle();
      expect(find.textContaining('invoice'), findsNothing);
      expect(find.text('إلغاء التحصيل'), findsOneWidget);
      expect(find.text('ألغِ التحصيل'), findsOneWidget);
    },
  );

  testWidgets(
    'a down-payment row is inert; a voided collection is «ملغاة» and inert',
    (tester) async {
      final voided = samplePayment(
        id: 9,
        createdAt: DateTime(2026, 9, 20, 9),
        amount: const Money.pounds(150),
        allocations: const [
          Allocation(saleId: 1057, amount: Money.pounds(150)),
        ],
        isVoided: true,
      );
      final downPayment = samplePayment(isCollection: false);
      await pump(
        tester,
        _loaded(sampleStatement(payments: [voided, downPayment])),
      );

      await tester.ensureVisible(find.text('على 1057'));
      expect(find.text('ملغاة'), findsOneWidget);
      await tester.tap(find.text('على 1057'));
      await tester.pumpAndSettle();
      expect(find.text('إلغاء التحصيل'), findsNothing);

      await tester.ensureVisible(find.text('على 1042'));
      expect(find.text('المقدّم بيتلغي مع الفاتورة'), findsOneWidget);
      await tester.tap(find.text('على 1042'));
      await tester.pumpAndSettle();
      expect(find.text('إلغاء التحصيل'), findsNothing);
    },
  );

  for (final (typed, amount, closed, message) in [
    ('100', const Money.pounds(100), <int>[], 'اتسجلت دفعة 100 ج.م'),
    (
      '1000',
      const Money.pounds(1000),
      [1042],
      'اتسجلت دفعة 1,000 ج.م · فاتورة 1042 اتقفلت',
    ),
    (
      null,
      const Money.pounds(1300),
      [1042, 1057],
      'اتسجلت دفعة 1,300 ج.م · فاتورتين اتقفلوا',
    ),
  ]) {
    testWidgets('«تسجيل دفعة» records it and says «$message»', (tester) async {
      when(
        () => repository.addCollection(12, amount),
      ).thenAnswer((_) async => Right(closed));
      await pump(tester, _loaded());

      await tester.tap(find.text('تسجيل دفعة'));
      await tester.pumpAndSettle();
      expect(
        find.text('\u2068أحمد سعيد\u2069 · عليه 1,300 ج.م'),
        findsOneWidget,
      );

      if (typed == null) {
        await tester.tap(find.text('كل المتبقي · 1,300'));
      } else {
        await tester.enterText(find.byType(TextField), typed);
      }
      await tester.pump();
      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pumpAndSettle();

      verify(() => repository.addCollection(12, amount)).called(1);
      expect(find.text('تأكيد الدفعة'), findsNothing);
      expect(find.text(message), findsOneWidget);
      await settleSnackBar(tester);
    });
  }

  for (final locale in testLocales) {
    testWidgets('holds at 320 x 640 and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(
        tester,
        _loaded(
          sampleStatement(
            customer: sampleCustomer(
              id: 12,
              name: 'شركة النيل للنقل والتوريدات العامة',
              phone: '01012345678',
            ),
            paidOff: [_paidOff],
            payments: [_collection, samplePayment()],
          ),
        ),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      expect(find.byIcon(AppIcons.whatsapp), findsOneWidget);
      await expectMeetsGuidelines(tester);
    });
  }
}

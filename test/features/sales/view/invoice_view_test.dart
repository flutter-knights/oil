import 'dart:io';

import 'package:dartz/dartz.dart' show Right, unit;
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
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/callout_panel.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/custom_icon_button.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/void_preview.dart';
import 'package:oil/features/sales/view/invoice/invoice_pdf.dart';
import 'package:oil/features/sales/view/invoice_view.dart';
import 'package:oil/features/sales/view_model/invoice_cubit.dart';
import 'package:oil/features/sales/view_model/invoice_state.dart';
import 'package:oil/features/sales/view_model/void_sale_cubit.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:oil/features/settings/view_model/message_settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';
import 'package:oil/l10n/gen/app_localizations.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../support/export.dart';
import '../../../support/pdf.dart';
import '../../../support/pump_app.dart';
import '../../../support/sales.dart';
import '../../../support/settings.dart';
import '../../../support/hydrated_storage_stub.dart';
import '../../../support/whatsapp.dart';

class _FakeInvoiceCubit extends Cubit<InvoiceState> implements InvoiceCubit {
  _FakeInvoiceCubit(super.initialState);

  final loads = <int>[];

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  Future<void> load(int id) async => loads.add(id);

  void push(InvoiceState state) => emit(state);
}

const _channel = MethodChannel('net.nfet.printing');
const _genericError = 'حصلت مشكلة، حاول تاني';
const _whatsapp = 'واتساب';
final _loaded = InvoiceLoaded(invoice: sampleInvoice());
final _withPhone = InvoiceLoaded(
  invoice: sampleInvoice(
    customerName: 'أحمد سعيد',
    customerPhone: '01012345678',
  ),
);

const _name = '\u2068أحمد سعيد\u2069';
const _pdfName = 'فاتورة 1065 - 25-09-2026.pdf';

String _cashCaption(String shop) =>
    'أهلًا يا $_name، دي فاتورتك رقم 1065 من \u2068$shop\u2069. الإجمالي 3,090 ج.م';

String _debtCaption(String shop) => '${_cashCaption(shop)}، والباقي 2,090 ج.م';

Future<Object?> _fromPlatform(
  String method,
  Map<String, Object?> arguments,
) async {
  final reply = await TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .handlePlatformMessage(
        _channel.name,
        _channel.codec.encodeMethodCall(MethodCall(method, arguments)),
        null,
      );
  return reply == null ? null : _channel.codec.decodeEnvelope(reply);
}

Future<void> _raster(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
}

Future<void> _dismissSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 300));
}

List<String> _drawn(Uint8List pdf) =>
    pdfStreams(pdf).where((stream) => stream.contains(' Tf')).toList();

Future<Uint8List> _invoicePdf({required ShopSettings? shop}) => buildInvoicePdf(
  sampleInvoice(),
  lookupAppLocalizations(const Locale('ar')),
  shop: shop,
);

void main() {
  late List<MethodCall> calls;
  late bool shareFails;
  late FakeSettingsCubit settings;
  late MessageSettingsCubit messages;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  setUp(() {
    calls = [];
    shareFails = false;
    installHydratedStorageStub();
    settings = FakeSettingsCubit(SettingsLoaded(settings: sampleSettings()));
    addTearDown(settings.close);
    messages = MessageSettingsCubit();
    addTearDown(messages.close);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'printingInfo':
              return {'canPrint': true, 'canShare': true, 'canRaster': true};
            case 'rasterPdf':
              _fromPlatform('onPageRasterEnd', {
                'job': (call.arguments as Map)['job'],
              });
            case 'sharePdf':
              if (shareFails) throw PlatformException(code: 'share');
              return 1;
          }
          return null;
        });
  });

  List<Uint8List> rastered() => [
    for (final call in calls)
      if (call.method == 'rasterPdf')
        (call.arguments as Map)['doc'] as Uint8List,
  ];

  Map<Object?, Object?> lastCall(String method) =>
      calls.lastWhere((call) => call.method == method).arguments
          as Map<Object?, Object?>;

  _FakeInvoiceCubit cubitWith(InvoiceState state) {
    final cubit = _FakeInvoiceCubit(state);
    addTearDown(cubit.close);
    return cubit;
  }

  Future<void> pump(
    WidgetTester tester,
    _FakeInvoiceCubit cubit, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => tester.pumpWidget(
    testApp(
      MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>.value(value: settings),
          BlocProvider<MessageSettingsCubit>.value(value: messages),
          BlocProvider<InvoiceCubit>.value(value: cubit),
        ],
        child: const InvoiceView(id: 1065),
      ),
      framed: false,
      locale: locale,
      textScale: textScale,
    ),
  );

  CustomElevatedButton doneButton(WidgetTester tester) =>
      tester.widget<CustomElevatedButton>(
        find.widgetWithText(CustomElevatedButton, 'تمام'),
      );

  CustomIconButton shareIcon(WidgetTester tester) =>
      tester.widget<CustomIconButton>(
        find.ancestor(
          of: find.byTooltip('مشاركة'),
          matching: find.byType(CustomIconButton),
        ),
      );

  testWidgets('loading shows the title over a spinner, with no footer', (
    tester,
  ) async {
    await pump(tester, cubitWith(const InvoiceLoading()));

    expect(find.text('فاتورة 1065'), findsOneWidget);
    expect(find.text('معاينة PDF · A5'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(PdfPreview), findsNothing);
    expect(find.byType(FormFooter), findsNothing);
  });

  testWidgets('an error shows the localized message and retries the invoice', (
    tester,
  ) async {
    final cubit = cubitWith(const InvoiceError(failure: DatabaseFailure('x')));
    await pump(tester, cubit);

    expect(find.text('فاتورة 1065'), findsOneWidget);
    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.byType(FormFooter), findsNothing);

    await tester.tap(find.text('حاول تاني'));
    expect(cubit.loads, [1065]);
  });

  testWidgets(
    'the invoice previews on A5 once, with «واتساب» then «تمام», and «مشاركة» then «إلغاء الفاتورة» in the app bar',
    (tester) async {
      final cubit = cubitWith(const InvoiceLoading());
      await pump(tester, cubit);
      expect(calls, isEmpty);

      cubit.push(_loaded);
      await _raster(tester);

      final preview = tester.widget<PdfPreview>(find.byType(PdfPreview));
      expect(preview.useActions, isFalse);
      expect(preview.initialPageFormat, PdfPageFormat.a5);
      expect(
        preview.scrollViewDecoration,
        BoxDecoration(color: lightColorScheme.surface),
      );
      expect(rastered(), hasLength(1));
      expect(String.fromCharCodes(rastered().single.take(5)), '%PDF-');

      final footer = tester.widget<FormFooter>(find.byType(FormFooter));
      expect(footer.primaryLabel, _whatsapp);
      expect(footer.primaryIcon, AppIcons.whatsapp);
      expect(footer.primaryTone, AppTone.success);
      expect(footer.secondaryLabel, 'تمام');
      expect(footer.secondaryIcon, AppIcons.success);
      expect(find.text('طباعة'), findsNothing);
      expect(
        [
          for (final button in tester.widgetList<CustomIconButton>(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.byType(CustomIconButton),
            ),
          ))
            button.tooltip,
        ],
        ['مشاركة', 'إلغاء الفاتورة'],
      );
      final trash = tester.widget<CustomIconButton>(
        find.ancestor(
          of: find.byTooltip('إلغاء الفاتورة'),
          matching: find.byType(CustomIconButton),
        ),
      );
      expect(trash.style, CustomIconButtonStyle.soft);
      expect(trash.tone, AppTone.danger);
    },
  );

  testWidgets(
    '«إلغاء الفاتورة» confirms, voids, says «اتلغت الفاتورة» and goes back',
    (tester) async {
      final repository = MockSalesRepository();
      when(
        () => repository.voidPreview(1065),
      ).thenAnswer((_) async => Right(VoidPreview(hasCollections: false)));
      when(
        () => repository.voidSale(1065),
      ).thenAnswer((_) async => const Right(unit));
      await sl.reset();
      sl.registerFactory(() => VoidSaleCubit(repository: repository));
      addTearDown(sl.reset);
      final cubit = cubitWith(_loaded);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Text('المبيعات'),
          ),
          GoRoute(
            path: AppRoutes.invoicePath,
            builder: (context, state) => MultiBlocProvider(
              providers: [
                BlocProvider<SettingsCubit>.value(value: settings),
                BlocProvider<MessageSettingsCubit>.value(value: messages),
                BlocProvider<InvoiceCubit>.value(value: cubit),
              ],
              child: const InvoiceView(id: 1065),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(testRouterApp(router));
      Future<void> frames() async {
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      router.push(AppRoutes.invoicePath, extra: 1065);
      await tester.pump();
      await frames();

      await tester.tap(find.byTooltip('إلغاء الفاتورة'));
      await frames();
      await tester.tap(find.text('ألغِ الفاتورة'));
      await frames();

      verify(() => repository.voidSale(1065)).called(1);
      expect(find.byType(InvoiceView), findsNothing);
      expect(find.text('المبيعات'), findsOneWidget);
      expect(find.text('اتلغت الفاتورة'), findsOneWidget);
    },
  );

  testWidgets(
    'the void sheet cannot be dragged closed; closing it leaves 08 as is',
    (tester) async {
      final repository = MockSalesRepository();
      when(() => repository.voidPreview(1065)).thenAnswer(
        (_) async => const Right(VoidPreview(hasCollections: false)),
      );
      await sl.reset();
      sl.registerFactory(() => VoidSaleCubit(repository: repository));
      addTearDown(sl.reset);
      final cubit = cubitWith(_loaded);
      await pump(tester, cubit);
      await _raster(tester);

      await tester.tap(find.byTooltip('إلغاء الفاتورة'));
      await _raster(tester);
      expect(
        tester.widget<BottomSheet>(find.byType(BottomSheet)).enableDrag,
        isFalse,
      );

      await tester.binding.handlePopRoute();
      await _raster(tester);
      expect(find.text('ألغِ الفاتورة'), findsNothing);
      expect(cubit.loads, isEmpty);
      expect(find.byType(FormFooter), findsOneWidget);
    },
  );

  testWidgets('a voided invoice is marked «ملغاة» and offers no void or send', (
    tester,
  ) async {
    await pump(
      tester,
      cubitWith(InvoiceLoaded(invoice: sampleInvoice(isVoided: true))),
    );
    await _raster(tester);

    expect(find.byType(CalloutPanel), findsOneWidget);
    expect(find.text('ملغاة'), findsOneWidget);
    expect(find.byTooltip('إلغاء الفاتورة'), findsNothing);
    expect(find.byTooltip('مشاركة'), findsNothing);
    expect(find.byType(FormFooter), findsNothing);
  });

  testWidgets('«تمام» leaves the invoice for the screen under it', (
    tester,
  ) async {
    final cubit = cubitWith(_loaded);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('المبيعات')),
        GoRoute(
          path: AppRoutes.invoicePath,
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider<SettingsCubit>.value(value: settings),
              BlocProvider<MessageSettingsCubit>.value(value: messages),
              BlocProvider<InvoiceCubit>.value(value: cubit),
            ],
            child: const InvoiceView(id: 1065),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router));
    router.push(AppRoutes.invoicePath, extra: 1065);
    await _raster(tester);

    await tester.tap(find.text('تمام'));
    await _raster(tester);

    expect(find.byType(InvoiceView), findsNothing);
    expect(find.text('المبيعات'), findsOneWidget);
  });

  testWidgets('a screen reader hears the invoice, its customer and its total', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, cubitWith(_loaded));
    await _raster(tester);

    expect(
      find.bySemanticsLabel(
        RegExp('فاتورة 1065 · \u2068محمد فتحي\u2069 · 3,090 جنيه'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('an invoice opened while settings load prints the app title', (
    tester,
  ) async {
    settings.push(const SettingsLoading());
    await pump(tester, cubitWith(_loaded));
    await _raster(tester);

    expect(_drawn(rastered().single), _drawn(await _invoicePdf(shop: null)));
  });

  testWidgets('the invoice is always Arabic, whatever the app language', (
    tester,
  ) async {
    await pump(tester, cubitWith(_loaded), locale: AppLocales.english);
    await _raster(tester);

    expect(
      _drawn(rastered().single),
      _drawn(await _invoicePdf(shop: sampleSettings())),
    );
  });

  testWidgets(
    'another language or text size keeps the one PDF, and «مشاركة» hands over its bytes',
    (tester) async {
      final cubit = cubitWith(_loaded);
      await pump(tester, cubit);
      await _raster(tester);
      final pdf = rastered().single;

      await pump(tester, cubit, locale: AppLocales.english);
      await _raster(tester);
      expect(find.text('فاتورة 1065'), findsNothing);
      expect(rastered(), hasLength(1));

      await pump(tester, cubit, locale: AppLocales.english, textScale: 1.3);
      await _raster(tester);
      expect(rastered(), everyElement(pdf));

      await tester.tap(find.byIcon(AppIcons.share));
      await tester.pump();
      expect(lastCall('sharePdf')['doc'], pdf);
    },
  );

  testWidgets('«مشاركة» shares the invoice named with its number and date', (
    tester,
  ) async {
    await pump(tester, cubitWith(_loaded));
    await _raster(tester);

    await tester.tap(find.byTooltip('مشاركة'));
    await tester.pump();

    expect(lastCall('sharePdf'), containsPair('name', _pdfName));
    expect(lastCall('sharePdf')['doc'], rastered().single);
    expect(find.text(_genericError), findsNothing);
  });

  testWidgets('a share the platform refuses shows the error', (tester) async {
    shareFails = true;
    await pump(tester, cubitWith(_loaded));
    await _raster(tester);

    await tester.tap(find.byTooltip('مشاركة'));
    await tester.pump();

    expect(find.text(_genericError), findsOneWidget);
    await _dismissSnackBar(tester);
  });

  testWidgets(
    'a آجل invoice whose customer has a phone sends the PDF with its آجل caption',
    (tester) async {
      mockShare();
      final sends = mockWhatsapp();
      await pump(tester, cubitWith(_withPhone));
      await _raster(tester);
      final pdf = rastered().single;

      await tester.tap(find.text(_whatsapp));
      await settleShare(tester, sends);

      expect(sends, hasLength(1));
      expect(sends.single.method, 'sendFile');
      final args = sends.single.arguments as Map;
      expect(args['path'], endsWith('/whatsapp/$_pdfName'));
      expect(args['phone'], '201012345678');
      expect(args['text'], _debtCaption('زيوت التحرير'));
      expect(File(args['path'] as String).readAsBytesSync(), pdf);
    },
  );

  testWidgets('a cash invoice with a phone sends the cash caption', (
    tester,
  ) async {
    mockShare();
    final sends = mockWhatsapp();
    await pump(
      tester,
      cubitWith(
        InvoiceLoaded(
          invoice: sampleInvoice(
            customerName: 'أحمد سعيد',
            isDebt: false,
            plate: null,
            paid: Money.zero,
            customerPhone: '01012345678',
          ),
        ),
      ),
    );
    await _raster(tester);

    await tester.tap(find.text(_whatsapp));
    await settleShare(tester, sends);

    expect(
      (sends.single.arguments as Map)['text'],
      _cashCaption('زيوت التحرير'),
    );
  });

  testWidgets(
    'the owner\'s switches and line shape the balance line of the caption',
    (tester) async {
      mockShare();
      final sends = mockWhatsapp();
      final owing = InvoiceLoaded(
        invoice: sampleInvoice(
          customerName: 'أحمد سعيد',
          isDebt: false,
          plate: null,
          paid: Money.zero,
          customerPhone: '01012345678',
          owed: const Money.pounds(1250),
        ),
      );
      messages.lineSaved('حسابك معانا: {owed} جنيه');
      await pump(tester, cubitWith(owing));
      await _raster(tester);

      await tester.tap(find.text(_whatsapp));
      await settleShare(tester, sends);

      expect(
        (sends.single.arguments as Map)['text'],
        '${_cashCaption('زيوت التحرير')}\n*حسابك معانا: 1,250 جنيه*',
      );
    },
  );

  testWidgets('a switched-off line leaves the caption at the totals', (
    tester,
  ) async {
    mockShare();
    final sends = mockWhatsapp();
    final owing = InvoiceLoaded(
      invoice: sampleInvoice(
        customerName: 'أحمد سعيد',
        isDebt: false,
        plate: null,
        paid: Money.zero,
        customerPhone: '01012345678',
        owed: const Money.pounds(1250),
      ),
    );
    messages.cashChanged(false);
    await pump(tester, cubitWith(owing));
    await _raster(tester);

    await tester.tap(find.text(_whatsapp));
    await settleShare(tester, sends);

    expect(
      (sends.single.arguments as Map)['text'],
      _cashCaption('زيوت التحرير'),
    );
  });

  testWidgets(
    'a customer without a phone still shows «واتساب» and sends no jid',
    (tester) async {
      mockShare();
      final sends = mockWhatsapp();
      await pump(tester, cubitWith(_loaded));
      await _raster(tester);

      expect(find.text(_whatsapp), findsOneWidget);

      await tester.tap(find.text(_whatsapp));
      await settleShare(tester, sends);

      expect((sends.single.arguments as Map)['phone'], isNull);
    },
  );

  testWidgets(
    'while sending «واتساب» spins and «مشاركة» and «تمام» are disabled, then all return',
    (tester) async {
      mockShare();
      final sends = mockWhatsapp();
      await pump(tester, cubitWith(_withPhone));
      await _raster(tester);

      await tester.tap(find.text(_whatsapp));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(FormFooter),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(doneButton(tester).onPressed, isNull);
      expect(shareIcon(tester).onTap, isNull);

      await settleShare(tester, sends);
      await tester.pump();

      expect(find.text(_whatsapp), findsOneWidget);
      expect(doneButton(tester).onPressed, isNotNull);
      expect(shareIcon(tester).onTap, isNotNull);
    },
  );

  testWidgets('a false reply shares the same file and caption', (tester) async {
    final shares = mockShare();
    mockWhatsapp(reply: false);
    await pump(tester, cubitWith(_withPhone));
    await _raster(tester);

    await tester.tap(find.text(_whatsapp));
    await settleShare(tester, shares);

    expect(shares, hasLength(1));
    final paths = shares.single.arguments['paths'] as List;
    expect(paths.single, endsWith('/whatsapp/$_pdfName'));
    expect(shares.single.arguments['mimeTypes'], ['application/pdf']);
    expect(shares.single.arguments['text'], _debtCaption('زيوت التحرير'));
  });

  testWidgets(
    'a PDF that fails to build keeps «واتساب»; a tap shows the error and calls no channel',
    (tester) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.allMessagesHandler = (channel, handler, message) =>
          channel == 'flutter/assets' ? null : handler?.call(message);
      addTearDown(() => messenger.allMessagesHandler = null);
      mockShare();
      final sends = mockWhatsapp();
      await pump(tester, cubitWith(_withPhone));
      await _raster(tester);

      expect(tester.takeException(), isNotNull);
      expect(find.text(_genericError), findsOneWidget);
      expect(find.text(_whatsapp), findsOneWidget);
      expect(rastered(), isEmpty);

      await tester.tap(find.text(_whatsapp));
      await drainAsync(tester);

      expect(find.text(_genericError), findsNWidgets(2));
      expect(sends, isEmpty);
      await _dismissSnackBar(tester);
    },
  );

  testWidgets(
    'in English the button reads «WhatsApp» and the caption stays Arabic',
    (tester) async {
      mockShare();
      final sends = mockWhatsapp();
      await pump(tester, cubitWith(_withPhone), locale: AppLocales.english);
      await _raster(tester);

      expect(find.text('WhatsApp'), findsOneWidget);

      await tester.tap(find.text('WhatsApp'));
      await settleShare(tester, sends);

      expect(
        (sends.single.arguments as Map)['text'],
        _debtCaption('زيوت التحرير'),
      );
    },
  );

  testWidgets('an invoice opened while settings load sends the app title', (
    tester,
  ) async {
    settings.push(const SettingsLoading());
    mockShare();
    final sends = mockWhatsapp();
    await pump(tester, cubitWith(_withPhone));
    await _raster(tester);

    await tester.tap(find.text(_whatsapp));
    await settleShare(tester, sends);

    expect(
      (sends.single.arguments as Map)['text'],
      _debtCaption('محل الجنزوري للزيوت'),
    );
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(tester, cubitWith(_withPhone), locale: locale, textScale: 1.3);
      await _raster(tester);

      expect(find.byType(FormFooter), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(find.byIcon(AppIcons.whatsapp), findsOneWidget);
      await expectMeetsGuidelines(tester);
    });
  }
}

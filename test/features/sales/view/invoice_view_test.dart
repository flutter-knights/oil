import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/view/invoice/invoice_pdf.dart';
import 'package:oil/features/sales/view/invoice_view.dart';
import 'package:oil/features/sales/view_model/invoice_cubit.dart';
import 'package:oil/features/sales/view_model/invoice_state.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';
import 'package:oil/l10n/gen/app_localizations.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../support/pdf.dart';
import '../../../support/pump_app.dart';
import '../../../support/sales.dart';
import '../../../support/settings.dart';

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
const _launcher = MethodChannel('plugins.flutter.io/url_launcher');
const _genericError = 'حصلت مشكلة، حاول تاني';
final _loaded = InvoiceLoaded(invoice: sampleInvoice());
const _whatsapp = 'واتساب';
final _withPhone = InvoiceLoaded(
  invoice: sampleInvoice(customerPhone: '01012345678'),
);

String _debtMessage(String shop) =>
    '$shop\n'
    'فاتورة 1065\n'
    'الإجمالي: 3,090 ج.م\n'
    'المدفوع: 1,000 ج.م\n'
    'الباقي آجل: 2,090 ج.م\n'
    'شكرًا لتعاملك معانا';

Uri _chat(MethodCall launch) =>
    Uri.parse((launch.arguments as Map)['url'] as String);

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
  late List<MethodCall> launches;
  late bool shareFails;
  late FakeSettingsCubit settings;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  setUp(() {
    calls = [];
    launches = [];
    shareFails = false;
    settings = FakeSettingsCubit(SettingsLoaded(settings: sampleSettings()));
    addTearDown(settings.close);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_launcher, (call) async {
          launches.add(call);
          return true;
        });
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
            case 'printPdf':
              return 1;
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
          BlocProvider<InvoiceCubit>.value(value: cubit),
        ],
        child: const InvoiceView(id: 1065),
      ),
      framed: false,
      locale: locale,
      textScale: textScale,
    ),
  );

  Future<Object?> completePrint(
    WidgetTester tester,
    Map<String, Object?> outcome,
  ) async {
    final job = lastCall('printPdf')['job'];
    final printed = await _fromPlatform('onLayout', {
      'job': job,
      'width': PdfPageFormat.a5.width,
      'height': PdfPageFormat.a5.height,
      'marginLeft': 0.0,
      'marginTop': 0.0,
      'marginRight': 0.0,
      'marginBottom': 0.0,
    });
    await _fromPlatform('onCompleted', {'job': job, ...outcome});
    await tester.pump();
    return printed;
  }

  testWidgets('loading shows the title over a spinner, with no footer', (
    tester,
  ) async {
    await pump(tester, cubitWith(const InvoiceLoading()));

    expect(find.text('فاتورة 1065'), findsOneWidget);
    expect(find.text('معاينة PDF · A5'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(PdfPreview), findsNothing);
    expect(find.byType(FormFooter), findsNothing);
    expect(find.byTooltip(_whatsapp), findsNothing);
  });

  testWidgets('an error shows the localized message and retries the invoice', (
    tester,
  ) async {
    final cubit = cubitWith(const InvoiceError(failure: DatabaseFailure('x')));
    await pump(tester, cubit);

    expect(find.text('فاتورة 1065'), findsOneWidget);
    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.byType(FormFooter), findsNothing);
    expect(find.byTooltip(_whatsapp), findsNothing);

    await tester.tap(find.text('حاول تاني'));
    expect(cubit.loads, [1065]);
  });

  testWidgets(
    'the invoice, once it arrives, previews on A5 once with print and share',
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
      expect(find.text('طباعة'), findsOneWidget);
      expect(find.text('مشاركة'), findsOneWidget);
      expect(find.byTooltip(_whatsapp), findsNothing);
    },
  );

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
    'a PDF that fails to build shows the error and keeps «واتساب», and a retry rebuilds it',
    (tester) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.allMessagesHandler = (channel, handler, message) =>
          channel == 'flutter/assets' ? null : handler?.call(message);
      addTearDown(() => messenger.allMessagesHandler = null);
      final cubit = cubitWith(_withPhone);
      await pump(tester, cubit);
      await _raster(tester);

      expect(tester.takeException(), isNotNull);
      expect(find.text(_genericError), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(_genericError)), findsOneWidget);
      expect(find.byTooltip(_whatsapp), findsOneWidget);
      expect(rastered(), isEmpty);

      messenger.allMessagesHandler = null;
      await tester.tap(find.text('حاول تاني'));
      expect(cubit.loads, [1065]);
      cubit.push(const InvoiceLoading());
      await tester.pump();
      cubit.push(_withPhone);
      await _raster(tester);

      expect(find.text(_genericError), findsNothing);
      expect(rastered(), hasLength(1));
    },
  );

  testWidgets(
    'another language or text size keeps the one PDF, and print and share hand over its bytes',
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

      await tester.tap(find.byIcon(AppIcons.print));
      await tester.pump();
      expect(await completePrint(tester, {'completed': true}), pdf);

      await tester.tap(find.byIcon(AppIcons.share));
      await tester.pump();
      expect(lastCall('sharePdf')['doc'], pdf);
    },
  );

  testWidgets(
    '«طباعة» sends the invoice on A5, and a cancelled print says nothing',
    (tester) async {
      await pump(tester, cubitWith(_loaded));
      await _raster(tester);

      await tester.tap(find.text('طباعة'));
      await tester.pump();

      expect(
        lastCall('printPdf'),
        allOf(
          containsPair('name', 'فاتورة 1065'),
          containsPair('width', PdfPageFormat.a5.width),
          containsPair('height', PdfPageFormat.a5.height),
        ),
      );
      await completePrint(tester, {'completed': false});
      expect(find.text(_genericError), findsNothing);
    },
  );

  testWidgets('a print the platform fails shows the error', (tester) async {
    await pump(tester, cubitWith(_loaded));
    await _raster(tester);

    await tester.tap(find.text('طباعة'));
    await tester.pump();
    await completePrint(tester, {
      'completed': false,
      'error': 'Printer offline',
    });

    expect(find.text(_genericError), findsOneWidget);
    await _dismissSnackBar(tester);
  });

  testWidgets('«مشاركة» shares the invoice as a named PDF', (tester) async {
    await pump(tester, cubitWith(_loaded));
    await _raster(tester);

    await tester.tap(find.text('مشاركة'));
    await tester.pump();

    expect(lastCall('sharePdf'), containsPair('name', 'invoice-1065.pdf'));
    expect(lastCall('sharePdf')['doc'], rastered().single);
    expect(find.text(_genericError), findsNothing);
  });

  testWidgets('a share the platform refuses shows the error', (tester) async {
    shareFails = true;
    await pump(tester, cubitWith(_loaded));
    await _raster(tester);

    await tester.tap(find.text('مشاركة'));
    await tester.pump();

    expect(find.text(_genericError), findsOneWidget);
    await _dismissSnackBar(tester);
  });

  testWidgets(
    'a آجل invoice whose customer has a phone sends its figures on WhatsApp',
    (tester) async {
      await pump(tester, cubitWith(_withPhone));
      await _raster(tester);

      await tester.tap(find.byTooltip(_whatsapp));
      await tester.pump();

      final chat = _chat(launches.single);
      expect((chat.host, chat.path), ('wa.me', '/201012345678'));
      expect(chat.queryParameters['text'], _debtMessage('زيوت التحرير'));
    },
  );

  testWidgets('a cash invoice with a phone sends its total alone', (
    tester,
  ) async {
    await pump(
      tester,
      cubitWith(
        InvoiceLoaded(
          invoice: sampleInvoice(
            isDebt: false,
            plate: null,
            paid: Money.zero,
            customerPhone: '01012345678',
          ),
        ),
      ),
    );
    await _raster(tester);

    await tester.tap(find.byTooltip(_whatsapp));
    await tester.pump();

    expect(
      _chat(launches.single).queryParameters['text'],
      'زيوت التحرير\n'
      'فاتورة 1065\n'
      'الإجمالي: 3,090 ج.م\n'
      'شكرًا لتعاملك معانا',
    );
  });

  testWidgets(
    'in English the button reads «WhatsApp» and the message stays Arabic',
    (tester) async {
      await pump(tester, cubitWith(_withPhone), locale: AppLocales.english);
      await _raster(tester);

      await tester.tap(find.byTooltip('WhatsApp'));
      await tester.pump();

      expect(
        _chat(launches.single).queryParameters['text'],
        _debtMessage('زيوت التحرير'),
      );
    },
  );

  testWidgets('an invoice opened while settings load sends the app title', (
    tester,
  ) async {
    settings.push(const SettingsLoading());
    await pump(tester, cubitWith(_withPhone));
    await _raster(tester);

    await tester.tap(find.byTooltip(_whatsapp));
    await tester.pump();

    expect(
      _chat(launches.single).queryParameters['text'],
      _debtMessage('محل الجنزوري للزيوت'),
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
      expect(find.byIcon(AppIcons.message), findsOneWidget);
      await expectMeetsGuidelines(tester);
    });
  }
}

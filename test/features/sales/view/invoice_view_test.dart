import 'dart:io';

import 'package:dartz/dartz.dart' show Right, unit;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/callout_panel.dart';
import 'package:oil/core/widgets/contact_phone_button.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/custom_icon_button.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/model/void_preview.dart';
import 'package:oil/features/sales/view/invoice/invoice_pdf.dart';
import 'package:oil/features/sales/view/invoice_view.dart';
import 'package:oil/features/sales/view_model/invoice_cubit.dart';
import 'package:oil/features/sales/view_model/invoice_state.dart';
import 'package:oil/features/sales/view_model/reminder_cubit.dart';
import 'package:oil/features/sales/view_model/void_sale_cubit.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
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
import '../../../support/whatsapp.dart';

class _FakeInvoiceCubit extends Cubit<InvoiceState> implements InvoiceCubit {
  _FakeInvoiceCubit(super.initialState);

  final loads = <int>[];
  final refreshes = <int>[];
  InvoiceState? reloaded;

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  Future<void> load(int id) async => loads.add(id);

  @override
  Future<void> refresh(int id) async {
    refreshes.add(id);
    final next = reloaded;
    if (next != null) emit(next);
  }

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

final _owing = InvoiceLoaded(
  invoice: sampleInvoice(
    customerName: 'أحمد سعيد',
    customerPhone: '01012345678',
    owed: const Money.pounds(5000),
  ),
);

const _withBalance = 'الفاتورة ومعاها إجمالي حسابه (5,000 ج.م)';
const _invoiceOnly = 'الفاتورة بس';

InvoiceLoaded _oil({
  DateTime? remindOn,
  DateTime? sentAt,
  bool isVoided = false,
  String? phone,
  bool isDebt = false,
}) => InvoiceLoaded(
  invoice: sampleInvoice(
    customerName: 'أحمد سعيد',
    customerPhone: phone,
    isDebt: isDebt,
    plate: isDebt ? 'ن ص ق 7310' : null,
    paid: isDebt ? const Money.pounds(1000) : Money.zero,
    lines: [
      sampleInvoiceLine(
        name: 'Castrol Magnatec 10W-40',
        brand: 'Castrol',
        grade: '10W-40',
      ),
    ],
    remindOn: remindOn,
    sentAt: sentAt,
    isVoided: isVoided,
  ),
);

InvoiceLoaded _engineAndGear({
  Map<OilKind, ReminderDates>? reminders,
  String? phone,
}) => InvoiceLoaded(
  invoice: sampleInvoice(
    customerName: 'أحمد سعيد',
    customerPhone: phone,
    isDebt: false,
    plate: null,
    paid: Money.zero,
    lines: [
      sampleInvoiceLine(
        name: 'Castrol Magnatec 10W-40',
        brand: 'Castrol',
        grade: '10W-40',
      ),
      sampleInvoiceLine(
        productId: 2,
        name: 'Mobil Gear 80W-90',
        brand: 'Mobil',
        grade: '80W-90',
        sizeMl: 1000,
        qty: 2,
      ),
    ],
    reminders: reminders,
  ),
);

DateTime _daysFromNow(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + days);
}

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

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  setUp(() {
    calls = [];
    shareFails = false;
    settings = FakeSettingsCubit(SettingsLoaded(settings: sampleSettings()));
    addTearDown(settings.close);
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

  group('the reminder row', () {
    const none = 'من غير تذكير';
    const add = 'ضيف تذكير';
    const edit = 'تعديل';
    const sent = 'اتبعت';
    final due = DateTime(2027, 1, 25);
    const title = 'معاد التغيير الجاي';
    const gearTitle = 'معاد تغيير الفتيس الجاي';
    const dueDay = 'يوم 25 يناير 2027 تقريبًا';

    late MockSalesRepository repository;

    setUpAll(() {
      registerFallbackValue(OilKind.engine);
      registerFallbackValue(sampleReminderDraft());
    });

    setUp(() async {
      repository = MockSalesRepository();
      stubReminderWrites(repository);
      await sl.reset();
      sl.registerFactory(() => ReminderCubit(repository: repository));
    });

    tearDown(() => sl.reset());

    Finder rowButton(String label) =>
        find.widgetWithText(CustomElevatedButton, label);

    testWidgets('an invoice that is not an oil change has none', (
      tester,
    ) async {
      final small = InvoiceLoaded(
        invoice: sampleInvoice(
          lines: [sampleInvoiceLine(sizeMl: 1000, qty: 1)],
        ),
      );
      await pump(tester, cubitWith(small));
      await _raster(tester);

      expect(find.text(none), findsNothing);
      expect(find.text(add), findsNothing);
      expect(find.text(edit), findsNothing);
      expect(find.textContaining('معاد التغيير'), findsNothing);
    });

    testWidgets('a voided oil change has none', (tester) async {
      await pump(tester, cubitWith(_oil(remindOn: due, isVoided: true)));
      await _raster(tester);

      expect(find.text(none), findsNothing);
      expect(find.text(edit), findsNothing);
      expect(find.textContaining('معاد التغيير'), findsNothing);
    });

    testWidgets('an oil change with none offers «ضيف تذكير»', (tester) async {
      await pump(tester, cubitWith(_oil()));
      await _raster(tester);

      expect(find.text(title), findsOneWidget);
      expect(find.text(none), findsOneWidget);
      expect(rowButton(add), findsOneWidget);
      expect(find.text(edit), findsNothing);
      expect(find.text(sent), findsNothing);
    });

    testWidgets('a reminder shows its day and offers «تعديل»', (tester) async {
      await pump(tester, cubitWith(_oil(remindOn: due)));
      await _raster(tester);

      expect(find.text(title), findsOneWidget);
      expect(find.text(dueDay), findsOneWidget);
      expect(rowButton(edit), findsOneWidget);
      expect(find.text(none), findsNothing);
      expect(find.text(sent), findsNothing);
    });

    testWidgets(
      'an invoice with engine and gear lines draws two reminder rows, engine first',
      (tester) async {
        await pump(
          tester,
          cubitWith(
            _engineAndGear(
              reminders: {OilKind.engine: (remindOn: due, sentAt: null)},
            ),
          ),
        );
        await _raster(tester);

        expect(find.byType(AppListTile), findsNWidgets(2));
        expect(find.text(title), findsOneWidget);
        expect(find.text(gearTitle), findsOneWidget);
        expect(
          tester.getTopLeft(find.text(title)).dy,
          lessThan(tester.getTopLeft(find.text(gearTitle)).dy),
        );
        expect(find.text(dueDay), findsOneWidget);
        expect(find.text(none), findsOneWidget);
        expect(rowButton(edit), findsOneWidget);
        expect(rowButton(add), findsOneWidget);
      },
    );

    testWidgets(
      'a gearbox row with none reads «معاد تغيير الفتيس الجاي» over «من غير تذكير»',
      (tester) async {
        await pump(tester, cubitWith(_engineAndGear()));
        await _raster(tester);

        final tile = find.ancestor(
          of: find.text(gearTitle),
          matching: find.byType(AppListTile),
        );
        expect(
          find.descendant(of: tile, matching: find.text(none)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: tile, matching: find.text(add)),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.text(gearTitle)).dy,
          lessThan(
            tester
                .getTopLeft(
                  find.descendant(of: tile, matching: find.text(none)),
                )
                .dy,
          ),
        );
      },
    );

    testWidgets('the gearbox «ضيف تذكير» opens «تذكير تغيير زيت الفتيس»', (
      tester,
    ) async {
      await pump(
        tester,
        cubitWith(
          _engineAndGear(
            reminders: {OilKind.engine: (remindOn: due, sentAt: null)},
          ),
        ),
      );
      await _raster(tester);

      await tester.tap(rowButton(add));
      await _raster(tester);

      expect(find.text('تذكير تغيير زيت الفتيس'), findsOneWidget);
      expect(find.text('تذكير تغيير الزيت'), findsNothing);
      expect(find.text('فكّرني بتغيير زيت الفتيس'), findsOneWidget);
    });

    testWidgets('a sent reminder wears a neutral «اتبعت» badge', (
      tester,
    ) async {
      await pump(
        tester,
        cubitWith(_oil(remindOn: due, sentAt: DateTime(2026, 12, 20))),
      );
      await _raster(tester);

      expect(find.text(dueDay), findsOneWidget);
      expect(
        tester.widget<CustomBadge>(find.widgetWithText(CustomBadge, sent)).tone,
        AppTone.neutral,
      );
      expect(rowButton(edit), findsOneWidget);
    });

    testWidgets('the row sits above the footer, below the preview', (
      tester,
    ) async {
      await pump(tester, cubitWith(_oil(remindOn: due)));
      await _raster(tester);

      final row = tester.getRect(find.text(dueDay));
      expect(
        row.bottom,
        lessThan(tester.getTopLeft(find.byType(FormFooter)).dy),
      );
      expect(row.top, greaterThan(tester.getRect(find.byType(PdfPreview)).top));
    });

    testWidgets('«تعديل» opens the sheet on the stored date', (tester) async {
      await pump(tester, cubitWith(_oil(remindOn: due)));
      await _raster(tester);

      await tester.tap(rowButton(edit));
      await _raster(tester);

      expect(find.text('تذكير تغيير الزيت'), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '4 شهور'))
            .selected,
        isTrue,
      );
    });

    testWidgets('a save reloads 08, which then shows the new date', (
      tester,
    ) async {
      final cubit = cubitWith(_oil(remindOn: due))
        ..reloaded = _oil(remindOn: DateTime(2026, 12, 25));
      await pump(tester, cubit);
      await _raster(tester);

      await tester.tap(rowButton(edit));
      await _raster(tester);
      await tester.tap(find.text('3 شهور'));
      await tester.pump();
      await tester.tap(find.text('حفظ'));
      await _raster(tester);

      verify(
        () => repository.setReminder(
          1065,
          OilKind.engine,
          DateTime(2026, 12, 25),
          phone: any(named: 'phone'),
        ),
      ).called(1);
      expect(cubit.loads, isEmpty);
      expect(cubit.refreshes, [1065]);
      expect(find.text('تذكير تغيير الزيت'), findsNothing);
      expect(find.text('يوم 25 ديسمبر تقريبًا'), findsOneWidget);
    });

    testWidgets('«ضيف تذكير» opens the sheet on, at the grade’s months', (
      tester,
    ) async {
      final cubit = cubitWith(_oil())..reloaded = _oil(remindOn: due);
      await pump(tester, cubit);
      await _raster(tester);

      await tester.tap(rowButton(add));
      await _raster(tester);

      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '4 شهور'))
            .selected,
        isTrue,
      );

      await tester.tap(find.text('حفظ'));
      await _raster(tester);

      verify(
        () => repository.setReminder(
          1065,
          OilKind.engine,
          due,
          phone: any(named: 'phone'),
        ),
      ).called(1);
      expect(cubit.loads, isEmpty);
      expect(cubit.refreshes, [1065]);
      expect(find.text(dueDay), findsOneWidget);
    });

    testWidgets('closing the sheet unsaved leaves 08 as it was', (
      tester,
    ) async {
      final cubit = cubitWith(_oil(remindOn: due));
      await pump(tester, cubit);
      await _raster(tester);

      await tester.tap(rowButton(edit));
      await _raster(tester);
      await tester.binding.handlePopRoute();
      await _raster(tester);

      expect(cubit.loads, isEmpty);
      expect(cubit.refreshes, isEmpty);
      verifyNever(
        () => repository.setReminder(
          any(),
          any(),
          any(),
          phone: any(named: 'phone'),
        ),
      );
      expect(find.text(dueDay), findsOneWidget);
    });

    testWidgets('a customer with no phone is asked for one in the sheet', (
      tester,
    ) async {
      await pump(tester, cubitWith(_oil(remindOn: due)));
      await _raster(tester);

      await tester.tap(rowButton(edit));
      await _raster(tester);

      expect(find.byType(ContactPhoneButton), findsOneWidget);
    });

    testWidgets('a customer with a phone is not', (tester) async {
      await pump(tester, cubitWith(_oil(remindOn: due, phone: '01012345678')));
      await _raster(tester);

      await tester.tap(rowButton(edit));
      await _raster(tester);

      expect(find.byType(ContactPhoneButton), findsNothing);
    });

    group('the WhatsApp caption', () {
      Future<String> caption(WidgetTester tester, InvoiceLoaded loaded) async {
        mockShare();
        final sends = mockWhatsapp();
        await pump(tester, cubitWith(loaded));
        await _raster(tester);
        await tester.tap(find.text(_whatsapp));
        await settleShare(tester, sends);
        return (sends.single.arguments as Map)['text'] as String;
      }

      testWidgets('names a reminder today or later', (tester) async {
        final ahead = _daysFromNow(20);
        final text = await caption(
          tester,
          _oil(remindOn: ahead, phone: '01012345678'),
        );

        expect(
          text,
          '${_cashCaption('زيوت التحرير')}\n'
          'معاد تغيير الزيت الجاي يوم ${AppFormat.dayMonthFrom(ahead, 'ar', from: DateTime.now())} تقريبًا، نشوفك بالسلامة',
        );
      });

      testWidgets('names one due today', (tester) async {
        final text = await caption(
          tester,
          _oil(remindOn: _daysFromNow(0), phone: '01012345678'),
        );

        expect(text, contains('معاد تغيير الزيت الجاي يوم'));
      });

      testWidgets('leaves a past date out', (tester) async {
        final text = await caption(
          tester,
          _oil(remindOn: _daysFromNow(-1), phone: '01012345678'),
        );

        expect(text, _cashCaption('زيوت التحرير'));
      });

      testWidgets('adds a gearbox line after the engine line', (tester) async {
        final engine = _daysFromNow(20);
        final gear = _daysFromNow(90);
        final text = await caption(
          tester,
          _engineAndGear(
            phone: '01012345678',
            reminders: {
              OilKind.engine: (remindOn: engine, sentAt: null),
              OilKind.gearbox: (remindOn: gear, sentAt: null),
            },
          ),
        );

        expect(
          text,
          '${_cashCaption('زيوت التحرير')}\n'
          'معاد تغيير الزيت الجاي يوم ${AppFormat.dayMonthFrom(engine, 'ar', from: DateTime.now())} تقريبًا، نشوفك بالسلامة\n'
          'معاد تغيير زيت الفتيس الجاي يوم ${AppFormat.dayMonthFrom(gear, 'ar', from: DateTime.now())} تقريبًا',
        );
      });

      testWidgets('leaves it out when there is no reminder', (tester) async {
        final text = await caption(tester, _oil(phone: '01012345678'));

        expect(text, _cashCaption('زيوت التحرير'));
      });
    });

    for (final locale in testLocales) {
      testWidgets(
        'holds at 320 wide and 1.3x text with a sent reminder, ${locale.languageCode}',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pump(
            tester,
            cubitWith(_oil(remindOn: due, sentAt: DateTime(2026, 12, 20))),
            locale: locale,
            textScale: 1.3,
          );
          await _raster(tester);

          expect(tester.takeException(), isNull);
          expect(find.byType(CustomBadge), findsOneWidget);
          await expectMeetsGuidelines(tester);
        },
      );

      testWidgets(
        'holds at 320 wide and 1.3x text with two reminder rows, ${locale.languageCode}',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pump(
            tester,
            cubitWith(
              _engineAndGear(
                reminders: {
                  OilKind.engine: (
                    remindOn: due,
                    sentAt: DateTime(2026, 12, 20),
                  ),
                },
              ),
            ),
            locale: locale,
            textScale: 1.3,
          );
          await _raster(tester);

          expect(tester.takeException(), isNull);
          expect(find.byType(AppListTile), findsNWidgets(2));
          await expectMeetsGuidelines(tester);
        },
      );

      for (final sentAt in [null, DateTime(2026, 12, 20)]) {
        testWidgets('lays the whole date out at 320 wide and 2x text, '
            '${sentAt == null ? 'unsent' : 'sent'}, ${locale.languageCode}', (
          tester,
        ) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pump(
            tester,
            cubitWith(_oil(remindOn: due, sentAt: sentAt)),
            locale: locale,
            textScale: 2,
          );
          await _raster(tester);

          final date = AppFormat.dayMonthYear(due, locale.languageCode);
          final row = find.ancestor(
            of: find.textContaining(date),
            matching: find.byType(AppListTile),
          );
          final paragraphs = tester.renderObjectList<RenderParagraph>(
            find.descendant(of: row, matching: find.byType(RichText)),
          );
          expect(paragraphs, isNotEmpty);
          for (final paragraph in paragraphs) {
            expect(
              paragraph.didExceedMaxLines,
              isFalse,
              reason: paragraph.text.toPlainText(),
            );
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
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

  group('a customer owing on other invoices', () {
    testWidgets('«واتساب» asks first, and «الفاتورة بس» sends the preview', (
      tester,
    ) async {
      mockShare();
      final sends = mockWhatsapp();
      await pump(tester, cubitWith(_owing));
      await _raster(tester);
      final pdf = rastered().single;

      await tester.tap(find.text(_whatsapp));
      await _raster(tester);

      expect(find.text(_withBalance), findsOneWidget);
      expect(sends, isEmpty);

      await tester.tap(find.text(_invoiceOnly));
      await settleShare(tester, sends);

      final args = sends.single.arguments as Map;
      expect(File(args['path'] as String).readAsBytesSync(), pdf);
    });

    testWidgets('the balance sends a PDF with more on it than the preview', (
      tester,
    ) async {
      mockShare();
      final sends = mockWhatsapp();
      await pump(tester, cubitWith(_owing));
      await _raster(tester);
      final pdf = rastered().single;

      await tester.tap(find.text(_whatsapp));
      await _raster(tester);
      await tester.tap(find.text(_withBalance));
      await settleShare(tester, sends);

      final args = sends.single.arguments as Map;
      expect(args['path'], endsWith('/whatsapp/$_pdfName'));
      final sent = File(args['path'] as String).readAsBytesSync();
      expect(sent, isNot(pdf));
      expect(String.fromCharCodes(sent.take(5)), '%PDF-');
    });

    testWidgets('closing the question sends nothing', (tester) async {
      mockShare();
      final sends = mockWhatsapp();
      await pump(tester, cubitWith(_owing));
      await _raster(tester);

      await tester.tap(find.text(_whatsapp));
      await _raster(tester);
      await tester.binding.handlePopRoute();
      await _raster(tester);

      expect(find.text(_withBalance), findsNothing);
      expect(sends, isEmpty);
      expect(find.text(_whatsapp), findsOneWidget);
    });
  });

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

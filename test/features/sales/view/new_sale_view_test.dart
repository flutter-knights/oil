import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/contact_phone_button.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/core/widgets/section_card.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/view/new_sale_view.dart';
import 'package:oil/features/sales/view_model/new_sale_cubit.dart';
import 'package:oil/features/sales/view_model/new_sale_state.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';

import '../../../support/products.dart';
import '../../../support/pump_app.dart';
import '../../../support/sales.dart';

class _FakeNewSaleCubit extends Cubit<NewSaleState> implements NewSaleCubit {
  _FakeNewSaleCubit(super.initialState);

  final fields = <(SaleField, String)>[];
  final payments = <bool>[];
  final added = <SaleLine>[];
  final updated = <(int, SaleLine)>[];
  final removed = <int>[];
  final toggles = <(OilKind, bool)>[];
  final spans = <(OilKind, ReminderSpan)>[];
  final days = <(OilKind, DateTime)>[];
  var starts = 0;
  var submits = 0;
  var confirms = 0;
  var cancels = 0;

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  ProductsRepository get productsRepository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  Future<void> start({DateTime? day}) async {
    starts++;
  }

  @override
  void fieldChanged(SaleField field, String text) => fields.add((field, text));

  @override
  void paymentChanged(bool isDebt) => payments.add(isDebt);

  @override
  void addLine(SaleLine line) => added.add(line);

  @override
  void updateLine(int index, SaleLine line) => updated.add((index, line));

  @override
  void removeLine(int index) => removed.add(index);

  @override
  void reminderToggled(OilKind kind, bool on) => toggles.add((kind, on));

  @override
  void reminderSpanPicked(OilKind kind, ReminderSpan span) =>
      spans.add((kind, span));

  @override
  void reminderDayPicked(OilKind kind, DateTime day) => days.add((kind, day));

  @override
  void confirmShortage() {
    confirms++;
    _settle();
  }

  @override
  void cancelShortage() {
    cancels++;
    _settle();
  }

  @override
  Future<void> submit() async {
    submits++;
  }

  void push(NewSaleState state) => emit(state);

  void _settle() => emit(
    state.copyWith(
      status: NewSaleStatus.editing,
      pending: () => null,
      pendingIndex: () => null,
    ),
  );
}

final _mobil = sampleProduct(name: 'Mobil Super 5W-30');
final _castrol = sampleProduct(
  id: 2,
  name: 'Castrol GTX 20W-50',
  brand: 'Castrol',
  grade: '20W-50',
  saleMode: SaleMode.liter,
  sealedQty: 0,
  looseMl: 4000,
);
const _mobilTitle = '\u2068Mobil Super 5W-30\u2069 — 4 لتر';
const _castrolTitle = '\u2068Castrol GTX 20W-50\u2069 — 4 لتر';
final _discounted = sampleLine(
  product: _mobil,
  unitPrice: const Money.pounds(900),
);
final _short = sampleLine(
  product: _castrol,
  unit: LineUnit.liter,
  qty: 6000,
  listPrice: const Money.pounds(215),
);
final _ready = NewSaleState(
  customers: [sampleCustomer(phone: '01012345678')],
  products: [_mobil, _castrol],
  status: NewSaleStatus.editing,
);
final _oilSale = _ready.copyWith(
  customers: [
    sampleCustomer(phone: '01012345678'),
    sampleCustomer(id: 2, name: 'خالد سعيد'),
  ],
  lines: [sampleLine(product: _mobil)],
  today: DateTime(2026, 11, 14),
  input: {SaleField.customerName: 'خالد سعيد'},
);
final _gear = sampleProduct(
  id: 3,
  name: 'Valvoline Gear 80W-90',
  brand: 'Valvoline',
  grade: '80W-90',
  sizeMl: 1000,
);
final _bothOils = _oilSale.copyWith(
  lines: [
    sampleLine(product: _mobil),
    sampleLine(product: _gear),
  ],
);
const _engineOn = {OilKind.engine: ReminderPick(on: true)};
const _bothOn = {
  OilKind.engine: ReminderPick(on: true),
  OilKind.gearbox: ReminderPick(on: true),
};
const _reminderSwitch = 'فكّرني بتغيير الزيت';
const _gearboxSwitch = 'فكّرني بتغيير زيت الفتيس';
const _reminderNoPhone = 'من غير رقم مش هنقدر نبعتله تذكير';

void main() {
  setUpAll(loadAppFonts);

  setUp(() => sl.registerFactory(SaleLineCubit.new));

  tearDown(() => sl.reset());

  Future<_FakeNewSaleCubit> pump(
    WidgetTester tester,
    NewSaleState initial, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
    String? picked,
  }) async {
    final cubit = _FakeNewSaleCubit(initial);
    addTearDown(cubit.close);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/new',
          builder: (context, state) => BlocProvider<NewSaleCubit>.value(
            value: cubit,
            child: NewSaleView(pickPhone: () async => picked),
          ),
        ),
        GoRoute(
          path: AppRoutes.invoicePath,
          builder: (context, state) => Text('invoice ${state.extra}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testRouterApp(router, locale: locale, textScale: textScale),
    );
    router.push('/new');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return cubit;
  }

  Finder field(String label) => find.descendant(
    of: find.widgetWithText(CustomTextInput, label),
    matching: find.byType(EditableText),
  );

  String textOf(WidgetTester tester, String label) =>
      tester.widget<EditableText>(field(label)).controller.text;

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('loading shows a spinner and no footer', (tester) async {
    await pump(tester, const NewSaleState());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(FormFooter), findsNothing);
    expect(find.text('اسم العميل'), findsNothing);
  });

  testWidgets('a failed read shows the failure and retries', (tester) async {
    final cubit = await pump(
      tester,
      const NewSaleState(
        status: NewSaleStatus.loadFailed,
        failure: DatabaseFailure('x'),
      ),
    );

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.byType(FormFooter), findsNothing);

    await tester.tap(find.text('حاول تاني'));
    await tester.pump();

    expect(cubit.starts, 1);
  });

  testWidgets('draws frame 03: the lines, the deferred panel and the footer', (
    tester,
  ) async {
    await pump(
      tester,
      _ready.copyWith(
        lines: [_discounted, _short],
        isDebt: true,
        input: {
          SaleField.customerName: 'محمد فتحي',
          SaleField.paidNow: '1,000',
          SaleField.plate: 'ن ص ق 7310',
        },
      ),
    );

    expect(find.text('بيع جديد'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
    expect(find.text('الأصناف · 2'), findsOneWidget);
    expect(find.text(_mobilTitle), findsOneWidget);
    expect(find.text(_castrolTitle), findsOneWidget);
    expect(
      find.text('المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر'),
      findsOneWidget,
    );
    expect(find.text('بيانات الآجل'), findsOneWidget);
    expect(find.text('2,090'), findsOneWidget);
    expect(find.text('من غير تليفون هيبقى صعب تتابع الدين'), findsOneWidget);
    expect(textOf(tester, 'المدفوع دلوقتي'), '1,000');
    expect(find.text('الأصناف 3,190 قبل الخصم'), findsOneWidget);
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.text('3,090'), findsOneWidget);
    expect(find.text('وفّر 100 ج.م'), findsOneWidget);
    expect(find.text('حفظ وإصدار الفاتورة'), findsOneWidget);
  });

  testWidgets('a sale for another day names that day under the title', (
    tester,
  ) async {
    await pump(tester, _ready.copyWith(day: DateTime(2026, 11, 12)));

    expect(find.text('بتاريخ الخميس 12 نوفمبر 2026'), findsOneWidget);
  });

  testWidgets('a sale for today has no date under the title', (tester) async {
    await pump(tester, _ready);

    expect(find.textContaining('بتاريخ'), findsNothing);
  });

  testWidgets('a cash sale has no deferred panel and no discount lines', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _ready.copyWith(lines: [sampleLine(product: _mobil)]),
    );

    expect(find.text('بيانات الآجل'), findsNothing);
    expect(find.textContaining('قبل الخصم'), findsNothing);
    expect(find.textContaining('وفّر'), findsNothing);
    expect(find.text('1,900'), findsNWidgets(2));

    await tapText(tester, 'آجل');

    expect(cubit.payments, [true]);
  });

  testWidgets('typing reaches the Cubit, and a matched phone comes back', (
    tester,
  ) async {
    final cubit = await pump(tester, _ready.copyWith(isDebt: true));

    await tester.enterText(field('اسم العميل'), 'محمد فتحي');
    await tester.pump();

    expect(cubit.fields, contains((SaleField.customerName, 'محمد فتحي')));
    expect(find.text('من غير تليفون هيبقى صعب تتابع الدين'), findsOneWidget);

    cubit.push(
      cubit.state.copyWith(
        input: {
          SaleField.customerName: 'محمد فتحي',
          SaleField.phone: '01012345678',
        },
        phoneFromMatch: true,
      ),
    );
    await tester.pump();

    expect(textOf(tester, 'رقم التليفون'), '01012345678');
    expect(find.text('من غير تليفون هيبقى صعب تتابع الدين'), findsNothing);
  });

  testWidgets('errors show under their fields and under the lines header', (
    tester,
  ) async {
    await pump(
      tester,
      _ready.copyWith(
        isDebt: true,
        errors: {
          SaleField.customerName: FieldError.required,
          SaleField.lines: FieldError.required,
          SaleField.plate: FieldError.required,
          SaleField.paidNow: FieldError.tooLarge,
        },
      ),
    );

    expect(find.text('مطلوب'), findsNWidgets(2));
    expect(find.text('ضيف صنف واحد على الأقل'), findsOneWidget);
    expect(find.text('لازم يكون أقل من الإجمالي'), findsOneWidget);
  });

  testWidgets('saving submits, and the button spins while it saves', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _ready.copyWith(lines: [sampleLine(product: _mobil)]),
    );

    await tester.tap(find.text('حفظ وإصدار الفاتورة'));
    await tester.pump();
    expect(cubit.submits, 1);

    cubit.push(cubit.state.copyWith(status: NewSaleStatus.inProgress));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(FormFooter),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a saved sale opens its invoice in place of 03', (tester) async {
    final cubit = await pump(tester, _ready);

    cubit.push(
      cubit.state.copyWith(status: NewSaleStatus.saved, savedId: 1065),
    );
    await tester.pumpAndSettle();

    expect(find.text('invoice 1065'), findsOneWidget);
    expect(find.byType(NewSaleView, skipOffstage: false), findsNothing);
    expect(find.byIcon(AppIcons.success), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a failed save shows the failure and stays', (tester) async {
    final cubit = await pump(tester, _ready);

    cubit.push(
      cubit.state.copyWith(
        status: NewSaleStatus.failed,
        failure: () => const DatabaseFailure('x'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.byType(NewSaleView), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('«إلغاء» closes the screen', (tester) async {
    await pump(tester, _ready);

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('«+ إضافة صنف» opens 03b and adds the line it returns', (
    tester,
  ) async {
    final cubit = await pump(tester, _ready);

    await tapText(tester, 'إضافة صنف');
    await tester.enterText(field('الصنف'), 'Mobil');
    await tester.pumpAndSettle();
    await tester.tap(find.text(_mobilTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة للفاتورة'));
    await tester.pumpAndSettle();

    expect(cubit.added, [sampleLine(product: _mobil, qty: 1)]);
  });

  testWidgets('a line\'s pencil opens 03b to edit it, and sends the change', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _ready.copyWith(lines: [sampleLine(product: _mobil)]),
    );

    await tester.tap(find.byTooltip('تعديل الصنف'));
    await tester.pumpAndSettle();

    expect(find.text('تعديل الصنف'), findsOneWidget);

    await tester.tap(find.byTooltip('زوّد'));
    await tester.pump();
    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();

    expect(cubit.updated, [(0, sampleLine(product: _mobil, qty: 3))]);
  });

  testWidgets('a shortage asks, and «أضِف برضه» confirms', (tester) async {
    final cubit = await pump(tester, _ready);

    cubit.push(
      _ready.copyWith(
        status: NewSaleStatus.confirmShortage,
        pending: () => _short,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('المخزون مش كفاية'), findsOneWidget);

    await tester.tap(find.text('أضِف برضه'));
    await tester.pumpAndSettle();

    expect((cubit.confirms, cubit.cancels), (1, 0));
    expect(find.text('المخزون مش كفاية'), findsNothing);
  });

  testWidgets(
    '«عدّل الكمية» reopens 03b with the new line and adds the change',
    (tester) async {
      final short = sampleLine(
        product: _castrol,
        unit: LineUnit.liter,
        qty: 6000,
      );
      final cubit = await pump(tester, _ready);

      cubit.push(
        _ready.copyWith(
          status: NewSaleStatus.confirmShortage,
          pending: () => short,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('عدّل الكمية'));
      await tester.pumpAndSettle();

      expect(cubit.cancels, 1);
      expect(find.text('إضافة للفاتورة'), findsOneWidget);
      expect(textOf(tester, 'الصنف'), _castrolTitle);

      await tester.tap(find.byTooltip('قلّل'));
      await tester.pump();
      await tester.tap(find.byTooltip('قلّل'));
      await tester.pump();
      await tester.tap(find.text('إضافة للفاتورة'));
      await tester.pumpAndSettle();

      expect(cubit.added, [
        sampleLine(product: _castrol, unit: LineUnit.liter, qty: 4000),
      ]);
    },
  );

  testWidgets('a short edit reopens 03b in edit mode, which can remove it', (
    tester,
  ) async {
    final litre = sampleLine(
      product: _castrol,
      unit: LineUnit.liter,
      qty: 1000,
    );
    final more = sampleLine(product: _castrol, unit: LineUnit.liter, qty: 6000);
    final cubit = await pump(tester, _ready.copyWith(lines: [litre]));

    cubit.push(
      cubit.state.copyWith(
        status: NewSaleStatus.confirmShortage,
        pending: () => more,
        pendingIndex: () => 0,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('عدّل الكمية'));
    await tester.pumpAndSettle();

    expect(cubit.cancels, 1);
    expect(find.text('تعديل الصنف'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(cubit.removed, [0]);
  });

  testWidgets('dismissing the shortage sheet also goes back to 03b', (
    tester,
  ) async {
    final cubit = await pump(tester, _ready);

    cubit.push(
      _ready.copyWith(
        status: NewSaleStatus.confirmShortage,
        pending: () => _short,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect((cubit.confirms, cubit.cancels), (0, 1));
    expect(find.text('إضافة للفاتورة'), findsOneWidget);

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.text('إضافة للفاتورة'), findsNothing);
    expect(cubit.added, isEmpty);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(
        tester,
        _ready.copyWith(
          lines: [_discounted, _short],
          isDebt: true,
          input: {
            SaleField.customerName: 'شركة النيل للنقل والتوريدات',
            SaleField.paidNow: '3,090',
          },
          errors: {
            SaleField.plate: FieldError.required,
            SaleField.paidNow: FieldError.tooLarge,
          },
        ),
        locale: locale,
        textScale: 1.3,
      );

      expect(find.byType(FormFooter), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the amount paid now groups as it is typed, the phone does not', (
    tester,
  ) async {
    final cubit = await pump(tester, _ready.copyWith(isDebt: true));

    await tester.ensureVisible(field('المدفوع دلوقتي'));
    await tester.enterText(field('المدفوع دلوقتي'), '1000');
    expect(textOf(tester, 'المدفوع دلوقتي'), '1,000');
    expect(cubit.fields.last, (SaleField.paidNow, '1,000'));

    await tester.ensureVisible(field('رقم التليفون'));
    await tester.enterText(field('رقم التليفون'), '01012345678');
    expect(textOf(tester, 'رقم التليفون'), '01012345678');
    expect(cubit.fields.last, (SaleField.phone, '01012345678'));
  });
  testWidgets('the contacts button fills the phone and tells the Cubit', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _ready.copyWith(isDebt: true),
      picked: '01112345678',
    );

    await tester.ensureVisible(find.byTooltip('اختار من جهات الاتصال'));
    await tester.tap(find.byTooltip('اختار من جهات الاتصال'));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'رقم التليفون'), '01112345678');
    expect(cubit.fields.last, (SaleField.phone, '01112345678'));
  });

  testWidgets('typing a plate suggests the matched customer\'s earlier ones', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _ready.copyWith(
        isDebt: true,
        customers: [
          sampleCustomer(plates: ['ن ص ق 7310', 'أ ب ج 123']),
        ],
        input: {SaleField.customerName: 'محمد فتحي'},
      ),
    );

    Finder suggestion(String plate) =>
        find.descendant(of: find.byType(ListView), matching: find.text(plate));

    await tester.ensureVisible(field('رقم اللوحة'));
    await tester.enterText(field('رقم اللوحة'), 'أ ب');
    await tester.pumpAndSettle();

    expect(suggestion('ن ص ق 7310'), findsNothing);
    await tester.tap(suggestion('أ ب ج 123'));
    await tester.pump();

    expect(textOf(tester, 'رقم اللوحة'), 'أ ب ج 123');
    expect(cubit.fields.last, (SaleField.plate, 'أ ب ج 123'));
  });

  testWidgets('a tap on an earlier plate\'s pill fills the plate field', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      _ready.copyWith(
        isDebt: true,
        customers: [
          sampleCustomer(plates: ['ن ص ق 7310', 'أ ب ج 123']),
        ],
        input: {SaleField.customerName: 'محمد فتحي'},
      ),
    );

    expect(find.text('لوحات العميل اللي فاتت'), findsOneWidget);

    await tester.ensureVisible(find.text('أ ب ج 123'));
    await tester.tap(find.text('أ ب ج 123'));
    await tester.pump();

    expect(textOf(tester, 'رقم اللوحة'), 'أ ب ج 123');
    expect(cubit.fields.last, (SaleField.plate, 'أ ب ج 123'));
  });

  testWidgets('a customer with no earlier plates gets no pills', (
    tester,
  ) async {
    await pump(
      tester,
      _ready.copyWith(
        isDebt: true,
        customers: [sampleCustomer()],
        input: {SaleField.customerName: 'محمد فتحي'},
      ),
    );

    expect(find.text('لوحات العميل اللي فاتت'), findsNothing);
  });

  testWidgets('a new customer gets no plate suggestions', (tester) async {
    await pump(
      tester,
      _ready.copyWith(
        isDebt: true,
        customers: [
          sampleCustomer(plates: ['أ ب ج 123']),
        ],
        input: {SaleField.customerName: 'عميل جديد'},
      ),
    );

    await tester.ensureVisible(field('رقم اللوحة'));
    await tester.enterText(field('رقم اللوحة'), 'أ ب');
    await tester.pumpAndSettle();

    expect(find.byType(ListView), findsNothing);
  });

  testWidgets('a closed contacts picker keeps the phone as it was', (
    tester,
  ) async {
    final cubit = await pump(tester, _ready.copyWith(isDebt: true));

    await tester.ensureVisible(field('رقم التليفون'));
    await tester.enterText(field('رقم التليفون'), '01012345678');
    await tester.tap(find.byTooltip('اختار من جهات الاتصال'));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'رقم التليفون'), '01012345678');
    expect(cubit.fields.last, (SaleField.phone, '01012345678'));
  });

  for (final locale in testLocales) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'the whole phone shows beside the contacts button at 360 wide and ${scale}x text, ${locale.languageCode}',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pump(
            tester,
            _ready.copyWith(
              isDebt: true,
              input: {SaleField.phone: '01012345678'},
            ),
            locale: locale,
            textScale: scale,
          );
          final phone = find.byWidgetPredicate(
            (widget) =>
                widget is CustomTextInput &&
                widget.keyboardType == TextInputType.phone,
          );
          await tester.ensureVisible(phone);
          await tester.pump();

          RenderEditable? editable;
          void visit(RenderObject object) {
            if (object is RenderEditable) editable = object;
            object.visitChildren(visit);
          }

          visit(
            tester.renderObject(
              find.descendant(of: phone, matching: find.byType(EditableText)),
            ),
          );
          expect(editable?.maxScrollExtent, 0);
        },
      );
    }
  }

  group('the oil-change reminder', () {
    testWidgets(
      'shows only with an oil change, between the lines and payment',
      (tester) async {
        final cubit = await pump(tester, _ready);

        expect(find.text(_reminderSwitch), findsNothing);

        cubit.push(_oilSale);
        await tester.pumpAndSettle();

        expect(find.text(_reminderSwitch), findsOneWidget);
        final switchY = tester.getTopLeft(find.text(_reminderSwitch)).dy;
        expect(
          tester.getTopLeft(find.text('الأصناف · 1')).dy,
          lessThan(switchY),
        );
        expect(
          tester.getTopLeft(find.text('طريقة الدفع')).dy,
          greaterThan(switchY),
        );
      },
    );

    Finder card(String title) =>
        find.ancestor(of: find.text(title), matching: find.byType(SectionCard));

    testWidgets(
      'engine and gear lines draw two cards, «فكّرني بتغيير الزيت» before '
      '«فكّرني بتغيير زيت الفتيس»',
      (tester) async {
        await pump(tester, _bothOils);

        expect(find.byType(Switch), findsNWidgets(2));
        expect(card(_reminderSwitch), findsOneWidget);
        expect(card(_gearboxSwitch), findsOneWidget);
        expect(
          tester.widget(card(_reminderSwitch)),
          isNot(same(tester.widget(card(_gearboxSwitch)))),
        );
        final engineY = tester.getTopLeft(find.text(_reminderSwitch)).dy;
        final gearboxY = tester.getTopLeft(find.text(_gearboxSwitch)).dy;
        expect(
          tester.getTopLeft(find.text('الأصناف · 2')).dy,
          lessThan(engineY),
        );
        expect(engineY, lessThan(gearboxY));
        expect(
          tester.getTopLeft(find.text('طريقة الدفع')).dy,
          greaterThan(gearboxY),
        );
      },
    );

    testWidgets('gear lines alone draw only the gearbox card', (tester) async {
      await pump(
        tester,
        _oilSale.copyWith(lines: [sampleLine(product: _gear)]),
      );

      expect(find.text(_reminderSwitch), findsNothing);
      expect(find.text(_gearboxSwitch), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    testWidgets('each card reports its own kind', (tester) async {
      final cubit = await pump(tester, _bothOils.copyWith(reminders: _bothOn));

      Future<void> tapIn(String title, Finder matching) async {
        final target = find.descendant(of: card(title), matching: matching);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tapIn(_gearboxSwitch, find.byType(Switch));
      await tapIn(_reminderSwitch, find.byType(Switch));
      await tapIn(_gearboxSwitch, find.text('3 شهور'));

      expect(cubit.toggles, [
        (OilKind.gearbox, false),
        (OilKind.engine, false),
      ]);
      expect(cubit.spans, [(OilKind.gearbox, ReminderSpan.threeMonths)]);
    });

    testWidgets('one phone field however many cards are on', (tester) async {
      await pump(tester, _bothOils.copyWith(reminders: _bothOn));

      expect(find.byType(ChoiceChip), findsNWidgets(14));
      expect(find.byType(ContactPhoneButton), findsOneWidget);
      expect(find.text(_reminderNoPhone), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(_reminderNoPhone)).dy,
        greaterThan(tester.getTopLeft(find.text(_gearboxSwitch)).dy),
      );
      expect(
        tester.getTopLeft(find.text(_reminderNoPhone)).dy,
        lessThan(tester.getTopLeft(find.text('طريقة الدفع')).dy),
      );
    });

    testWidgets('the phone field sits under the last card that is on', (
      tester,
    ) async {
      await pump(tester, _bothOils.copyWith(reminders: _engineOn));

      expect(find.text(_reminderNoPhone), findsOneWidget);
      expect(
        find.descendant(
          of: card(_reminderSwitch),
          matching: find.text(_reminderNoPhone),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text(_reminderNoPhone)).dy,
        lessThan(tester.getTopLeft(find.text(_gearboxSwitch)).dy),
      );
    });

    testWidgets('the switch reaches the Cubit, and off shows no choices', (
      tester,
    ) async {
      final cubit = await pump(tester, _oilSale);

      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text(_reminderNoPhone), findsNothing);

      await tester.tap(find.byType(Switch));

      expect(cubit.toggles, [(OilKind.engine, true)]);
    });

    testWidgets('on shows the choices from the state and reports a pick', (
      tester,
    ) async {
      final cubit = await pump(
        tester,
        _oilSale.copyWith(
          reminders: const {
            OilKind.engine: ReminderPick(
              on: true,
              span: ReminderSpan.twoMonths,
            ),
          },
        ),
      );

      expect(find.byType(ChoiceChip), findsNWidgets(7));
      expect(
        find.text('معاد التغيير الجاي: يوم 14 يناير 2027 تقريبًا'),
        findsOneWidget,
      );

      await tapText(tester, '3 شهور');

      expect(cubit.spans, [(OilKind.engine, ReminderSpan.threeMonths)]);
    });

    testWidgets('a back-dated sale opens the calendar after its own day', (
      tester,
    ) async {
      await pump(
        tester,
        _oilSale.copyWith(day: DateTime(2026, 11, 12), reminders: _engineOn),
      );

      await tapText(tester, 'اختار يوم');

      final calendar = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(calendar.firstDate, DateTime(2026, 11, 13));
      expect(calendar.lastDate, DateTime(2027, 11, 12));
    });

    testWidgets('a cash sale with no phone on file asks for one under it', (
      tester,
    ) async {
      final cubit = await pump(tester, _oilSale.copyWith(reminders: _engineOn));

      expect(find.text(_reminderNoPhone), findsOneWidget);
      expect(find.byType(ContactPhoneButton), findsOneWidget);
      expect(find.text('من غير تليفون هيبقى صعب تتابع الدين'), findsNothing);

      await tester.enterText(field('رقم التليفون'), '01234567890');
      await tester.pumpAndSettle();

      expect(cubit.fields, contains((SaleField.phone, '01234567890')));
    });

    testWidgets('the warning goes once a number is in the field', (
      tester,
    ) async {
      await pump(
        tester,
        _oilSale.copyWith(
          reminders: _engineOn,
          input: {
            SaleField.customerName: 'خالد سعيد',
            SaleField.phone: '01234567890',
          },
        ),
      );

      expect(textOf(tester, 'رقم التليفون'), '01234567890');
      expect(find.text(_reminderNoPhone), findsNothing);
    });

    testWidgets('a customer with a phone on file gets no field', (
      tester,
    ) async {
      await pump(
        tester,
        _oilSale.copyWith(
          reminders: _engineOn,
          input: {
            SaleField.customerName: 'محمد فتحي',
            SaleField.phone: '01012345678',
          },
        ),
      );

      expect(find.byType(ContactPhoneButton), findsNothing);
      expect(find.text('رقم التليفون'), findsNothing);
    });

    testWidgets('a customer whose phone is blank gets the field', (
      tester,
    ) async {
      await pump(
        tester,
        _oilSale.copyWith(
          customers: [sampleCustomer(phone: '  ')],
          reminders: _engineOn,
          input: {SaleField.customerName: 'محمد فتحي'},
        ),
      );

      expect(find.text(_reminderNoPhone), findsOneWidget);
    });

    testWidgets(
      'one phone field serves cash, آجل and cash, keeping the number',
      (tester) async {
        final cubit = await pump(
          tester,
          _oilSale.copyWith(
            reminders: _engineOn,
            input: {
              SaleField.customerName: 'خالد سعيد',
              SaleField.phone: '01234567890',
            },
          ),
        );
        expect(find.byType(ContactPhoneButton), findsOneWidget);

        cubit.push(cubit.state.copyWith(isDebt: true));
        await tester.pumpAndSettle();

        expect(find.byType(ContactPhoneButton), findsOneWidget);
        expect(find.text(_reminderNoPhone), findsNothing);
        expect(textOf(tester, 'رقم التليفون'), '01234567890');

        cubit.push(cubit.state.copyWith(isDebt: false));
        await tester.pumpAndSettle();

        expect(find.byType(ContactPhoneButton), findsOneWidget);
        expect(textOf(tester, 'رقم التليفون'), '01234567890');
        expect(find.text(_reminderNoPhone), findsNothing);

        cubit.push(
          cubit.state.copyWith(
            isDebt: true,
            input: {SaleField.customerName: 'خالد سعيد'},
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('من غير تليفون هيبقى صعب تتابع الدين'),
          findsOneWidget,
        );
        expect(find.text(_reminderNoPhone), findsNothing);
        expect(find.byType(ContactPhoneButton), findsOneWidget);
      },
    );

    for (final locale in testLocales) {
      testWidgets(
        'the section holds at 320 wide and 1.3x text, ${locale.languageCode}',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pump(
            tester,
            _oilSale.copyWith(
              reminders: {
                OilKind.engine: ReminderPick(
                  on: true,
                  day: DateTime(2027, 3, 20),
                ),
              },
            ),
            locale: locale,
            textScale: 1.3,
          );

          expect(find.byType(ChoiceChip), findsNWidgets(7));
          expect(find.byType(ContactPhoneButton), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('a picked contact fills the reminder phone field', (
      tester,
    ) async {
      final cubit = await pump(
        tester,
        _oilSale.copyWith(reminders: _engineOn),
        picked: '01199887766',
      );

      await tester.ensureVisible(find.byType(ContactPhoneButton));
      await tester.tap(find.byType(ContactPhoneButton));
      await tester.pumpAndSettle();

      expect(textOf(tester, 'رقم التليفون'), '01199887766');
      expect(cubit.fields, contains((SaleField.phone, '01199887766')));
    });
  });
}

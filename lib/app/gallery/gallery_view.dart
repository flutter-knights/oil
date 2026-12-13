import 'package:flutter/material.dart';

import '../../core/constants/app_locales.dart';
import '../../core/constants/locale_info.dart';
import '../../core/error/field_error.dart';
import '../../core/presentation/utils/contact_picking.dart';
import '../../core/presentation/utils/enum_localization.dart';
import '../../core/utils/app_format.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_autocomplete_field.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../core/widgets/app_list_tile.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/app_search_bar.dart';
import '../../core/widgets/app_switch_tile.dart';
import '../../core/widgets/callout_panel.dart';
import '../../core/widgets/card_container.dart';
import '../../core/widgets/choice_chips.dart';
import '../../core/widgets/contact_phone_button.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/custom_bottom_nav_bar.dart';
import '../../core/widgets/custom_elevated_button.dart';
import '../../core/widgets/custom_empty_view.dart';
import '../../core/widgets/custom_error_view.dart';
import '../../core/widgets/custom_icon_button.dart';
import '../../core/widgets/custom_numeric_input.dart';
import '../../core/widgets/custom_segmented_control.dart';
import '../../core/widgets/custom_snackbar.dart';
import '../../core/widgets/custom_text_input.dart';
import '../../core/widgets/divided_list.dart';
import '../../core/widgets/field_label.dart';
import '../../core/widgets/form_footer.dart';
import '../../core/widgets/metric_tile.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/period_navigator.dart';
import '../../core/widgets/phone_field.dart';
import '../../core/widgets/quantity_stepper.dart';
import '../../core/widgets/scrollable_center.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/summary_row.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_tone.dart';
import '../theme/typography_styles.dart';

class GalleryView extends StatefulWidget {
  const GalleryView({super.key});

  @override
  State<GalleryView> createState() => _GalleryViewState();
}

class _GalleryViewState extends State<GalleryView> {
  Locale _locale = AppLocales.arabic;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.settingsGallery,
      actions: [
        CustomSegmentedControl(
          compact: true,
          selected: _locale,
          segments: const [
            (AppLocales.arabic, 'ع'),
            (AppLocales.english, 'En'),
          ],
          onSegmentChanged: (locale) => setState(() => _locale = locale),
        ),
      ],
      body: Localizations.override(
        context: context,
        locale: _locale,
        child: const _GalleryBody(),
      ),
    );
  }
}

class _GalleryBody extends StatefulWidget {
  const _GalleryBody();

  @override
  State<_GalleryBody> createState() => _GalleryBodyState();
}

class _GalleryBodyState extends State<_GalleryBody> {
  final _customer = TextEditingController();
  final _product = TextEditingController();
  final _phone = TextEditingController();
  final _phoneField = TextEditingController();
  final _price = TextEditingController(text: '950');
  final _expense = TextEditingController(text: '50');
  final _paid = TextEditingController(text: '1,000');
  final _brand = TextEditingController();
  final _picker = TextEditingController();
  String _payment = 'cash';
  String _unit = 'whole';
  int _quantity = 2;
  bool _reminder = true;
  int? _amount = 1000;
  int _navIndex = 0;

  @override
  void dispose() {
    _customer.dispose();
    _product.dispose();
    _phone.dispose();
    _phoneField.dispose();
    _price.dispose();
    _expense.dispose();
    _paid.dispose();
    _brand.dispose();
    _picker.dispose();
    super.dispose();
  }

  Future<bool?> _openSheet() {
    return showAppBottomSheet<bool>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        title: 'المخزون مش كفاية',
        subtitle: 'Castrol GTX 20W-50 — 4 لتر',
        icon: AppIcons.warning,
        tone: AppTone.danger,
        footer: FormFooter(
          decorated: false,
          onPrimary: () => Navigator.of(sheetContext).pop(true),
          primaryLabel: 'سجّل البيع برضه',
          onSecondary: () => Navigator.of(sheetContext).pop(false),
          secondaryLabel: 'عدّل الكمية',
        ),
        child: const Text(
          'البيع هيتسجّل عادي، والصنف هيظهر في «قرب يخلص» بعلامة «بالسالب».',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s20,
        children: [
          _Section(
            title: 'Buttons',
            children: [
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final variant in ButtonVariant.values)
                    CustomElevatedButton(
                      variant: variant,
                      onPressed: () {},
                      child: Text(variant.name),
                    ),
                  CustomElevatedButton(
                    size: ButtonSize.compact,
                    icon: AppIcons.add,
                    onPressed: () {},
                    child: const Text('منتج جديد'),
                  ),
                  CustomElevatedButton(
                    variant: ButtonVariant.tonal,
                    tone: AppTone.success,
                    size: ButtonSize.compact,
                    icon: AppIcons.spreadsheet,
                    onPressed: () {},
                    child: const Text('المخزون'),
                  ),
                  const CustomElevatedButton(
                    onPressed: null,
                    child: Text('disabled'),
                  ),
                  CustomElevatedButton(
                    isLoading: true,
                    onPressed: () {},
                    child: const Text('loading'),
                  ),
                  CustomElevatedButton(
                    variant: ButtonVariant.text,
                    tone: AppTone.neutral,
                    onPressed: () {},
                    child: const Text('إلغاء'),
                  ),
                ],
              ),
              CustomElevatedButton(
                size: ButtonSize.xl,
                width: double.infinity,
                icon: AppIcons.sales,
                onPressed: () {},
                child: const Text('حفظ وإصدار الفاتورة'),
              ),
            ],
          ),
          _Section(
            title: 'Icon buttons',
            children: [
              Wrap(
                spacing: AppSpacing.s8,
                children: [
                  for (final style in CustomIconButtonStyle.values)
                    CustomIconButton(
                      icon: AppIcons.phone,
                      tooltip: style.name,
                      style: style,
                      onTap: () {},
                    ),
                  const CustomIconButton(
                    icon: AppIcons.forward,
                    tooltip: 'disabled',
                    style: CustomIconButtonStyle.neutral,
                    onTap: null,
                  ),
                  CustomIconButton(
                    icon: AppIcons.edit,
                    tooltip: 'تعديل',
                    style: CustomIconButtonStyle.outlined,
                    tone: AppTone.info,
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Badges',
            children: [
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final tone in AppTone.values) ...[
                    CustomBadge(text: tone.name, tone: tone),
                    CustomBadge(text: tone.name, tone: tone, solid: true),
                  ],
                ],
              ),
            ],
          ),
          _Section(
            title: 'Money',
            children: [
              for (final size in MoneySize.values)
                MoneyText(const Money.pounds(12400), size: size),
              const MoneyText(
                Money.pounds(-1300),
                size: MoneySize.xl,
                tone: AppTone.danger,
              ),
              MoneyText(const Money(319050), inlineStyle: TS.bold13),
              const SummaryRow(
                label: 'إجمالي الصنف',
                amount: Money.pounds(1800),
                badge: CustomBadge(text: 'وفّر 100', tone: AppTone.success),
              ),
              const SummaryRow(
                label: 'المتبقي عليه بعد الدفعة',
                amount: Money.pounds(300),
                tone: AppTone.danger,
              ),
            ],
          ),
          const _Section(
            title: 'Metric tiles',
            children: [
              Row(
                spacing: AppSpacing.s10,
                children: [
                  Expanded(
                    child: MetricTile(
                      label: 'العملاء',
                      value: '143',
                      icon: AppIcons.customers,
                      caption: 'الشهر ده',
                      large: true,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'الديون المستحقة',
                      money: Money.pounds(12400),
                      icon: AppIcons.debts,
                      caption: 'على 5 عملاء',
                      tone: AppTone.danger,
                      large: true,
                    ),
                  ),
                ],
              ),
              Row(
                spacing: AppSpacing.s8,
                children: [
                  Expanded(
                    child: MetricTile(
                      label: 'المطلوب',
                      value: '6 لتر',
                      style: MetricTileStyle.filled,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'المتاح',
                      value: '4 لتر',
                      style: MetricTileStyle.filled,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'بعد البيع',
                      value: 'سالب 2 لتر',
                      tone: AppTone.danger,
                      style: MetricTileStyle.tinted,
                    ),
                  ),
                ],
              ),
              Row(
                spacing: AppSpacing.s8,
                children: [
                  Expanded(
                    child: MetricTile(
                      label: 'إجمالي اليوم',
                      money: Money.pounds(6675),
                      inlineMoney: true,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'مصروفات',
                      money: Money.pounds(150),
                      tone: AppTone.danger,
                      inlineMoney: true,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'آجل',
                      value: 'فاتورتين',
                      tone: AppTone.warning,
                    ),
                  ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Cards and lists',
            children: [
              DividedList(
                header: SectionHeader(
                  title: 'قرب يخلص',
                  badge: const CustomBadge(text: '3', tone: AppTone.danger),
                  trailing: CustomElevatedButton(
                    variant: ButtonVariant.text,
                    size: ButtonSize.compact,
                    onPressed: () {},
                    child: const Text('عرض الكل'),
                  ),
                ),
                children: [
                  AppListTile(
                    title: '${AppFormat.isolate('Castrol GTX 20W-50')} — 4 لتر',
                    meta: Text(
                      '0 جركن مقفول · سالب 2 لتر سايب',
                      style: TS.regular12.copyWith(
                        color: AppTone.danger.colors.color,
                      ),
                    ),
                    trailing: const CustomBadge(
                      text: 'بالسالب',
                      tone: AppTone.danger,
                      solid: true,
                    ),
                  ),
                  AppListTile(
                    title: 'محمد فتحي',
                    subtitle: 'فاتورة 1065 · 3:40 م',
                    badge: const CustomBadge(
                      text: 'آجل جزئي',
                      tone: AppTone.warning,
                    ),
                    meta: const MoneyText(
                      Money.pounds(3090),
                      size: MoneySize.sm,
                    ),
                    onTap: () {},
                    showChevron: false,
                  ),
                ],
              ),
              DividedList(
                children: [
                  AppListTile(
                    title: 'Shell Helix 5W-40',
                    subtitle: 'اضغط مطوّل للإيقاف',
                    onLongPress: () {},
                  ),
                  AppListTile(
                    title: 'محمود عبد الله',
                    subtitle: '01122334455 · 1 فاتورة',
                    trailing: const MoneyText(
                      Money.pounds(4850),
                      size: MoneySize.sm,
                      tone: AppTone.danger,
                    ),
                    onTap: () {},
                  ),
                  AppListTile(
                    title:
                        'اسم عميل طويل جدًا علشان نتأكد إن السطر بيتقطع صح من غير ما يطلع برا الكارت خالص',
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Callouts',
            children: [
              CalloutPanel(
                tone: AppTone.warning,
                title: 'في منتج موقوف بنفس البيانات',
                icon: AppIcons.warning,
                body: 'تفعله بدل ما تضيف منتج جديد؟',
                actions: [
                  CustomElevatedButton(
                    size: ButtonSize.compact,
                    onPressed: () {},
                    child: const Text('تفعيل المنتج'),
                  ),
                  CustomElevatedButton(
                    size: ButtonSize.compact,
                    variant: ButtonVariant.ghost,
                    onPressed: () {},
                    child: const Text('لا، منتج جديد'),
                  ),
                ],
              ),
              const CalloutPanel(
                tone: AppTone.danger,
                body:
                    'المتاح 4 لتر بس (جركن واحد) · بعد البيع هيبقى سالب 2 لتر',
              ),
            ],
          ),
          _Section(
            title: 'Inputs',
            children: [
              AppSwitchTile(
                title: 'فكّرني بتغيير الزيت',
                subtitle: 'تنبيه للعميل بعد المدة',
                value: _reminder,
                onChanged: (value) => setState(() => _reminder = value),
              ),
              CustomTextInput(
                label: 'اسم العميل',
                controller: _customer,
                isRequired: true,
                prefix: const Icon(AppIcons.customers),
              ),
              CustomTextInput(
                label: 'اسم المنتج',
                controller: _product,
                isOptional: true,
                hint: 'تلقائي',
              ),
              CustomTextInput(
                label: 'رقم التليفون',
                controller: _phone,
                isRequired: true,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                errorText: FieldError.required.localized(l10n),
                suffix: ContactPhoneButton(
                  controller: _phone,
                  pick: pickContactPhone,
                ),
              ),
              PhoneField(
                controller: _phoneField,
                pick: pickContactPhone,
                warning: 'من غير رقم مش هنقدر نبعتله تذكير',
              ),
              CustomNumericInput(
                label: 'سعر اللتر',
                controller: _price,
                isRequired: true,
                suffix: l10n.currencySymbol,
                helper: 'افتراضي',
              ),
              CustomNumericInput(
                label: 'المبلغ',
                controller: _expense,
                isRequired: true,
                allowDecimal: false,
                emphasized: true,
                suffix: l10n.currencySymbol,
              ),
              CustomNumericInput(
                label: 'المدفوع دلوقتي',
                controller: _paid,
                allowDecimal: false,
                suffix: l10n.currencySymbol,
              ),
              AppSearchBar(onChanged: (_) {}),
              AppAutocompleteField(
                label: 'الماركة',
                controller: _brand,
                optionsBuilder: (query) => const [
                  'Mobil',
                  'Mobil 1',
                  'Castrol',
                  'Shell',
                ].where((brand) => AppAutocompleteField.matches(brand, query)),
                displayString: (brand) => brand,
                onSelected: (_) {},
              ),
              AppAutocompleteField(
                label: 'الصنف',
                controller: _picker,
                isRequired: true,
                prefix: const Icon(AppIcons.search),
                helper: 'متاح: 12 جركن · 2.5 لتر سايب',
                optionsBuilder: (query) => const [
                  'Mobil Super 5W-30 — 4 لتر',
                  'Castrol GTX 20W-50 — 4 لتر',
                ].where((name) => AppAutocompleteField.matches(name, query)),
                displayString: (name) => name,
                onSelected: (_) {},
              ),
              ChoiceChips(
                options: const [
                  (1300, 'كل المتبقي · 1,300'),
                  (500, '500'),
                  (1000, '1,000'),
                ],
                selected: _amount,
                onSelected: (value) => setState(() => _amount = value),
              ),
              ChoiceChips(
                label: 'اتكتب قبل كده',
                options: const [
                  ('tea', 'شاي وقهوة'),
                  ('transport', 'مواصلات بضاعة'),
                  ('power', 'كهربا'),
                  ('food', 'أكل'),
                ],
                selected: 'tea',
                onSelected: (_) {},
              ),
              SectionHeader(
                title: 'طريقة الدفع',
                trailing: CustomSegmentedControl(
                  compact: true,
                  selected: _payment,
                  segments: const [('cash', 'كاش'), ('deferred', 'آجل')],
                  onSegmentChanged: (value) => setState(() => _payment = value),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.s4,
                children: [
                  const FieldLabel(label: 'نوع البيع', isRequired: true),
                  CustomSegmentedControl(
                    selected: _unit,
                    segments: const [('whole', 'جركن'), ('liter', 'لتر')],
                    onSegmentChanged: (value) => setState(() => _unit = value),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s4,
                children: [
                  const FieldLabel(label: 'الكمية'),
                  QuantityStepper(
                    semanticLabel: 'Castrol GTX 20W-50',
                    value: _quantity,
                    min: 1,
                    unit: 'لتر',
                    onChanged: (value) => setState(() => _quantity = value),
                  ),
                ],
              ),
              Row(
                spacing: AppSpacing.s10,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.s4,
                      children: [
                        const FieldLabel(label: 'نوع البيع'),
                        CustomSegmentedControl(
                          selected: _unit,
                          segments: const [('whole', 'جركن'), ('liter', 'لتر')],
                          onSegmentChanged: (value) =>
                              setState(() => _unit = value),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.s4,
                      children: [
                        const FieldLabel(label: 'الكمية'),
                        QuantityStepper(
                          semanticLabel: 'Mobil Super 5W-30',
                          value: _quantity,
                          min: 1,
                          framed: true,
                          onChanged: (value) =>
                              setState(() => _quantity = value),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Feedback',
            children: [
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  CustomElevatedButton(
                    variant: ButtonVariant.tonal,
                    onPressed: () => CustomSnackBar.showSuccess(
                      context,
                      message: 'اتسجلت الدفعة',
                    ),
                    child: const Text('success'),
                  ),
                  CustomElevatedButton(
                    variant: ButtonVariant.tonal,
                    tone: AppTone.danger,
                    onPressed: () => CustomSnackBar.showError(
                      context,
                      message: l10n.genericError,
                    ),
                    child: const Text('error'),
                  ),
                  CustomElevatedButton(
                    variant: ButtonVariant.ghost,
                    onPressed: _openSheet,
                    child: const Text('sheet'),
                  ),
                ],
              ),
              CustomErrorView(message: l10n.genericError, onRetry: () {}),
              CustomEmptyView(title: l10n.emptyTitle),
            ],
          ),
          _Section(
            title: 'Containers',
            children: [
              const SectionCard(child: Text('SectionCard · كارت قسم')),
              CardContainer(
                onTap: () {},
                child: const Padding(
                  padding: EdgeInsetsDirectional.all(AppSpacing.s14),
                  child: Text('CardContainer · بيتاخد عليه tap'),
                ),
              ),
              const CardContainer(
                child: Padding(
                  padding: EdgeInsetsDirectional.all(AppSpacing.s14),
                  child: Text('CardContainer · من غير tap'),
                ),
              ),
              SizedBox(
                height: 140,
                child: CardContainer(
                  child: ScrollableCenter(
                    padding: const EdgeInsetsDirectional.all(AppSpacing.s14),
                    child: CustomEmptyView(title: l10n.emptyTitle),
                  ),
                ),
              ),
            ],
          ),
          _Section(
            title: 'Navigation',
            children: [
              CardContainer(
                child: CustomBottomNavBar(
                  currentIndex: _navIndex,
                  onDestinationTap: (index) =>
                      setState(() => _navIndex = index),
                ),
              ),
              PeriodNavigator(
                title: 'النهارده',
                subtitle: 'الجمعة 25 سبتمبر 2026',
                previousTooltip: l10n.previousDay,
                nextTooltip: l10n.nextDay,
                onPrevious: () {},
              ),
              PeriodNavigator(
                title: 'أسبوع 12 سبتمبر',
                subtitle: '12 سبتمبر – 18 سبتمبر 2026',
                previousTooltip: l10n.previousWeek,
                nextTooltip: l10n.nextWeek,
                onPrevious: () {},
                onNext: () {},
              ),
            ],
          ),
          _Section(
            title: 'Footer',
            children: [
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'واتساب',
                primaryIcon: AppIcons.whatsapp,
                primaryTone: AppTone.success,
                onSecondary: () {},
                secondaryLabel: 'مشاركة',
                secondaryIcon: AppIcons.share,
              ),
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ وإصدار الفاتورة',
                primaryIcon: AppIcons.sales,
                leading: const MoneyText(
                  Money.pounds(3190),
                  size: MoneySize.lg,
                ),
              ),
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ الفاتورة',
                primaryIcon: AppIcons.sales,
                leading: const MoneyText(
                  Money.pounds(3090),
                  size: MoneySize.lg,
                ),
                caption: Text(
                  'وفّر 100 ج.م',
                  style: TS.semi12.copyWith(
                    color: AppTone.success.colors.color,
                  ),
                ),
              ),
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ المنتج',
                isLoading: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s8,
      children: [
        SectionHeader(title: title),
        ...children,
      ],
    );
  }
}

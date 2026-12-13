import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/contact_picking.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_autocomplete_field.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_switch_tile.dart';
import '../../../core/widgets/callout_panel.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_numeric_input.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/phone_field.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../products/model/oil_change.dart';
import '../model/sale_line.dart';
import '../view_model/new_sale_cubit.dart';
import '../view_model/new_sale_state.dart';
import 'widgets/deferred_remainder_field.dart';
import 'widgets/reminder_choices.dart';
import 'widgets/reminder_text.dart';
import 'widgets/sale_line_card.dart';
import 'widgets/sale_line_sheet.dart';
import 'widgets/stock_shortage_sheet.dart';

class NewSaleView extends StatefulWidget {
  final PhonePick pickPhone;

  const NewSaleView({super.key, this.pickPhone = pickContactPhone});

  @override
  State<NewSaleView> createState() => _NewSaleViewState();
}

class _NewSaleViewState extends State<NewSaleView> {
  late final Map<SaleField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<NewSaleCubit>();
    _controllers = {
      for (final field in SaleField.values)
        if (field != SaleField.lines)
          field: TextEditingController(text: cubit.state.input[field]),
    };
    _controllers.forEach(
      (field, controller) => controller.addListener(
        () => cubit.fieldChanged(field, controller.text),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<NewSaleCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<NewSaleCubit, NewSaleState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (context, state) {
            switch (state.status) {
              case NewSaleStatus.saved:
                context.pushReplacement(
                  AppRoutes.invoicePath,
                  extra: state.savedId,
                );
              case NewSaleStatus.failed:
                CustomSnackBar.showError(
                  context,
                  message: state.failure?.localized(l10n) ?? l10n.genericError,
                );
              case NewSaleStatus.confirmShortage:
                _confirmShortage(state);
              case NewSaleStatus.loading ||
                  NewSaleStatus.loadFailed ||
                  NewSaleStatus.editing ||
                  NewSaleStatus.inProgress:
                break;
            }
          },
        ),
        BlocListener<NewSaleCubit, NewSaleState>(
          listenWhen: (previous, current) =>
              previous.input[SaleField.phone] != current.input[SaleField.phone],
          listener: _syncPhone,
        ),
      ],
      child: BlocBuilder<NewSaleCubit, NewSaleState>(
        buildWhen: (previous, current) => previous.status != current.status,
        builder: (context, state) => AppScaffold(
          title: l10n.newSale,
          subtitle: switch (state.day) {
            final day? => l10n.newSaleOnDay(
              AppFormat.date(day, context.locale),
            ),
            null => null,
          },
          actions: [
            CustomElevatedButton(
              variant: ButtonVariant.text,
              tone: AppTone.neutral,
              size: ButtonSize.compact,
              onPressed: () => context.pop(),
              child: Text(l10n.cancel),
            ),
          ],
          body: switch (state.status) {
            NewSaleStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            NewSaleStatus.loadFailed => ScrollableCenter(
              child: CustomErrorView(
                message: state.failure?.localized(l10n) ?? l10n.genericError,
                onRetry: cubit.start,
              ),
            ),
            _ => _form(l10n, cubit),
          },
          bottomBar: switch (state.status) {
            NewSaleStatus.loading || NewSaleStatus.loadFailed => null,
            _ => _footer(l10n, cubit),
          },
        ),
      ),
    );
  }

  Widget _form(AppLocalizations l10n, NewSaleCubit cubit) {
    return BlocBuilder<NewSaleCubit, NewSaleState>(
      buildWhen: (previous, current) =>
          previous.input != current.input ||
          previous.isDebt != current.isDebt ||
          previous.lines != current.lines ||
          previous.errors != current.errors ||
          previous.reminders != current.reminders,
      builder: (context, state) {
        final from = state.saleDay;
        final visits = state.visits;
        final due = state.remindFrom(from);
        return SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s12,
            children: [
              SectionCard(child: _customer(state, l10n, cubit)),
              SectionCard(child: _lines(state, l10n)),
              if (from != null)
                for (final MapEntry(key: kind, value: visit) in visits.entries)
                  SectionCard(
                    key: ValueKey(kind),
                    child: _reminder(
                      state,
                      l10n,
                      cubit,
                      kind,
                      changedOn: from,
                      grade: visit.grade,
                      remindOn: due[kind],
                      asksPhone:
                          due.isNotEmpty &&
                          kind == due.keys.last &&
                          state.asksReminderPhone,
                    ),
                  ),
              SectionCard(child: _payment(state, l10n, cubit)),
            ],
          ),
        );
      },
    );
  }

  Widget _customer(
    NewSaleState state,
    AppLocalizations l10n,
    NewSaleCubit cubit,
  ) {
    return AppAutocompleteField(
      label: l10n.newSaleCustomer,
      controller: _controller(SaleField.customerName),
      isRequired: true,
      prefix: const Icon(AppIcons.customers),
      optionsBuilder: (query) => state.customers.where(
        (customer) => AppAutocompleteField.matches(customer.name, query),
      ),
      displayString: (customer) => customer.name,
      onSelected: (customer) =>
          cubit.fieldChanged(SaleField.customerName, customer.name),
      errorText: _error(state, SaleField.customerName, l10n),
    );
  }

  Widget _lines(NewSaleState state, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s10,
      children: [
        SectionHeader(
          title: l10n.newSaleLinesHeader(state.lines.length),
          trailing: CustomElevatedButton(
            variant: ButtonVariant.text,
            size: ButtonSize.compact,
            icon: AppIcons.add,
            onPressed: _openLine,
            child: Text(l10n.newSaleAddLine),
          ),
        ),
        if (state.errors.containsKey(SaleField.lines))
          Text(
            l10n.newSaleNoLines,
            style: TS.regular11.copyWith(color: AppTone.danger.colors.color),
          ),
        for (final (index, line) in state.lines.indexed)
          SaleLineCard(
            line: line,
            shortage: state.shortageAt(index),
            onEdit: () => _openLine(initial: line, index: index),
          ),
      ],
    );
  }

  Widget _reminder(
    NewSaleState state,
    AppLocalizations l10n,
    NewSaleCubit cubit,
    OilKind kind, {
    required DateTime changedOn,
    required String grade,
    required DateTime? remindOn,
    required bool asksPhone,
  }) {
    final pick = state.pick(kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s8,
          children: [
            AppSwitchTile(
              title: kind.switchTitle(l10n),
              value: pick.on,
              onChanged: (on) => cubit.reminderToggled(kind, on),
            ),
            if (pick.on)
              ReminderChoices(
                span: pick.activeSpan(grade, kind: kind),
                onSpan: (span) => cubit.reminderSpanPicked(kind, span),
                remindOn: remindOn,
                pickedDay: pick.day,
                changedOn: changedOn,
                onDayPicked: (day) => cubit.reminderDayPicked(kind, day),
              ),
          ],
        ),
        if (asksPhone) _phone(l10n.reminderNoPhone),
      ],
    );
  }

  Widget _payment(
    NewSaleState state,
    AppLocalizations l10n,
    NewSaleCubit cubit,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        SectionHeader(
          title: l10n.newSalePayment,
          trailing: CustomSegmentedControl(
            compact: true,
            selected: state.isDebt,
            segments: [(false, l10n.newSaleCash), (true, l10n.newSaleDebt)],
            onSegmentChanged: cubit.paymentChanged,
          ),
        ),
        if (state.isDebt)
          CalloutPanel(
            tone: AppTone.warning,
            title: l10n.newSaleDebtDetails,
            child: _debt(state, l10n),
          ),
      ],
    );
  }

  Widget _debt(NewSaleState state, AppLocalizations l10n) {
    Widget row(List<Widget> fields) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s10,
      children: [for (final field in fields) Expanded(child: field)],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        row([
          CustomNumericInput(
            label: l10n.newSalePaidNow,
            controller: _controller(SaleField.paidNow),
            allowDecimal: false,
            suffix: l10n.currencySymbol,
            errorText: _error(state, SaleField.paidNow, l10n),
          ),
          DeferredRemainderField(
            label: l10n.newSaleRemaining,
            amount: state.remaining,
          ),
        ]),
        AppAutocompleteField(
          key: ValueKey(state.match?.id),
          label: l10n.newSalePlate,
          controller: _controller(SaleField.plate),
          isRequired: true,
          optionsBuilder: (query) => (state.match?.plates ?? <String>[]).where(
            (plate) => AppAutocompleteField.matches(plate, query),
          ),
          displayString: (plate) => plate,
          onSelected: (_) {},
          errorText: _error(state, SaleField.plate, l10n),
        ),
        if (state.match?.plates case final plates? when plates.isNotEmpty)
          ChoiceChips(
            label: l10n.newSaleEarlierPlates,
            options: [for (final plate in plates) (plate, plate)],
            selected: state.text(SaleField.plate),
            onSelected: (plate) => _controller(SaleField.plate).text = plate,
          ),
        _phone(l10n.newSaleNoPhone),
      ],
    );
  }

  Widget _phone(String warning) => PhoneField(
    controller: _controller(SaleField.phone),
    pick: widget.pickPhone,
    warning: warning,
  );

  Widget _footer(AppLocalizations l10n, NewSaleCubit cubit) {
    return BlocSelector<
      NewSaleCubit,
      NewSaleState,
      (bool, Money, Money, Money)
    >(
      selector: (state) =>
          (state.isBusy, state.listTotal, state.total, state.saving),
      builder: (context, footer) {
        final (busy, listTotal, total, saving) = footer;
        final muted = context.colorScheme.onSurfaceVariant;
        final discounted = saving.piasters > 0;
        return FormFooter(
          onPrimary: cubit.submit,
          primaryLabel: l10n.newSaleSave,
          primaryIcon: AppIcons.sales,
          isLoading: busy,
          leading: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (discounted)
                Text(
                  l10n.newSaleListTotal(AppFormat.money(listTotal)),
                  style: TS.regular11.copyWith(color: muted),
                ),
              Text(l10n.total, style: TS.regular12.copyWith(color: muted)),
              MoneyText(total, size: MoneySize.lg),
            ],
          ),
          caption: discounted
              ? Text(
                  l10n.newSaleSaving(AppFormat.money(saving)),
                  style: TS.semi12.copyWith(
                    color: AppTone.success.colors.color,
                  ),
                )
              : null,
        );
      },
    );
  }

  Future<void> _confirmShortage(NewSaleState state) async {
    final line = state.pending;
    final shortage = state.pendingShortage;
    if (line == null || shortage == null) return;
    final index = state.pendingIndex;
    final cubit = context.read<NewSaleCubit>();
    final confirmed = await showStockShortageSheet(context, shortage);
    if (!mounted) return;
    if (confirmed == true) {
      cubit.confirmShortage();
      return;
    }
    cubit.cancelShortage();
    await _openLine(initial: line, index: index);
  }

  Future<void> _openLine({SaleLine? initial, int? index}) async {
    final cubit = context.read<NewSaleCubit>();
    final lines = cubit.state.lines;
    final result = await showSaleLineSheet(
      context,
      products: cubit.state.products,
      earlierLines: lines.take(index ?? lines.length).toList(),
      initial: initial,
      editing: index != null,
    );
    if (!mounted) return;
    switch ((result, index)) {
      case (LineSaved(:final line), null):
        cubit.addLine(line);
      case (LineSaved(:final line), final at?):
        cubit.updateLine(at, line);
      case (LineRemoved(), final at?):
        cubit.removeLine(at);
    }
  }

  void _syncPhone(BuildContext context, NewSaleState state) {
    final text = state.input[SaleField.phone] ?? '';
    final controller = _controller(SaleField.phone);
    if (controller.text == text) return;
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  TextEditingController _controller(SaleField field) => _controllers[field]!;

  String? _error(NewSaleState state, SaleField field, AppLocalizations l10n) =>
      state.errors[field]?.localized(l10n);
}

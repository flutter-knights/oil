import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/contact_picking.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/widgets/app_autocomplete_field.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/field_label.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/phone_field.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../products/model/oil_change.dart';
import '../view_model/new_reminder_cubit.dart';
import '../view_model/new_reminder_state.dart';
import 'widgets/reminder_choices.dart';
import 'widgets/reminder_text.dart';

class NewReminderView extends StatefulWidget {
  final PhonePick pickPhone;

  const NewReminderView({super.key, this.pickPhone = pickContactPhone});

  @override
  State<NewReminderView> createState() => _NewReminderViewState();
}

class _NewReminderViewState extends State<NewReminderView> {
  late final Map<NewReminderField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<NewReminderCubit>();
    _controllers = {
      for (final field in NewReminderField.values)
        field: TextEditingController(text: cubit.state.input[field])
          ..addListener(
            () => cubit.fieldChanged(field, _controllers[field]!.text),
          ),
    };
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
    final cubit = context.read<NewReminderCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<NewReminderCubit, NewReminderState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (context, state) {
            switch (state.status) {
              case NewReminderStatus.saved:
                CustomSnackBar.showSuccess(
                  context,
                  message: l10n.newReminderSaved,
                );
                context.pop();
              case NewReminderStatus.failed:
                CustomSnackBar.showError(
                  context,
                  message: state.failure?.localized(l10n) ?? l10n.genericError,
                );
              default:
                break;
            }
          },
        ),
        BlocListener<NewReminderCubit, NewReminderState>(
          listenWhen: (previous, current) => previous.input != current.input,
          listener: (context, state) {
            for (final MapEntry(key: field, value: controller)
                in _controllers.entries) {
              final text = state.input[field] ?? '';
              if (controller.text == text) continue;
              controller.value = TextEditingValue(
                text: text,
                selection: TextSelection.collapsed(offset: text.length),
              );
            }
          },
        ),
      ],
      child: BlocBuilder<NewReminderCubit, NewReminderState>(
        buildWhen: (previous, current) => previous.status != current.status,
        builder: (context, state) => AppScaffold(
          title: l10n.newReminder,
          body: switch (state.status) {
            NewReminderStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            NewReminderStatus.loadFailed => ScrollableCenter(
              child: CustomErrorView(
                message: state.failure?.localized(l10n) ?? l10n.genericError,
                onRetry: cubit.start,
              ),
            ),
            _ => _form(l10n, cubit),
          },
          bottomBar: switch (state.status) {
            NewReminderStatus.loading || NewReminderStatus.loadFailed => null,
            _ => FormFooter(
              onPrimary: cubit.submit,
              primaryLabel: l10n.save,
              isLoading: state.isBusy,
            ),
          },
        ),
      ),
    );
  }

  Widget _form(AppLocalizations l10n, NewReminderCubit cubit) {
    return BlocBuilder<NewReminderCubit, NewReminderState>(
      buildWhen: (previous, current) =>
          previous.input != current.input ||
          previous.kind != current.kind ||
          previous.changedOn != current.changedOn ||
          previous.pick != current.pick ||
          previous.errors != current.errors,
      builder: (context, state) {
        final match = state.match;
        return SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s12,
            children: [
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s12,
                  children: [
                    AppAutocompleteField(
                      label: l10n.newSaleCustomer,
                      controller: _controllers[NewReminderField.customerName]!,
                      isRequired: true,
                      prefix: const Icon(AppIcons.customers),
                      optionsBuilder: (query) => state.customers.where(
                        (customer) =>
                            AppAutocompleteField.matches(customer.name, query),
                      ),
                      displayString: (customer) => customer.name,
                      onSelected: (customer) => cubit.fieldChanged(
                        NewReminderField.customerName,
                        customer.name,
                      ),
                      errorText: state.errors[NewReminderField.customerName]
                          ?.localized(l10n),
                    ),
                    PhoneField(
                      controller: _controllers[NewReminderField.phone]!,
                      pick: widget.pickPhone,
                      warning: l10n.reminderNoPhone,
                    ),
                    AppAutocompleteField(
                      key: ValueKey(match?.id),
                      label: l10n.newSalePlate,
                      controller: _controllers[NewReminderField.plate]!,
                      isOptional: true,
                      optionsBuilder: (query) =>
                          (match?.plates ?? const []).where(
                            (plate) =>
                                AppAutocompleteField.matches(plate, query),
                          ),
                      displayString: (plate) => plate,
                      onSelected: (_) {},
                    ),
                    if (match?.plates case final plates? when plates.isNotEmpty)
                      ChoiceChips(
                        label: l10n.newSaleEarlierPlates,
                        options: [for (final plate in plates) (plate, plate)],
                        selected: state.text(NewReminderField.plate),
                        onSelected: (plate) =>
                            _controllers[NewReminderField.plate]!.text = plate,
                      ),
                  ],
                ),
              ),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s12,
                  children: [
                    CustomSegmentedControl(
                      selected: state.kind,
                      segments: [
                        for (final kind in OilKind.values)
                          (kind, kind.label(l10n)),
                      ],
                      onSegmentChanged: cubit.kindChanged,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.s4,
                      children: [
                        FieldLabel(label: l10n.newReminderChangedOn),
                        CustomElevatedButton(
                          variant: ButtonVariant.tonal,
                          tone: AppTone.neutral,
                          icon: AppIcons.calendar,
                          onPressed: () =>
                              _pickChangeDay(context, cubit, state),
                          child: Text(
                            AppFormat.date(state.changedOn, context.locale),
                          ),
                        ),
                      ],
                    ),
                    ReminderChoices(
                      span: state.activeSpan,
                      onSpan: cubit.spanPicked,
                      remindOn: state.remindOn,
                      pickedDay: state.pick.day,
                      changedOn: state.changedOn,
                      onDayPicked: cubit.dayPicked,
                    ),
                    if (state.remindOn case final remindOn?)
                      Text(
                        reminderDueText(l10n, cubit.today, remindOn),
                        style: TS.semi14.copyWith(
                          color: context.colorScheme.onSurface,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickChangeDay(
    BuildContext context,
    NewReminderCubit cubit,
    NewReminderState state,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: state.changedOn,
      firstDate: cubit.firstChangeDay,
      lastDate: cubit.today,
      helpText: context.l10n.newReminderChangedOn,
    );
    if (picked != null) cubit.changedOnPicked(picked);
  }
}

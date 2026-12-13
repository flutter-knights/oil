import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/contact_picking.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_switch_tile.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/phone_field.dart';
import '../../model/reminder.dart';
import '../../view_model/reminder_cubit.dart';
import '../../view_model/reminder_state.dart';
import 'reminder_choices.dart';
import 'reminder_text.dart';

Future<bool> showReminderSheet(
  BuildContext context,
  ReminderTarget target, {
  PhonePick pickPhone = pickContactPhone,
}) async {
  final saved = await showAppBottomSheet<bool>(
    context: context,
    enableDrag: false,
    builder: (_) => BlocProvider(
      create: (_) => sl<ReminderCubit>()..start(target),
      child: _ReminderSheet(target: target, pickPhone: pickPhone),
    ),
  );
  return saved ?? false;
}

class _ReminderSheet extends StatefulWidget {
  final ReminderTarget target;
  final PhonePick pickPhone;

  const _ReminderSheet({required this.target, required this.pickPhone});

  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<_ReminderSheet> {
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ReminderCubit>();
    _phone = TextEditingController()
      ..addListener(() => cubit.phoneChanged(_phone.text));
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ReminderCubit>();
    return BlocListener<ReminderCubit, ReminderState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case ReminderStatus.saved:
            Navigator.of(context).pop(true);
          case ReminderStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case ReminderStatus.editing || ReminderStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<ReminderCubit, ReminderState>(
        buildWhen: (previous, current) =>
            previous.pick != current.pick || previous.isBusy != current.isBusy,
        builder: (context, state) => PopScope(
          canPop: !state.isBusy,
          child: AppBottomSheet(
            showHandle: false,
            title: widget.target.kind.sheetTitle(l10n),
            footer: FormFooter(
              decorated: false,
              onPrimary: cubit.save,
              primaryLabel: l10n.reminderSave,
              isLoading: state.isBusy,
              onSecondary: () => Navigator.of(context).pop(false),
              secondaryLabel: l10n.goBack,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s8,
                  children: [
                    AppSwitchTile(
                      title: widget.target.kind.switchTitle(l10n),
                      value: state.pick.on,
                      onChanged: cubit.toggled,
                    ),
                    if (state.pick.on)
                      ReminderChoices(
                        span: state.activeSpan,
                        onSpan: cubit.spanPicked,
                        remindOn: state.remindOn,
                        pickedDay: state.pick.day,
                        changedOn: widget.target.changedOn,
                        onDayPicked: cubit.dayPicked,
                      ),
                  ],
                ),
                if (state.needsPhone)
                  PhoneField(
                    controller: _phone,
                    pick: widget.pickPhone,
                    warning: l10n.reminderNoPhone,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

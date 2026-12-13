import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/contact_picking.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../products/model/oil_change.dart';
import '../../model/reminder.dart';
import '../../view_model/reminder_cubit.dart';
import '../../view_model/reminder_state.dart';
import 'phone_field.dart';
import 'reminder_choices.dart';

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
            title: switch (widget.target.kind) {
              OilKind.engine => l10n.reminderSheetTitle,
              OilKind.gearbox => l10n.reminderSheetTitleGearbox,
            },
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
                ReminderChoices(
                  kind: widget.target.kind,
                  on: state.pick.on,
                  onToggled: cubit.toggled,
                  span: state.activeSpan,
                  onSpan: cubit.spanPicked,
                  remindOn: state.remindOn,
                  pickedDay: state.pick.day,
                  changedOn: widget.target.changedOn,
                  onDayPicked: cubit.dayPicked,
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

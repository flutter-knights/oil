import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/card_container.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/message_settings.dart';
import '../../view_model/message_settings_cubit.dart';
import 'message_card.dart';
import 'message_text.dart';

Future<void> showMessageLineSheet(BuildContext context) {
  final cubit = context.read<MessageSettingsCubit>();
  return showAppBottomSheet<void>(
    context: context,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const _MessageLineSheet()),
  );
}

class _MessageLineSheet extends StatefulWidget {
  const _MessageLineSheet();

  @override
  State<_MessageLineSheet> createState() => _MessageLineSheetState();
}

class _MessageLineSheetState extends State<_MessageLineSheet> {
  late final TextEditingController _controller;
  @override
  void initState() {
    super.initState();
    final ar = lookupAppLocalizations(const Locale('ar'));
    _controller = TextEditingController(
      text: context.read<MessageSettingsCubit>().state.template(ar),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _insert() {
    final value = _controller.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;
    _controller.value = TextEditingValue(
      text: value.text.replaceRange(start, end, MessageSettings.amountTag),
      selection: TextSelection.collapsed(
        offset: start + MessageSettings.amountTag.length,
      ),
    );
  }

  void _save() {
    context.read<MessageSettingsCubit>().lineSaved(_controller.text);
    Navigator.of(context).pop();
  }

  void _reset() {
    context.read<MessageSettingsCubit>().lineReset();
    Navigator.of(context).pop();
  }

  String? _errorText(AppLocalizations l10n) =>
      switch (MessageSettings.lineError(_controller.text)) {
        BalanceLineError.empty => l10n.fieldRequired,
        BalanceLineError.missingAmount => l10n.fieldMissingAmount(
          MessageSettings.amountTag,
        ),
        null => null,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final custom = context.watch<MessageSettingsCubit>().state.balanceLine;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final error = _errorText(l10n);
        return AppBottomSheet(
          title: l10n.settingsMessageLine,
          footer: FormFooter(
            decorated: false,
            onPrimary: error == null ? _save : null,
            primaryLabel: l10n.save,
            onSecondary: custom == null ? null : _reset,
            secondaryLabel: l10n.messageLineReset,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s12,
            children: [
              CustomTextInput(
                label: l10n.settingsMessageLine,
                controller: _controller,
                helper: l10n.messageLineHelper(MessageSettings.amountTag),
                errorText: error,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(RegExp(r'[*\n]')),
                  LengthLimitingTextInputFormatter(
                    MessageSettings.maxLineLength,
                  ),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: CustomElevatedButton(
                  variant: ButtonVariant.tonal,
                  onPressed: _insert,
                  child: Text(l10n.messageLineInsert),
                ),
              ),
              Text(
                l10n.messageLinePreview,
                style: TS.semi12.copyWith(color: scheme.onSurfaceVariant),
              ),
              CardContainer(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
                  child: Text(
                    _controller.text.replaceAll(
                      MessageSettings.amountTag,
                      messageSampleAmount,
                    ),
                    style: TS.bold14.copyWith(color: scheme.onSurface),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

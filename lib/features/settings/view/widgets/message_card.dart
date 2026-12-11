import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/message_settings.dart';
import '../../view_model/message_settings_cubit.dart';
import 'message_line_sheet.dart';
import 'message_text.dart';

const messageSampleAmount = '6,840';

class MessageCard extends StatelessWidget {
  const MessageCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ar = lookupAppLocalizations(const Locale('ar'));
    final cubit = context.read<MessageSettingsCubit>();
    return BlocBuilder<MessageSettingsCubit, MessageSettings>(
      builder: (context, settings) {
        final off = !settings.onCash && !settings.onDebt;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s8,
          children: [
            SectionHeader(title: l10n.settingsMessage),
            DividedList(
              children: [
                _switch(
                  title: l10n.settingsMessageCash,
                  hint: l10n.settingsMessageHint,
                  value: settings.onCash,
                  onChanged: cubit.cashChanged,
                ),
                _switch(
                  title: l10n.settingsMessageDebt,
                  hint: l10n.settingsMessageHint,
                  value: settings.onDebt,
                  onChanged: cubit.debtChanged,
                ),
                AppListTile(
                  title: l10n.settingsMessageLine,
                  subtitle: off
                      ? l10n.settingsMessageLineOff
                      : settings.line(ar, messageSampleAmount),
                  showChevron: !off,
                  onTap: off ? null : () => showMessageLineSheet(context),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _switch({
    required String title,
    required String hint,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => MergeSemantics(
    child: AppListTile(
      title: title,
      subtitle: hint,
      trailing: Switch(value: value, onChanged: onChanged),
    ),
  );
}

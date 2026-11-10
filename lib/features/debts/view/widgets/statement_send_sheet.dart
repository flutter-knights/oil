import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/divided_list.dart';

typedef StatementChoice = ({bool full, String? plate});

Future<StatementChoice?> showStatementSendSheet(
  BuildContext context, {
  List<String> plates = const [],
}) {
  final l10n = context.l10n;
  return showAppBottomSheet<StatementChoice>(
    context: context,
    builder: (sheetContext) {
      void choose(StatementChoice choice) =>
          Navigator.of(sheetContext).pop(choice);
      return AppBottomSheet(
        title: l10n.whatsappSendTitle,
        icon: AppIcons.whatsapp,
        tone: AppTone.success,
        child: DividedList(
          children: [
            AppListTile(
              title: l10n.whatsappSendOpen,
              onTap: () => choose((full: false, plate: null)),
            ),
            if (plates.length > 1)
              for (final plate in plates)
                AppListTile(
                  title: l10n.statementPlateTitle(AppFormat.isolate(plate)),
                  onTap: () => choose((full: false, plate: plate)),
                ),
            AppListTile(
              title: l10n.whatsappSendFull,
              onTap: () => choose((full: true, plate: null)),
            ),
          ],
        ),
      );
    },
  );
}

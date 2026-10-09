import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/export_data.dart';
import '../../model/export_kind.dart';
import '../../view_model/export_cubit.dart';
import '../../view_model/export_state.dart';
import '../xlsx/export_sheets.dart';
import 'export_text.dart';

const xlsxMimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

class ExportCard extends StatelessWidget {
  const ExportCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<ExportCubit, ExportState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case ExportStatus.ready:
            _share(context, state.data!);
          case ExportStatus.failed:
            CustomSnackBar.showError(
              context,
              message:
                  state.failure?.localized(context.l10n) ??
                  context.l10n.genericError,
            );
          default:
            break;
        }
      },
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s12,
          children: [
            SectionHeader(title: context.l10n.exportTitle),
            const _ExportButtons(),
          ],
        ),
      ),
    );
  }

  Future<void> _share(BuildContext context, ExportData data) async {
    final cubit = context.read<ExportCubit>();
    final l10n = context.l10n;
    try {
      final file = exportFile(data, lookupAppLocalizations(const Locale('ar')));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(file.bytes, mimeType: xlsxMimeType)],
          fileNameOverrides: [file.name],
        ),
      );
    } catch (_) {
      if (context.mounted) {
        CustomSnackBar.showError(context, message: l10n.genericError);
      }
    }
    if (context.mounted) cubit.done();
  }
}

class _ExportButtons extends StatelessWidget {
  const _ExportButtons();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<ExportCubit, ExportState>(
      buildWhen: (previous, current) =>
          previous.isBusy != current.isBusy || previous.kind != current.kind,
      builder: (context, state) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final least = _leastButtonWidth(context);
          final columns = ((width + AppSpacing.s8) ~/ (least + AppSpacing.s8))
              .clamp(1, 3);
          final each = ((width - AppSpacing.s8 * (columns - 1)) / columns)
              .floorToDouble();
          return Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final kind in ExportKind.values)
                CustomElevatedButton(
                  width: each,
                  variant: ButtonVariant.tonal,
                  tone: AppTone.success,
                  size: ButtonSize.compact,
                  icon: AppIcons.spreadsheet,
                  isLoading: state.isBusy && state.kind == kind,
                  onPressed: state.isBusy
                      ? null
                      : () => context.read<ExportCubit>().export(kind),
                  child: Text(kind.label(l10n)),
                ),
            ],
          );
        },
      ),
    );
  }

  double _leastButtonWidth(BuildContext context) {
    final l10n = context.l10n;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widest = 0.0;
    for (final kind in ExportKind.values) {
      painter
        ..text = TextSpan(text: kind.label(l10n), style: TS.bold13)
        ..layout();
      widest = max(widest, painter.width);
    }
    painter.dispose();
    return (widest +
            CustomElevatedButton.iconSize +
            AppSpacing.s8 +
            AppSpacing.s16 * 2)
        .ceilToDouble();
  }
}

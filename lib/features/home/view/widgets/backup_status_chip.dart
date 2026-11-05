import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';

class BackupStatusChip extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const BackupStatusChip({super.key, required this.label, required this.onTap});

  @override
  State<BackupStatusChip> createState() => _BackupStatusChipState();
}

class _BackupStatusChipState extends State<BackupStatusChip> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final foreground = context.colorScheme.onPrimary;
    final radius = BorderRadius.circular(AppRadii.pill);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: FocusableActionDetector(
          onShowFocusHighlight: (focused) => setState(() => _focused = focused),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => widget.onTap(),
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                widthFactor: 1,
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: AppSpacing.s6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blue700,
                    borderRadius: radius,
                  ),
                  foregroundDecoration: _focused
                      ? BoxDecoration(
                          border: Border.all(color: foreground, width: 2),
                          borderRadius: radius,
                        )
                      : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.s6,
                    children: [
                      Icon(AppIcons.backup, size: 16, color: foreground),
                      Flexible(
                        child: Text(
                          widget.label,
                          style: TS.medium12.copyWith(color: foreground),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

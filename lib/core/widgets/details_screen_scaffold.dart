import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import 'custom_icon_button.dart';

class DetailsScreenScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget body;
  final Widget? bottomBar;

  const DetailsScreenScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    required this.body,
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: subtitle == null ? null : 70,
        titleSpacing: canPop ? AppSpacing.s8 : AppSpacing.s16,
        actionsPadding: const EdgeInsetsDirectional.only(end: AppSpacing.s16),
        title: Row(
          spacing: AppSpacing.s4,
          children: [
            if (canPop)
              CustomIconButton(
                icon: AppIcons.back,
                style: CustomIconButtonStyle.outlined,
                size: 34,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TS.regular12.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: actions,
      ),
      body: SafeArea(top: false, bottom: bottomBar == null, child: body),
      bottomNavigationBar: bottomBar,
    );
  }
}

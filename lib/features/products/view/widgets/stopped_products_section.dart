import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../../../core/widgets/section_header.dart';
import '../../model/product.dart';
import 'product_text.dart';

class StoppedProductsSection extends StatefulWidget {
  final List<Product> stopped;
  final ValueChanged<Product> onReactivate;

  const StoppedProductsSection({
    super.key,
    required this.stopped,
    required this.onReactivate,
  });

  @override
  State<StoppedProductsSection> createState() => _StoppedProductsSectionState();
}

class _StoppedProductsSectionState extends State<StoppedProductsSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final languageCode = Localizations.localeOf(context).languageCode;
    return AnimatedSize(
      duration: Durations.short4,
      alignment: AlignmentDirectional.topStart,
      child: DividedList(
        header: MergeSemantics(
          child: Semantics(
            button: true,
            expanded: _expanded,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s2,
                  children: [
                    SectionHeader(
                      title: l10n.stoppedProducts,
                      badge: CustomBadge(
                        text: '${widget.stopped.length}',
                        tone: AppTone.neutral,
                      ),
                      trailing: Icon(
                        _expanded ? AppIcons.collapse : AppIcons.expand,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      l10n.stoppedProductsHint,
                      style: TS.regular12.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        children: [
          if (_expanded)
            for (final product in widget.stopped)
              AppListTile(
                title: product.title(l10n),
                subtitle: l10n.stoppedOn(
                  AppFormat.dayMonth(product.stoppedAt!, languageCode),
                ),
                trailing: CustomElevatedButton(
                  variant: ButtonVariant.tonal,
                  size: ButtonSize.compact,
                  onPressed: () => widget.onReactivate(product),
                  child: Text(l10n.reactivate),
                ),
              ),
        ],
      ),
    );
  }
}

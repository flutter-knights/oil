import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/app_locales.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/manager/locale/locale_cubit.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/details_screen_scaffold.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/section_card.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DetailsScreenScaffold(
      title: l10n.navSettings,
      body: ListView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
        children: [
          SectionCard(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.s12,
              runSpacing: AppSpacing.s8,
              children: [
                Text(
                  l10n.settingsLanguage,
                  style: TS.semi14.copyWith(
                    color: context.colorScheme.onSurface,
                  ),
                ),
                CustomSegmentedControl<Locale>(
                  compact: true,
                  selected: context.watch<LocaleCubit>().state,
                  segments: [
                    (AppLocales.arabic, l10n.languageArabic),
                    (AppLocales.english, l10n.languageEnglish),
                  ],
                  onSegmentChanged: (locale) =>
                      context.read<LocaleCubit>().setLocale(locale),
                ),
              ],
            ),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: AppSpacing.s12),
            DividedList(
              children: [
                AppListTile(
                  title: l10n.settingsGallery,
                  onTap: () => context.push(AppRoutes.galleryPath),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

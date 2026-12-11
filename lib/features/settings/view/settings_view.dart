import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/app_locales.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/manager/locale/locale_cubit.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_badge.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../model/shop_settings.dart';
import '../view_model/settings_cubit.dart';
import '../view_model/settings_state.dart';
import 'widgets/message_card.dart';
import 'widgets/shop_sheet.dart';

class SettingsView extends StatelessWidget {
  final List<Widget> extraCards;

  const SettingsView({super.key, this.extraCards = const []});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SettingsCubit>();
    return AppScaffold(
      title: l10n.navSettings,
      body: BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (previous, current) =>
            previous is SettingsLoaded &&
            current is SettingsLoaded &&
            previous.write != current.write,
        listener: (context, state) {
          if (state case SettingsLoaded(
            write: SettingsWrite.failed,
            :final writeFailure,
          )) {
            CustomSnackBar.showError(
              context,
              message: writeFailure?.localized(l10n) ?? l10n.genericError,
            );
          }
        },
        child: BlocBuilder<SettingsCubit, SettingsState>(
          buildWhen: (previous, current) =>
              current is! SettingsLoaded ||
              previous.settings != current.settings,
          builder: (context, state) => switch (state) {
            SettingsLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
            SettingsError(:final failure) => ScrollableCenter(
              child: CustomErrorView(
                message: failure.localized(l10n),
                onRetry: cubit.watch,
              ),
            ),
            SettingsLoaded(:final settings) => _SettingsBody(
              settings: settings,
              extraCards: extraCards,
            ),
          },
        ),
      ),
    );
  }
}

class _SettingsBody extends StatelessWidget {
  final ShopSettings settings;
  final List<Widget> extraCards;

  const _SettingsBody({required this.settings, required this.extraCards});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final phone = settings.shopPhone;
    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      children: [
        DividedList(
          children: [
            AppListTile(
              title: l10n.settingsShop,
              subtitle: phone == null
                  ? settings.shopName
                  : l10n.settingsShopSubtitle(
                      AppFormat.isolate(settings.shopName),
                      AppFormat.isolate(phone),
                    ),
              trailing: CustomBadge(
                text: l10n.settingsOnInvoice,
                tone: AppTone.info,
              ),
              onTap: () => _editShop(context),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        DividedList(
          children: [
            _labelled(
              Text(
                l10n.settingsLanguage,
                style: TS.semi14.copyWith(color: scheme.onSurface),
              ),
              CustomSegmentedControl(
                compact: true,
                selected: context.watch<LocaleCubit>().state,
                segments: [
                  (AppLocales.arabic, l10n.languageArabic),
                  (AppLocales.english, l10n.languageEnglish),
                ],
                onSegmentChanged: (locale) =>
                    context.read<LocaleCubit>().setLocale(locale),
              ),
            ),
            MergeSemantics(
              child: AppListTile(
                title: l10n.settingsCurrency,
                subtitle: l10n.settingsCurrencyValue,
              ),
            ),
            _labelled(
              MergeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.s2,
                  children: [
                    Text(
                      l10n.settingsMinSealed,
                      style: TS.semi14.copyWith(color: scheme.onSurface),
                    ),
                    Text(
                      l10n.settingsMinSealedHint,
                      style: TS.regular12.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              QuantityStepper(
                semanticLabel: l10n.settingsMinSealed,
                value: settings.defaultMinSealed,
                max: SettingsCubit.maxDefaultMinSealed,
                onChanged: context.read<SettingsCubit>().setDefaultMinSealed,
              ),
            ),
          ],
        ),
        for (final card in extraCards) ...[
          const SizedBox(height: AppSpacing.s12),
          card,
        ],
        const SizedBox(height: AppSpacing.s12),
        const MessageCard(),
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
    );
  }

  Widget _labelled(Widget label, Widget control) => Padding(
    padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.s10),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.s12,
      runSpacing: AppSpacing.s8,
      children: [label, control],
    ),
  );

  Future<void> _editShop(BuildContext context) async {
    final saved = await showShopSheet(context, settings: settings);
    if (saved == true && context.mounted) {
      CustomSnackBar.showSuccess(context, message: context.l10n.shopSaved);
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_radii.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/app_locales.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/manager/locale/locale_cubit.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.navHome, style: TS.bold19),
        actions: const [
          _LanguageToggle(),
          SizedBox(width: 16),
        ],
      ),
      body: Center(
        child: Text(context.l10n.appTitle, style: TS.bold20),
      ),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        border: Border.all(color: context.colorScheme.outline),
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Segment(
            label: context.l10n.languageEnglish,
            locale: AppLocales.english,
            selected: !context.isArabic,
          ),
          _Segment(
            label: context.l10n.languageArabic,
            locale: AppLocales.arabic,
            selected: context.isArabic,
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final Locale locale;
  final bool selected;

  const _Segment({
    required this.label,
    required this.locale,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.read<LocaleCubit>().setLocale(locale),
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: selected ? context.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.segment),
        ),
        child: Text(
          label,
          style: TS.bold13.copyWith(
            color: selected
                ? context.colorScheme.onPrimary
                : context.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

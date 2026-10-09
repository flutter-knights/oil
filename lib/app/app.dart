import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants/app_locales.dart';
import '../core/constants/locale_info.dart';
import '../core/di/dependency_injection.dart';
import '../core/presentation/manager/locale/locale_cubit.dart';
import '../features/settings/view_model/settings_cubit.dart';
import '../l10n/gen/app_localizations.dart';
import 'routes/app_router.dart';
import 'theme/light_theme.dart';

class OilApp extends StatelessWidget {
  const OilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<LocaleCubit>()),
        BlocProvider.value(value: sl<SettingsCubit>()),
      ],
      child: const _OilAppView(),
    );
  }
}

class _OilAppView extends StatelessWidget {
  const _OilAppView();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      locale: context.watch<LocaleCubit>().state,
      supportedLocales: AppLocales.all,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: lightTheme,
      routerConfig: AppRouter.router,
    );
  }
}

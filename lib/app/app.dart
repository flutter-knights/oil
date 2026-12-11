import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants/app_locales.dart';
import '../core/constants/locale_info.dart';
import '../core/di/dependency_injection.dart';
import '../core/presentation/manager/locale/locale_cubit.dart';
import '../features/backup/view/widgets/backup_keep_alive.dart';
import '../features/backup/view_model/backup_cubit.dart';
import '../features/reminders/view_model/reminders_cubit.dart';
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
        BlocProvider.value(value: sl<BackupCubit>()),
        BlocProvider.value(value: sl<RemindersCubit>()),
      ],
      child: const _OilAppView(),
    );
  }
}

class _OilAppView extends StatefulWidget {
  const _OilAppView();

  @override
  State<_OilAppView> createState() => _OilAppViewState();
}

class _OilAppViewState extends State<_OilAppView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final backup = context.read<BackupCubit>();
    final reminders = context.read<RemindersCubit>();
    _lifecycle = AppLifecycleListener(
      onPause: backup.appPaused,
      onResume: () {
        backup.appResumed();
        reminders.refreshDay();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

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
      builder: (context, child) => BackupKeepAlive(child: child!),
    );
  }
}

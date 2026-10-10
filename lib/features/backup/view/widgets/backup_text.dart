import '../../../../core/presentation/utils/relative_day.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';

String backupWhen(
  AppLocalizations l10n,
  String languageCode,
  DateTime at, {
  required DateTime today,
}) => l10n.backupDayTime(
  relativeDay(l10n, languageCode, at, today: today),
  AppFormat.time(at, languageCode),
);

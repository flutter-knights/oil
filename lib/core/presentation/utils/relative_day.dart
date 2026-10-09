import 'package:flutter/material.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../utils/app_format.dart';

String relativeDay(
  AppLocalizations l10n,
  String languageCode,
  DateTime day, {
  required DateTime today,
}) => DateUtils.isSameDay(day, today)
    ? l10n.dayToday
    : DateUtils.isSameDay(day, DateUtils.addDaysToDate(today, -1))
    ? l10n.dayYesterday
    : AppFormat.dayMonth(day, languageCode);

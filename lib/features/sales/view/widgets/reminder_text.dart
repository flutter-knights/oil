import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/reminder.dart';

extension ReminderText on Reminder {
  String? get plateText {
    final text = plate?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  String get oilLabel {
    final label = '$oilBrand $oilGrade'.trim();
    return label.isEmpty ? '' : AppFormat.isolate(label);
  }

  String message(AppLocalizations ar, String shopName) {
    final who = AppFormat.isolate(name);
    final shop = AppFormat.isolate(shopName);
    final date = AppFormat.dayMonth(changedOn, 'ar');
    final car = plateText;
    return car == null
        ? ar.reminderMessageFirstNoPlate(who, shop, date)
        : ar.reminderMessageFirst(who, shop, AppFormat.isolate(car), date);
  }

  String dueText(AppLocalizations l10n, DateTime today) {
    final days = daysBetween(today, remindOn);
    return switch (days) {
      0 => l10n.reminderDueToday,
      1 => l10n.reminderDueTomorrow,
      > 1 => l10n.reminderDueIn(days),
      _ => l10n.reminderOverdue(-days),
    };
  }
}

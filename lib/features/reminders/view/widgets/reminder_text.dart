import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../products/model/oil_change.dart';
import '../../model/reminders.dart';

const _daysInMonth = 30.44;

extension ReminderText on Reminder {
  int get months => (daysUntil(due, since ?? lastVisit) / _daysInMonth).round();

  String message(AppLocalizations ar, String shopName) {
    final who = AppFormat.isolate(name);
    final shop = AppFormat.isolate(shopName);
    final month = AppFormat.month(lastVisit, 'ar');
    final car = plate == null ? null : AppFormat.isolate(plate!);
    return switch ((isSecond, car)) {
      (false, final car?) => ar.reminderMessageFirst(who, shop, car, month),
      (false, null) => ar.reminderMessageFirstNoPlate(who, shop, month),
      (true, final car?) => ar.reminderMessageSecond(who, shop, car, month),
      (true, null) => ar.reminderMessageSecondNoPlate(who, shop, month),
    };
  }
}

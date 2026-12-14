import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../products/model/oil_change.dart';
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
    return kind.message(ar, who, shop, plateText, date);
  }

  String dueText(AppLocalizations l10n, DateTime today) =>
      reminderDueText(l10n, today, remindOn);
}

extension OilKindText on OilKind {
  String switchTitle(AppLocalizations l10n) => switch (this) {
    OilKind.engine => l10n.reminderSwitch,
    OilKind.gearbox => l10n.reminderSwitchGearbox,
  };

  String sheetTitle(AppLocalizations l10n) => switch (this) {
    OilKind.engine => l10n.reminderSheetTitle,
    OilKind.gearbox => l10n.reminderSheetTitleGearbox,
  };

  String nextTitle(AppLocalizations l10n) => switch (this) {
    OilKind.engine => l10n.reminderNextTitle,
    OilKind.gearbox => l10n.reminderNextTitleGearbox,
  };

  String label(AppLocalizations l10n) => switch (this) {
    OilKind.engine => l10n.reminderKindEngine,
    OilKind.gearbox => l10n.reminderKindGearbox,
  };

  String? tag(AppLocalizations l10n) => switch (this) {
    OilKind.engine => null,
    OilKind.gearbox => l10n.reminderGearboxTag,
  };

  String whatsappNext(AppLocalizations ar, String day) => switch (this) {
    OilKind.engine => ar.whatsappNextChange(day),
    OilKind.gearbox => ar.whatsappNextGearboxChange(day),
  };

  String message(
    AppLocalizations ar,
    String who,
    String shop,
    String? plate,
    String date,
  ) => switch ((this, plate)) {
    (OilKind.engine, null) => ar.reminderMessageFirstNoPlate(who, shop, date),
    (OilKind.engine, final car?) => ar.reminderMessageFirst(
      who,
      shop,
      AppFormat.isolate(car),
      date,
    ),
    (OilKind.gearbox, null) => ar.reminderMessageGearboxNoPlate(
      who,
      shop,
      date,
    ),
    (OilKind.gearbox, final car?) => ar.reminderMessageGearbox(
      who,
      shop,
      AppFormat.isolate(car),
      date,
    ),
  };
}

String reminderDueText(
  AppLocalizations l10n,
  DateTime today,
  DateTime remindOn,
) {
  final days = daysBetween(today, remindOn);
  return switch (days) {
    0 => l10n.reminderDueToday,
    1 => l10n.reminderDueTomorrow,
    > 1 => l10n.reminderDueIn(days),
    _ => l10n.reminderOverdue(-days),
  };
}

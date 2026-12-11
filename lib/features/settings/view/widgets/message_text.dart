import '../../../../l10n/gen/app_localizations.dart';
import '../../model/message_settings.dart';

extension MessageSettingsText on MessageSettings {
  String template(AppLocalizations ar) =>
      balanceLine ?? ar.whatsappBalanceLine(MessageSettings.amountTag);

  String line(AppLocalizations ar, String amount) =>
      template(ar).replaceAll(MessageSettings.amountTag, amount);
}

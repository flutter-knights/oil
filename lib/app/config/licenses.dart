import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/LUCIDE_LICENSE.txt');
    yield LicenseEntryWithLineBreaks(const ['Lucide'], text);
  });
}

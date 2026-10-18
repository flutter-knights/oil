import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/constants/assets_dir.dart';

void registerLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(
      AssetsDir.fontsDir('LUCIDE_LICENSE.txt'),
    );
    yield LicenseEntryWithLineBreaks(const ['Lucide'], text);
  });
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(
      AssetsDir.fontsDir('FONT_AWESOME_LICENSE.txt'),
    );
    yield LicenseEntryWithLineBreaks(const ['Font Awesome'], text);
  });
}

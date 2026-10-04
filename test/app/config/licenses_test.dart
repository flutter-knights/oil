import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/config/licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the Lucide licence is registered', () async {
    LicenseRegistry.reset();
    registerLicenses();

    final entries = await LicenseRegistry.licenses.toList();
    final lucide = entries.singleWhere(
      (entry) => entry.packages.contains('Lucide'),
    );

    expect(
      lucide.paragraphs.map((paragraph) => paragraph.text).join('\n'),
      contains('ISC License'),
    );
  });
}

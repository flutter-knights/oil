import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:oil/main.dart' as entrypoint;

void main() {
  test('main.dart compiles and links on the VM (non-web) target', () {
    expect(entrypoint.main, isNotNull);
  });

  // Guards the first line of `main()`: if this ever throws off the web, every
  // Android/iOS/macOS/Windows/Linux launch crashes on startup.
  test('usePathUrlStrategy is a no-op off the web target', () {
    expect(usePathUrlStrategy, returnsNormally);
  });
}

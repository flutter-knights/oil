import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:oil/main.dart' as entrypoint;

void main() {
  test('main.dart compiles and links on the VM (non-web) target', () {
    expect(entrypoint.main, isNotNull);
  });

  test('usePathUrlStrategy is a no-op off the web target', () {
    expect(usePathUrlStrategy, returnsNormally);
  });
}

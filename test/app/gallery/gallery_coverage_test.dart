import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every kit widget has a gallery section', () {
    final kit = Directory('lib/core/widgets')
        .listSync()
        .whereType<File>()
        .map((file) => file.uri.pathSegments.last)
        .where((name) => name.endsWith('.dart'))
        .map((name) => name.substring(0, name.length - 5))
        .toSet();

    expect(kit, isNotEmpty);

    final gallery = File(
      'lib/app/gallery/gallery_view.dart',
    ).readAsStringSync();
    final shown = RegExp(
      r"core/widgets/([a-z_]+)\.dart",
    ).allMatches(gallery).map((match) => match.group(1)!).toSet();

    expect(
      kit.difference(shown),
      isEmpty,
      reason:
          'widgets.md requires a gallery section for every kit widget. '
          'Add one to lib/app/gallery/gallery_view.dart, or move the widget '
          'out of lib/core/widgets/ if it does not belong to the kit.',
    );
  });
}

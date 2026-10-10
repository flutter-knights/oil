import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/color_scheme.dart';

import '../../support/contrast.dart';

void main() {
  const scheme = lightColorScheme;
  final textPairs = {
    'onPrimary on primary': (scheme.onPrimary, scheme.primary),
    'onPrimaryContainer on primaryContainer': (
      scheme.onPrimaryContainer,
      scheme.primaryContainer,
    ),
    'onSecondary on secondary': (scheme.onSecondary, scheme.secondary),
    'onSecondaryContainer on secondaryContainer': (
      scheme.onSecondaryContainer,
      scheme.secondaryContainer,
    ),
    'onTertiary on tertiary': (scheme.onTertiary, scheme.tertiary),
    'onTertiaryContainer on tertiaryContainer': (
      scheme.onTertiaryContainer,
      scheme.tertiaryContainer,
    ),
    'onError on error': (scheme.onError, scheme.error),
    'onErrorContainer on errorContainer': (
      scheme.onErrorContainer,
      scheme.errorContainer,
    ),
    'onSurface on surface': (scheme.onSurface, scheme.surface),
    'onSurface on surfaceContainer': (
      scheme.onSurface,
      scheme.surfaceContainer,
    ),
    'onSurfaceVariant on surface': (scheme.onSurfaceVariant, scheme.surface),
    'onSurfaceVariant on surfaceContainer': (
      scheme.onSurfaceVariant,
      scheme.surfaceContainer,
    ),
    'primary on surfaceContainer': (scheme.primary, scheme.surfaceContainer),
    'error on surfaceContainer': (scheme.error, scheme.surfaceContainer),
    'onPrimary on blue700, home\'s backup pill': (
      scheme.onPrimary,
      AppColors.blue700,
    ),
  };

  group('every text colour role meets WCAG AA (4.5:1)', () {
    for (final MapEntry(key: name, value: (foreground, background))
        in textPairs.entries) {
      test(name, () {
        expect(
          contrastRatio(foreground, background),
          greaterThanOrEqualTo(4.5),
          reason:
              'WCAG AA floor adopted in issue #3, where the darker shades '
              'are awaiting the Figma owner. Resolve it there before '
              'restoring a Figma-exact colour that fails this.',
        );
      });
    }
  });

  group('control boundaries meet WCAG 1.4.11 (3:1)', () {
    test('outline on a card', () {
      expect(
        contrastRatio(scheme.outline, scheme.surfaceContainer),
        greaterThanOrEqualTo(3.0),
      );
    });

    test('outline on the page', () {
      expect(
        contrastRatio(scheme.outline, scheme.surface),
        greaterThanOrEqualTo(3.0),
      );
    });
  });
}

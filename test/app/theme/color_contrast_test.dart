import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/color_scheme.dart';

double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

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
}

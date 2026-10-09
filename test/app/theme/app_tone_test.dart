import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/app/theme/color_scheme.dart';

import '../../support/contrast.dart';

void main() {
  for (final tone in AppTone.values) {
    group(tone.name, () {
      final colors = tone.colors;

      test('its text colour reads on white and on the page', () {
        expect(
          contrastRatio(colors.color, AppColors.white),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(colors.color, AppColors.grey050),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('its container text reads on its container', () {
        expect(
          contrastRatio(colors.onContainer, colors.container),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('onSolid reads on its solid fill', () {
        expect(
          contrastRatio(colors.onSolid, colors.solid),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('its colour shows as a graphic on its container', () {
        expect(
          contrastRatio(colors.color, colors.container),
          greaterThanOrEqualTo(3),
        );
      });
    });
  }

  test('tones agree with the Material roles they overlap', () {
    const scheme = lightColorScheme;
    expect(AppTone.info.colors.solid, scheme.primary);
    expect(AppTone.info.colors.container, scheme.primaryContainer);
    expect(AppTone.info.colors.onContainer, scheme.onPrimaryContainer);
    expect(AppTone.success.colors.solid, scheme.tertiary);
    expect(AppTone.success.colors.container, scheme.tertiaryContainer);
    expect(AppTone.success.colors.onContainer, scheme.onTertiaryContainer);
    expect(AppTone.danger.colors.solid, scheme.error);
    expect(AppTone.danger.colors.container, scheme.errorContainer);
    expect(AppTone.danger.colors.onContainer, scheme.onErrorContainer);
    expect(AppTone.neutral.colors.border, scheme.outlineVariant);
  });
}

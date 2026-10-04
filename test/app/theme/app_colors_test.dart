import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_radii.dart';
import 'package:oil/app/theme/color_scheme.dart';

void main() {
  test('palette matches the Figma design', () {
    expect(AppColors.blue700, const Color(0xFF1360D8));
    expect(AppColors.blue600, const Color(0xFF1F6FEB));
    expect(AppColors.blue100, const Color(0xFFE8F0FE));
    expect(AppColors.blue050, const Color(0xFFD6E4FF));
    expect(AppColors.grey950, const Color(0xFF111827));
    expect(AppColors.grey500, const Color(0xFF6B7280));
    expect(AppColors.grey200, const Color(0xFFE5E7EB));
    expect(AppColors.grey050, const Color(0xFFF5F7FA));
    expect(AppColors.white, const Color(0xFFFFFFFF));
    expect(AppColors.red700, const Color(0xFFC42020));
    expect(AppColors.red600, const Color(0xFFDC2626));
    expect(AppColors.red050, const Color(0xFFFDECEC));
    expect(AppColors.grey400, const Color(0xFF858C99));
    expect(AppColors.red200, const Color(0xFFF6C4C4));
    expect(AppColors.green700, const Color(0xFF15803D));
    expect(AppColors.green050, const Color(0xFFE8F5EC));
    expect(AppColors.amber700, const Color(0xFFB45309));
    expect(AppColors.amber050, const Color(0xFFFFF7E6));
    expect(AppColors.amber200, const Color(0xFFF3D9A4));
  });

  test('colour scheme maps the palette onto Material roles', () {
    expect(lightColorScheme.brightness, Brightness.light);
    expect(lightColorScheme.primary, AppColors.blue600);
    expect(lightColorScheme.onPrimary, AppColors.white);
    expect(lightColorScheme.primaryContainer, AppColors.blue100);
    expect(lightColorScheme.onPrimaryContainer, AppColors.blue700);
    expect(lightColorScheme.onSecondaryContainer, AppColors.blue700);
    expect(lightColorScheme.error, AppColors.red600);
    expect(lightColorScheme.errorContainer, AppColors.red050);
    expect(lightColorScheme.onErrorContainer, AppColors.red700);
    expect(lightColorScheme.tertiary, AppColors.green700);
    expect(lightColorScheme.tertiaryContainer, AppColors.green050);
    expect(lightColorScheme.onTertiaryContainer, AppColors.grey950);
    expect(lightColorScheme.surface, AppColors.grey050);
    expect(lightColorScheme.onSurface, AppColors.grey950);
    expect(lightColorScheme.onSurfaceVariant, AppColors.grey500);
    expect(lightColorScheme.outline, AppColors.grey400);
    expect(lightColorScheme.outlineVariant, AppColors.grey200);
  });

  test('page background is distinct from card surface', () {
    expect(lightColorScheme.surface, AppColors.grey050);
    expect(lightColorScheme.surfaceContainerLowest, AppColors.white);
    expect(
      lightColorScheme.surface,
      isNot(lightColorScheme.surfaceContainerLowest),
    );
  });

  testWidgets('context.colorScheme reads the ambient scheme', (tester) async {
    const foreign = ColorScheme.light(primary: Color(0xFFAA00AA));
    late ColorScheme captured;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(colorScheme: foreign),
        home: Builder(
          builder: (context) {
            captured = context.colorScheme;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(captured.primary, const Color(0xFFAA00AA));
    expect(captured.primary, isNot(AppColors.blue600));
  });

  test('radii match the design', () {
    expect(AppRadii.segment, 8.0);
    expect(AppRadii.field, 10.0);
    expect(AppRadii.button, 12.0);
    expect(AppRadii.card, 14.0);
    expect(AppRadii.pill, 999.0);
  });
}

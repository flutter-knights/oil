import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_spacing.dart';

void main() {
  test('spacing uses the values the design uses', () {
    expect(
      [
        AppSpacing.s2,
        AppSpacing.s4,
        AppSpacing.s6,
        AppSpacing.s8,
        AppSpacing.s10,
        AppSpacing.s12,
        AppSpacing.s14,
        AppSpacing.s16,
        AppSpacing.s20,
      ],
      [2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 20.0],
    );
  });
}

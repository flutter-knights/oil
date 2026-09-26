import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/section_card.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('pads its child by 14 inside the themed card', (tester) async {
    const child = Key('child');
    await tester.pumpWidget(
      testApp(
        const SectionCard(child: SizedBox(key: child, width: 100, height: 20)),
        locale: const Locale('en'),
      ),
    );

    expect(
      tester.getTopLeft(find.byKey(child)) -
          tester.getTopLeft(find.byType(Card)),
      const Offset(14, 14),
    );
  });
}

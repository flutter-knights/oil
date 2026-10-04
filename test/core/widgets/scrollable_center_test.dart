import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/scrollable_center.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('centres its child in a scrollable that fills the viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 300,
          height: 400,
          child: ScrollableCenter(child: Text('فاضي')),
        ),
      ),
    );

    final box = tester.getRect(find.byType(ScrollableCenter));
    expect(tester.getCenter(find.text('فاضي')).dy, closeTo(box.center.dy, 1));
    expect(
      tester
          .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
          .physics,
      isA<AlwaysScrollableScrollPhysics>(),
    );
  });
}

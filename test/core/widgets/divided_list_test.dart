import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/divided_list.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('separates its rows with dividers', (tester) async {
    await tester.pumpWidget(
      testApp(const DividedList(children: [Text('أ'), Text('ب'), Text('ج')])),
    );

    expect(find.byType(Divider), findsNWidgets(2));
    expect(find.byType(Card), findsOneWidget);
  });
}

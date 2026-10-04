import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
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

  testWidgets('each row is read on its own', (tester) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 328,
          child: DividedList(
            children: [
              AppListTile(title: 'Row one'),
              AppListTile(title: 'Row two'),
            ],
          ),
        ),
      ),
    );

    expect(tester.getSemantics(find.text('Row one')).label, 'Row one');
  });

  testWidgets('a header sits above the rows with no divider under it', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 328,
          child: DividedList(
            header: Text('قرب يخلص'),
            children: [Text('أ'), Text('ب')],
          ),
        ),
      ),
    );

    expect(find.byType(Divider), findsOneWidget);
    final header = tester.getBottomLeft(find.text('قرب يخلص')).dy;
    final divider = tester.getTopLeft(find.byType(Divider)).dy;
    final first = tester.getTopLeft(find.text('أ')).dy;
    expect(header, lessThanOrEqualTo(first));
    expect(first, lessThan(divider));
  });
}

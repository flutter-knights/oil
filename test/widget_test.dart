import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/features/home/view/home_view.dart';

void main() {
  testWidgets('boots at the home route', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsOneWidget);
  });
}

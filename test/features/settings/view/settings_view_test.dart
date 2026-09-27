import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
import 'package:oil/features/settings/view/settings_view.dart';

import '../../../support/hydrated_storage_stub.dart';
import '../../../support/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);
  setUp(installHydratedStorageStub);

  for (final locale in testLocales) {
    final label = locale.languageCode == 'ar' ? 'اللغة' : 'Language';

    for (final textScale in [1.3, 2.0]) {
      testWidgets(
        '${locale.languageCode} ${textScale}x: the language label keeps its words',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(320, 640));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final cubit = LocaleCubit();
          addTearDown(cubit.close);
          await tester.pumpWidget(
            BlocProvider.value(
              value: cubit,
              child: testApp(
                const SettingsView(),
                locale: locale,
                framed: false,
                textScale: textScale,
              ),
            ),
          );

          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(label),
          );
          expect(
            paragraph.size.width,
            greaterThanOrEqualTo(
              paragraph.getMaxIntrinsicWidth(double.infinity) - 0.01,
            ),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

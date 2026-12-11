import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/settings/model/message_settings.dart';
import 'package:oil/features/settings/view_model/message_settings_cubit.dart';

import '../../../support/hydrated_storage_stub.dart';

void main() {
  setUp(installHydratedStorageStub);

  test('starts with both switches on and the default line', () {
    expect(MessageSettingsCubit().state, const MessageSettings());
  });

  test('flips each switch on its own', () {
    final cubit = MessageSettingsCubit()
      ..cashChanged(false)
      ..debtChanged(false)
      ..debtChanged(true);

    expect(cubit.state, const MessageSettings(onCash: false));
  });

  test('saves a trimmed line that holds the amount tag', () {
    final cubit = MessageSettingsCubit()..lineSaved('  حسابك {owed} ج.م ');

    expect(cubit.state.balanceLine, 'حسابك {owed} ج.م');
  });

  test('ignores a line without the tag or an empty one', () {
    final cubit = MessageSettingsCubit()
      ..lineSaved('حسابك {owed} ج.م')
      ..lineSaved('حسابك')
      ..lineSaved('   ');

    expect(cubit.state.balanceLine, 'حسابك {owed} ج.م');
  });

  test('resets the line to the default', () {
    final cubit = MessageSettingsCubit()
      ..lineSaved('حسابك {owed} ج.م')
      ..lineReset();

    expect(cubit.state.balanceLine, isNull);
  });

  test('remembers its choices across a restart', () {
    MessageSettingsCubit()
      ..cashChanged(false)
      ..lineSaved('حسابك {owed} ج.م');

    expect(
      MessageSettingsCubit().state,
      const MessageSettings(onCash: false, balanceLine: 'حسابك {owed} ج.م'),
    );
  });
}

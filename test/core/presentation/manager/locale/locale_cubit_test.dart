import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';

import '../../../../support/hydrated_storage_stub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('initial state', () {
    test('seeds Arabic when nothing is stored', () {
      installHydratedStorageStub();

      expect(LocaleCubit().state, AppLocales.arabic);
    });

    test('restores a stored English locale', () {
      installHydratedStorageStub({
        'LocaleCubit': {'code': 'en'},
      });

      expect(LocaleCubit().state, AppLocales.english);
    });

    test('a stored unsupported locale falls back to Arabic', () {
      installHydratedStorageStub({
        'LocaleCubit': {'code': 'fr'},
      });

      expect(LocaleCubit().state, AppLocales.fallback);
    });

    test('a malformed payload falls back to Arabic without throwing', () {
      installHydratedStorageStub({
        'LocaleCubit': {'code': 42},
      });

      expect(LocaleCubit().state, AppLocales.fallback);
    });

    test('an empty payload falls back to Arabic', () {
      installHydratedStorageStub({'LocaleCubit': <String, dynamic>{}});

      expect(LocaleCubit().state, AppLocales.fallback);
    });
  });

  test('storage key survives the type name changing', () {
    installHydratedStorageStub();

    expect(LocaleCubit().storagePrefix, 'LocaleCubit');
    expect(_RenamedLocaleCubit().storagePrefix, 'LocaleCubit');
  });

  group('setLocale', () {
    test('emits and persists a supported locale', () async {
      final storage = installHydratedStorageStub();
      final cubit = LocaleCubit();

      final emitted = <Locale>[];
      cubit.stream.listen(emitted.add);

      cubit.setLocale(AppLocales.english);
      await Future.delayed(Duration.zero);

      expect(cubit.state, AppLocales.english);
      expect(emitted, [AppLocales.english]);
      expect(storage.read('LocaleCubit'), {'code': 'en'});
    });

    test('ignores an unsupported locale', () async {
      installHydratedStorageStub();
      final cubit = LocaleCubit();

      cubit.setLocale(const Locale('fr'));
      await Future.delayed(Duration.zero);

      expect(cubit.state, AppLocales.arabic);
    });

    test('emits nothing when the locale is unchanged', () async {
      installHydratedStorageStub();
      final cubit = LocaleCubit();

      final emitted = <Locale>[];
      cubit.stream.listen(emitted.add);

      cubit.setLocale(AppLocales.arabic);
      await Future.delayed(Duration.zero);

      expect(emitted, isEmpty);
    });
  });
}

class _RenamedLocaleCubit extends LocaleCubit {}

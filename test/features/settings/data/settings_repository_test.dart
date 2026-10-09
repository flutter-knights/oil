import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/settings/data/settings_local_data_source.dart';
import 'package:oil/features/settings/data/settings_repository.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/settings.dart';

class _MockSource extends Mock implements SettingsLocalDataSource {}

final _settings = sampleSettings();

final _sqlite = SqliteException(
  extendedResultCode: 275,
  message: 'CHECK constraint failed',
);

Matcher _failed<T>() => isA<Left<Failure, T>>().having(
  (left) => left.fold((failure) => failure, (_) => null),
  'failure',
  isA<DatabaseFailure>(),
);

void main() {
  late _MockSource source;
  late SettingsRepository repository;

  setUp(() {
    source = _MockSource();
    repository = SettingsRepository(local: source);
  });

  test('watch passes the settings and turns errors into Lefts', () {
    final settings = StreamController<ShopSettings>();
    when(() => source.watch()).thenAnswer((_) => settings.stream);
    final guarded = repository.watch();
    settings
      ..add(_settings)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        Right<Failure, ShopSettings>(_settings),
        _failed<ShopSettings>(),
        emitsDone,
      ]),
    );
  });

  test('get returns the settings or a failure', () async {
    when(() => source.get()).thenAnswer((_) async => _settings);

    expect(await repository.get(), Right<Failure, ShopSettings>(_settings));

    when(() => source.get()).thenThrow(_sqlite);

    expect(await repository.get(), _failed<ShopSettings>());
  });

  test('updateShop passes the three fields and returns unit', () async {
    when(
      () => source.updateShop(
        name: 'زيوت التحرير',
        phone: '01000000000',
        address: 'شارع التحرير، الجيزة',
      ),
    ).thenAnswer((_) async {});

    expect(
      await repository.updateShop(
        name: 'زيوت التحرير',
        phone: '01000000000',
        address: 'شارع التحرير، الجيزة',
      ),
      const Right<Failure, Unit>(unit),
    );
  });

  test('a failed updateShop is a DatabaseFailure', () async {
    when(() => source.updateShop(name: 'زيوت التحرير')).thenThrow(_sqlite);

    expect(await repository.updateShop(name: 'زيوت التحرير'), _failed<Unit>());
  });

  test('updateDefaultMinSealed returns unit or a failure', () async {
    when(() => source.updateDefaultMinSealed(5)).thenAnswer((_) async {});
    when(() => source.updateDefaultMinSealed(-1)).thenThrow(_sqlite);

    expect(
      await repository.updateDefaultMinSealed(5),
      const Right<Failure, Unit>(unit),
    );
    expect(await repository.updateDefaultMinSealed(-1), _failed<Unit>());
  });
}

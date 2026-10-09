import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/features/settings/data/settings_local_data_source.dart';
import 'package:oil/features/settings/model/shop_settings.dart';

import '../../../support/settings.dart';

const _seeded = ShopSettings(
  shopName: 'محل الجنزوري للزيوت',
  defaultMinSealed: 3,
);

void main() {
  late AppDatabase db;
  late SettingsLocalDataSource source;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    source = SettingsLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  test('a fresh database reads the seeded settings', () async {
    expect(await source.get(), _seeded);
    expect(await source.watch().first, _seeded);
  });

  test('updateShop writes the name, the phone and the address', () async {
    await source.updateShop(
      name: 'زيوت التحرير',
      phone: '01000000000',
      address: 'شارع التحرير، الجيزة',
    );

    expect(await source.get(), sampleSettings());
  });

  test('updateShop without a phone or an address clears them', () async {
    await source.updateShop(
      name: 'زيوت التحرير',
      phone: '01000000000',
      address: 'شارع التحرير، الجيزة',
    );
    await source.updateShop(name: 'زيوت التحرير');

    expect(
      await source.get(),
      sampleSettings(shopPhone: null, shopAddress: null),
    );
  });

  test('each write leaves the other columns as they are', () async {
    await source.updateDefaultMinSealed(5);

    expect(
      await source.get(),
      const ShopSettings(shopName: 'محل الجنزوري للزيوت', defaultMinSealed: 5),
    );

    await source.updateShop(name: 'زيوت التحرير', phone: '01000000000');

    expect(
      await source.get(),
      sampleSettings(shopAddress: null, defaultMinSealed: 5),
    );
  });

  test('watch re-emits after each write', () async {
    final settings = StreamIterator(source.watch());
    addTearDown(settings.cancel);

    expect(await settings.moveNext(), isTrue);
    expect(settings.current, _seeded);

    await source.updateShop(
      name: 'زيوت التحرير',
      phone: '01000000000',
      address: 'شارع التحرير، الجيزة',
    );

    expect(await settings.moveNext(), isTrue);
    expect(settings.current, sampleSettings());

    await source.updateDefaultMinSealed(0);

    expect(await settings.moveNext(), isTrue);
    expect(settings.current, sampleSettings(defaultMinSealed: 0));
  });
}

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../model/shop_settings.dart';

class SettingsLocalDataSource {
  final AppDatabase db;

  const SettingsLocalDataSource({required this.db});

  Stream<ShopSettings> watch() =>
      db.select(db.settings).watchSingle().map(_toSettings);

  Future<ShopSettings> get() =>
      db.select(db.settings).getSingle().then(_toSettings);

  Future<void> updateShop({
    required String name,
    String? phone,
    String? address,
  }) {
    return db
        .update(db.settings)
        .write(
          SettingsCompanion(
            shopName: Value(name),
            shopPhone: Value(phone),
            shopAddress: Value(address),
          ),
        );
  }

  Future<void> updateDefaultMinSealed(int value) {
    return db
        .update(db.settings)
        .write(SettingsCompanion(defaultMinSealed: Value(value)));
  }

  ShopSettings _toSettings(SettingsRow row) => ShopSettings(
    shopName: row.shopName,
    shopPhone: row.shopPhone,
    shopAddress: row.shopAddress,
    defaultMinSealed: row.defaultMinSealed,
  );
}

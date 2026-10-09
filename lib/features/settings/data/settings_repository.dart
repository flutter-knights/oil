import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../model/shop_settings.dart';
import 'settings_local_data_source.dart';

class SettingsRepository {
  final SettingsLocalDataSource local;

  const SettingsRepository({required this.local});

  Stream<Either<Failure, ShopSettings>> watch() => guardStream(local.watch);

  Future<Either<Failure, ShopSettings>> get() => guard(local.get);

  Future<Either<Failure, Unit>> updateShop({
    required String name,
    String? phone,
    String? address,
  }) => guard(
    () => local
        .updateShop(name: name, phone: phone, address: address)
        .then((_) => unit),
  );

  Future<Either<Failure, Unit>> updateDefaultMinSealed(int value) =>
      guard(() => local.updateDefaultMinSealed(value).then((_) => unit));
}

import 'package:mocktail/mocktail.dart';
import 'package:oil/features/settings/data/settings_repository.dart';
import 'package:oil/features/settings/model/shop_settings.dart';

ShopSettings sampleSettings({
  String shopName = 'زيوت التحرير',
  String? shopPhone = '01000000000',
  String? shopAddress = 'شارع التحرير، الجيزة',
  int defaultMinSealed = 3,
}) => ShopSettings(
  shopName: shopName,
  shopPhone: shopPhone,
  shopAddress: shopAddress,
  defaultMinSealed: defaultMinSealed,
);

class MockSettingsRepository extends Mock implements SettingsRepository {}

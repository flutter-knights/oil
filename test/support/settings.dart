import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/features/settings/data/settings_repository.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';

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

class FakeSettingsCubit extends Cubit<SettingsState> implements SettingsCubit {
  FakeSettingsCubit(super.initialState);

  var watches = 0;
  final steps = <int>[];

  @override
  SettingsRepository get repository => throw UnimplementedError();

  @override
  void watch() => watches++;

  @override
  Future<void> setDefaultMinSealed(int value) async => steps.add(value);

  void push(SettingsState state) => emit(state);
}

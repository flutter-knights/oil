import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../data/settings_repository.dart';
import '../model/shop_settings.dart';
import 'shop_state.dart';

class ShopCubit extends Cubit<ShopState> {
  final SettingsRepository repository;

  ShopCubit({required this.repository}) : super(const ShopState());

  void start(ShopSettings settings) => emit(
    ShopState(
      name: settings.shopName,
      phone: settings.shopPhone ?? '',
      address: settings.shopAddress ?? '',
    ),
  );

  void nameChanged(String text) {
    if (state.name == text) return;
    emit(state.copyWith(name: text, error: () => null));
  }

  void phoneChanged(String text) {
    if (state.phone == text) return;
    emit(state.copyWith(phone: text));
  }

  void addressChanged(String text) {
    if (state.address == text) return;
    emit(state.copyWith(address: text));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final name = state.name.trim();
    if (name.isEmpty) {
      emit(
        state.copyWith(
          error: () => FieldError.required,
          status: ShopStatus.editing,
        ),
      );
      return;
    }
    final phone = state.phone.trim();
    final address = state.address.trim();
    emit(state.copyWith(status: ShopStatus.inProgress));
    final result = await repository.updateShop(
      name: name,
      phone: phone.isEmpty ? null : phone,
      address: address.isEmpty ? null : address,
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) =>
            state.copyWith(status: ShopStatus.failed, failure: () => failure),
        (_) => state.copyWith(status: ShopStatus.saved),
      ),
    );
  }
}

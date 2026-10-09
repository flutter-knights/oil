import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../data/settings_repository.dart';
import '../model/shop_settings.dart';
import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  static const maxDefaultMinSealed = 99;

  final SettingsRepository repository;
  StreamSubscription<Either<Failure, ShopSettings>>? _subscription;
  SettingsWrite _write = SettingsWrite.idle;
  Failure? _writeFailure;

  SettingsCubit({required this.repository}) : super(const SettingsLoading());

  void watch() {
    final previous = _subscription;
    _subscription = repository.watch().listen((result) {
      if (isClosed) return;
      result.fold(
        (failure) => emit(SettingsError(failure: failure)),
        _emitLoaded,
      );
    });
    previous?.cancel();
  }

  Future<void> setDefaultMinSealed(int value) async {
    final settings = state.settings;
    if (settings == null ||
        value == settings.defaultMinSealed ||
        value < 0 ||
        value > maxDefaultMinSealed) {
      return;
    }
    _setWrite(SettingsWrite.inProgress);
    final result = await repository.updateDefaultMinSealed(value);
    if (isClosed) return;
    result.fold(
      (failure) => _setWrite(SettingsWrite.failed, failure),
      (_) => _setWrite(SettingsWrite.idle),
    );
  }

  void _setWrite(SettingsWrite write, [Failure? failure]) {
    _write = write;
    _writeFailure = failure;
    final settings = state.settings;
    if (settings != null) _emitLoaded(settings);
  }

  void _emitLoaded(ShopSettings settings) {
    emit(
      SettingsLoaded(
        settings: settings,
        write: _write,
        writeFailure: _writeFailure,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

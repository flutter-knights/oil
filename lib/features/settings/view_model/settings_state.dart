import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/shop_settings.dart';

enum SettingsWrite { idle, inProgress, failed }

sealed class SettingsState extends Equatable {
  const SettingsState();

  ShopSettings? get settings => null;

  @override
  List<Object?> get props => const [];
}

final class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

final class SettingsLoaded extends SettingsState {
  @override
  final ShopSettings settings;
  final SettingsWrite write;
  final Failure? writeFailure;

  const SettingsLoaded({
    required this.settings,
    this.write = SettingsWrite.idle,
    this.writeFailure,
  });

  @override
  List<Object?> get props => [settings, write, writeFailure];
}

final class SettingsError extends SettingsState {
  final Failure failure;

  const SettingsError({required this.failure});

  @override
  List<Object?> get props => [failure];
}

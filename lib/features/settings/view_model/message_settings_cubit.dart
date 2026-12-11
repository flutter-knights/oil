import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../model/message_settings.dart';

class MessageSettingsCubit extends HydratedCubit<MessageSettings> {
  MessageSettingsCubit() : super(const MessageSettings());

  @override
  String get storagePrefix => 'MessageSettingsCubit';

  void cashChanged(bool on) => emit(state.copyWith(onCash: on));

  void debtChanged(bool on) => emit(state.copyWith(onDebt: on));

  void lineSaved(String line) {
    final text = line.trim();
    if (MessageSettings.lineError(text) != null) return;
    emit(state.copyWith(balanceLine: () => text));
  }

  void lineReset() => emit(state.copyWith(balanceLine: () => null));

  @override
  MessageSettings? fromJson(Map<String, dynamic> json) =>
      MessageSettings.fromJson(json);

  @override
  Map<String, dynamic>? toJson(MessageSettings state) => state.toJson();
}

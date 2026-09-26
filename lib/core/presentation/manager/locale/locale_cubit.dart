import 'dart:ui';

import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../../../constants/app_locales.dart';

class LocaleCubit extends HydratedCubit<Locale> {
  LocaleCubit() : super(AppLocales.fallback);

  @override
  String get storagePrefix => 'LocaleCubit';

  void setLocale(Locale locale) {
    if (isClosed) return;
    if (!AppLocales.all.contains(locale)) return;
    if (locale == state) return;
    emit(locale);
  }

  @override
  Locale? fromJson(Map<String, dynamic> json) {
    final code = json['code'];
    if (code is! String || !AppLocales.isSupported(code)) return null;
    return Locale(code);
  }

  @override
  Map<String, dynamic>? toJson(Locale state) => {'code': state.languageCode};
}

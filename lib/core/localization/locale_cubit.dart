import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'locale_state.dart';

/// Cubit that manages the app locale and persists it via a callback.
class LocaleCubit extends Cubit<LocaleState> {
  LocaleCubit({
    required Locale initialLocale,
    required Future<void> Function(Locale) onSave,
  })  : _onSave = onSave,
        super(LocaleState(locale: initialLocale));

  final Future<void> Function(Locale) _onSave;

  Future<void> setLocale(Locale locale) async {
    emit(LocaleState(locale: locale));
    await _onSave(locale);
  }
}

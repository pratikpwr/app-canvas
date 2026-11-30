import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'theme_state.dart';

/// Manages the app [ThemeMode] and persists it via a callback.
class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit({
    required ThemeMode initialThemeMode,
    required this._onSave,
  })  : super(ThemeState(themeMode: initialThemeMode));

  final Future<void> Function(ThemeMode) _onSave;

  Future<void> setThemeMode(ThemeMode mode) async {
    emit(ThemeState(themeMode: mode));
    await _onSave(mode);
  }
}

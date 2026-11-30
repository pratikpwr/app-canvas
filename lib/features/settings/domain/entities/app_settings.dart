import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class AppSettings extends Equatable {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.locale = const Locale('en'),
    this.analyticsGranted = false,
  });

  final ThemeMode themeMode;
  final Locale locale;
  final bool analyticsGranted;

  AppSettings copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool? analyticsGranted,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      analyticsGranted: analyticsGranted ?? this.analyticsGranted,
    );
  }

  @override
  List<Object?> get props => [themeMode, locale, analyticsGranted];
}

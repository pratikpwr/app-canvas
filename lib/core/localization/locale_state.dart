part of 'locale_cubit.dart';

/// State for [LocaleCubit].
final class LocaleState {
  const LocaleState({required this.locale});

  final Locale locale;

  LocaleState copyWith({Locale? locale}) =>
      LocaleState(locale: locale ?? this.locale);
}

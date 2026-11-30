// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Canvas';

  @override
  String get home => 'Home';

  @override
  String get settings => 'Settings';

  @override
  String get theme => 'Theme';

  @override
  String get language => 'Language';

  @override
  String get themeSystem => 'System Default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get login => 'Login';

  @override
  String get logout => 'Logout';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork => 'No internet connection.';

  @override
  String get errorServer => 'Server error. Please try again later.';

  @override
  String get retry => 'Retry';

  @override
  String get emptyStateTitle => 'Nothing here yet';

  @override
  String get emptyStateMessage => 'Check back later.';

  @override
  String get loading => 'Loading…';

  @override
  String get welcomeTitle => 'Welcome to Canvas';

  @override
  String get welcomeSubtitle => 'Build your own mini apps with an AI agent.';

  @override
  String get analyticsConsent =>
      'Help improve this app by sharing anonymous usage data.';

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get canvasEmptyTitle => 'Your canvas is empty';

  @override
  String get canvasEmptyMessage => 'Ask the agent to build your first mini app.';

  @override
  String get aiModel => 'AI model';

  @override
  String get aiModelSubtitle => 'Provider, model and API key';
}

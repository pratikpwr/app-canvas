// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'कैनवस';

  @override
  String get home => 'होम';

  @override
  String get settings => 'सेटिंग्स';

  @override
  String get theme => 'थीम';

  @override
  String get language => 'भाषा';

  @override
  String get themeSystem => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get themeLight => 'लाइट';

  @override
  String get themeDark => 'डार्क';

  @override
  String get login => 'लॉगिन';

  @override
  String get logout => 'लॉगआउट';

  @override
  String get email => 'ईमेल';

  @override
  String get password => 'पासवर्ड';

  @override
  String get errorGeneric => 'कुछ गलत हो गया। कृपया दोबारा कोशिश करें।';

  @override
  String get errorNetwork => 'इंटरनेट कनेक्शन नहीं है।';

  @override
  String get errorServer => 'सर्वर त्रुटि। बाद में पुनः प्रयास करें।';

  @override
  String get retry => 'पुनः प्रयास';

  @override
  String get emptyStateTitle => 'अभी कुछ नहीं है';

  @override
  String get emptyStateMessage => 'बाद में जांचें।';

  @override
  String get loading => 'लोड हो रहा है…';

  @override
  String get welcomeTitle => 'कैनवस में आपका स्वागत है';

  @override
  String get welcomeSubtitle => 'AI एजेंट के साथ अपने मिनी ऐप बनाएं।';

  @override
  String get analyticsConsent =>
      'अनाम उपयोग डेटा साझा करके इस ऐप को बेहतर बनाने में मदद करें।';

  @override
  String get accept => 'स्वीकार करें';

  @override
  String get decline => 'अस्वीकार करें';

  @override
  String get canvasEmptyTitle => 'आपका कैनवस खाली है';

  @override
  String get canvasEmptyMessage => 'अपना पहला मिनी ऐप बनाने के लिए एजेंट से कहें।';

  @override
  String get aiModel => 'AI मॉडल';

  @override
  String get aiModelSubtitle => 'प्रोवाइडर, मॉडल और API कुंजी';
}

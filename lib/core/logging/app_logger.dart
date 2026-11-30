import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

import 'package:app/core/monitoring/crash_reporter.dart';

/// Application-wide structured logger.
///
/// Debug/verbose output is only emitted in debug builds. Production builds
/// log `warning` and above.
class AppLogger {
  AppLogger({required this.crashReporter})
      : _logger = Logger(
          printer: PrettyPrinter(
            methodCount: 2,
            errorMethodCount: 8,
            lineLength: 120,
          ),
          level: kDebugMode ? Level.debug : Level.warning,
        );

  final Logger _logger;
  final CrashReporter crashReporter;

  void debug(String message, {Object? error, StackTrace? stackTrace}) {
    _logger.d(message, error: error, stackTrace: stackTrace);
  }

  void info(String message, {Object? error, StackTrace? stackTrace}) {
    _logger.i(message, error: error, stackTrace: stackTrace);
    crashReporter.addBreadcrumb(message, category: 'info');
  }

  void warning(String message, {Object? error, StackTrace? stackTrace}) {
    _logger.w(message, error: error, stackTrace: stackTrace);
    crashReporter.addBreadcrumb(message, category: 'warning');
  }

  void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _logger.e(message, error: error, stackTrace: stackTrace);
    if (error != null) {
      crashReporter.captureException(error, stackTrace);
    }
  }
}

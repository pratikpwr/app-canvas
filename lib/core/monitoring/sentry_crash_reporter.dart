import 'package:sentry_flutter/sentry_flutter.dart';

import 'package:app/core/monitoring/crash_reporter.dart';

/// Sentry-backed [CrashReporter].
class SentryCrashReporter implements CrashReporter {
  const SentryCrashReporter({required String dsn}) : _dsn = dsn;

  final String _dsn;

  @override
  Future<void> init() async {
    await SentryFlutter.init(
      (options) {
        options
          ..dsn = _dsn
          ..tracesSampleRate = 0.2
          ..sendDefaultPii = false;
      },
    );
  }

  @override
  void captureException(Object exception, StackTrace? stackTrace) {
    Sentry.captureException(exception, stackTrace: stackTrace)
        .ignore();
  }

  @override
  void addBreadcrumb(String message, {String? category}) {
    Sentry.addBreadcrumb(
      Breadcrumb(message: message, category: category ?? 'app'),
    ).ignore();
  }

  @override
  void setUser({required String id, String? email}) {
    Sentry.configureScope(
      (scope) => scope.setUser(SentryUser(id: id, email: email)),
    );
  }

  @override
  void clearUser() {
    Sentry.configureScope((scope) => scope.setUser(null));
  }
}

import 'package:app/core/monitoring/crash_reporter.dart';

/// No-op [CrashReporter]. Used by default and in dev when Sentry is disabled.
class NoopCrashReporter implements CrashReporter {
  const NoopCrashReporter();

  @override
  Future<void> init() async {}

  @override
  void captureException(Object exception, StackTrace? stackTrace) {}

  @override
  void addBreadcrumb(String message, {String? category}) {}

  @override
  void setUser({required String id, String? email}) {}

  @override
  void clearUser() {}
}

/// Contract for crash reporting / error monitoring.
///
/// Two concrete implementations exist:
/// - [NoopCrashReporter] — default (no-op, no data leaves the device).
/// - [SentryCrashReporter] — active only when [AppConfig.enableSentry] is true
///   and a valid DSN is provided.
abstract interface class CrashReporter {
  Future<void> init();
  void captureException(Object exception, StackTrace? stackTrace);
  void addBreadcrumb(String message, {String? category});
  void setUser({required String id, String? email});
  void clearUser();
}

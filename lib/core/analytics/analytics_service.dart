/// Contract for analytics event tracking.
///
/// Default implementation: [ConsoleAnalyticsService] (logs to console).
/// Replace with Firebase Analytics, Mixpanel, Amplitude, etc. by registering
/// a different implementation in the DI container.
abstract interface class AnalyticsService {
  void logEvent(String name, {Map<String, Object?>? parameters});
  void logScreenView(String screenName);
  void setUserId(String? userId);
  void setUserProperty({required String name, required String? value});
}

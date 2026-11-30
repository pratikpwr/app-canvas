/// Manages user privacy consent (GDPR / iOS ATT).
///
/// Analytics and Sentry are no-ops until [grantAnalytics] is called.
/// Persist consent decisions to [SharedPreferences] by providing a concrete
/// implementation — the interface is intentionally thin so any persistence
/// layer can be used.
abstract interface class ConsentService {
  bool get analyticsGranted;
  bool get crashReportingGranted;

  Future<void> grantAnalytics();
  Future<void> revokeAnalytics();

  Future<void> grantCrashReporting();
  Future<void> revokeCrashReporting();
}

/// In-memory implementation used before persisted settings are loaded and
/// as a fallback when no concrete implementation is registered.
class InMemoryConsentService implements ConsentService {
  bool _analyticsGranted = false;
  bool _crashReportingGranted = false;

  @override
  bool get analyticsGranted => _analyticsGranted;

  @override
  bool get crashReportingGranted => _crashReportingGranted;

  @override
  Future<void> grantAnalytics() async => _analyticsGranted = true;

  @override
  Future<void> revokeAnalytics() async => _analyticsGranted = false;

  @override
  Future<void> grantCrashReporting() async => _crashReportingGranted = true;

  @override
  Future<void> revokeCrashReporting() async => _crashReportingGranted = false;
}

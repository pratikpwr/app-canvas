import 'package:app/core/analytics/analytics_service.dart';
import 'package:app/core/logging/app_logger.dart';

/// Console-only [AnalyticsService]. Logs events via [AppLogger].
///
/// This is the default implementation — no data leaves the device.
class ConsoleAnalyticsService implements AnalyticsService {
  const ConsoleAnalyticsService({required this.logger});

  final AppLogger logger;

  @override
  void logEvent(String name, {Map<String, Object?>? parameters}) {
    logger.info('[Analytics] event: $name, params: $parameters');
  }

  @override
  void logScreenView(String screenName) {
    logger.info('[Analytics] screen: $screenName');
  }

  @override
  void setUserId(String? userId) {
    logger.info('[Analytics] userId: $userId');
  }

  @override
  void setUserProperty({required String name, required String? value}) {
    logger.info('[Analytics] property $name = $value');
  }
}

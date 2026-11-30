import 'package:flutter/widgets.dart';

import 'package:app/core/analytics/analytics_service.dart';
import 'package:app/core/consent/consent_service.dart';

/// [NavigatorObserver] that tracks screen views via [AnalyticsService].
///
/// Only fires when the user has granted analytics consent.
class AnalyticsRouteObserver extends NavigatorObserver {
  AnalyticsRouteObserver({
    required AnalyticsService analyticsService,
    required ConsentService consentService,
  })  : _analytics = analyticsService,
        _consent = consentService;

  final AnalyticsService _analytics;
  final ConsentService _consent;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _trackScreen(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute != null) _trackScreen(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (previousRoute != null) _trackScreen(previousRoute);
  }

  void _trackScreen(Route<dynamic> route) {
    if (!_consent.analyticsGranted) return;
    final name = route.settings.name ?? route.runtimeType.toString();
    _analytics.logScreenView(name);
  }
}

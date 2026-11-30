import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/core/logging/app_logger.dart';
import 'package:app/core/monitoring/crash_reporter.dart';

/// Global [BlocObserver] that routes every transition, event, and error
/// through [AppLogger] and the active [CrashReporter].
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver({
    required this.logger,
    required this.crashReporter,
  });

  final AppLogger logger;
  final CrashReporter crashReporter;

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    logger.debug('BLoC created: ${bloc.runtimeType}');
  }

  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    logger.debug('${bloc.runtimeType} ← $event');
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    logger.debug(
      '${bloc.runtimeType}: ${change.currentState} → ${change.nextState}',
    );
  }

  @override
  void onTransition(
    Bloc<dynamic, dynamic> bloc,
    Transition<dynamic, dynamic> transition,
  ) {
    super.onTransition(bloc, transition);
    crashReporter.addBreadcrumb(
      '${bloc.runtimeType}: ${transition.event} '
      '→ ${transition.nextState.runtimeType}',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    logger.error(
      'Error in ${bloc.runtimeType}',
      error: error,
      stackTrace: stackTrace,
    );
    crashReporter.captureException(error, stackTrace);
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    super.onClose(bloc);
    logger.debug('BLoC closed: ${bloc.runtimeType}');
  }
}

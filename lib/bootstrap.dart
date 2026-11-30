import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:app/app/app.dart';
import 'package:app/core/config/app_config.dart';
import 'package:app/core/di/injection_container.dart';
import 'package:app/core/notifications/notification_service.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/agent/presentation/pages/agent_chat_page.dart';
import 'package:app/features/mini_apps/data/samples/sample_seeder.dart';
import 'package:app/features/mini_apps/presentation/runtime/canvas_runtime.dart';

/// Initialises all services, wires the global [BlocObserver], and runs the
/// app inside a `runZonedGuarded` error boundary.
Future<void> bootstrap(AppConfig config) async {
  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);

      await configureDependencies(config);

      Bloc.observer = buildBlocObserver();

      // Init notifications without blocking startup
      unawaited(sl<NotificationService>().init());

      final (:settings, :themeCubit, :localeCubit) =
          await loadSettingsAndBuildCubits();

      // Start the mini app runtime. A Canvas action can open the agent chat.
      await initCanvasRuntime(
        store: sl(),
        session: sl(),
        onAskAgent: (context, {required prompt, appId, send = true}) {
          GoRouter.of(context).push(
            AppRoutes.chat,
            extra: AgentLaunch(prompt: prompt, appId: appId, send: send),
          );
        },
      );

      // Add the sample To-Do app on the first launch.
      await sl<SampleSeeder>().seedIfNeeded();

      final router = buildAppRouter(analyticsObserver: sl());

      FlutterError.onError = FlutterError.presentError;

      runApp(
        App(
          themeCubit: themeCubit,
          localeCubit: localeCubit,
          appRouter: router,
        ),
      );
    },
    (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
    },
  );
}

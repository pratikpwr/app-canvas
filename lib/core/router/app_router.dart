import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:app/core/analytics/analytics_route_observer.dart';
import 'package:app/core/config/app_config.dart';
import 'package:app/core/di/injection_container.dart';
import 'package:app/design_system/states/error_state_widget.dart';
import 'package:app/design_system/templates/app_scaffold.dart';
import 'package:app/features/agent/presentation/pages/agent_chat_page.dart';
import 'package:app/features/agent/presentation/pages/ai_settings_page.dart';
import 'package:app/features/debug/presentation/bloc/debug_menu_cubit.dart';
import 'package:app/features/debug/presentation/pages/debug_menu_page.dart';
import 'package:app/features/mini_apps/presentation/pages/canvas_page.dart';
import 'package:app/features/mini_apps/presentation/pages/mini_app_page.dart';
import 'package:app/features/settings/presentation/pages/settings_page.dart';

/// Route paths. Use these constants everywhere instead of raw strings.
abstract final class AppRoutes {
  static const canvas = '/';
  static const chat = '/chat';
  static const settings = '/settings';
  static const aiSettings = '/settings/ai';
  static const debug = '/debug';

  static String miniApp(String id) => '/apps/${Uri.encodeComponent(id)}';
}

/// Builds the application [GoRouter].
///
/// Canvas keeps all data on the device. It has no sign-in, so the router has
/// no redirect guard. [AnalyticsRouteObserver] tracks screen views.
GoRouter buildAppRouter({
  required AnalyticsRouteObserver analyticsObserver,
}) {
  return GoRouter(
    initialLocation: AppRoutes.canvas,
    observers: [analyticsObserver],
    errorBuilder: (context, state) => AppScaffold(
      title: 'Error',
      slivers: [
        SliverFillRemaining(
          child: ErrorStateWidget(message: state.error?.toString()),
        ),
      ],
    ),
    routes: [
      GoRoute(
        path: AppRoutes.canvas,
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: CanvasPage()),
      ),
      GoRoute(
        path: '/apps/:id',
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: MiniAppPage(appId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoutes.chat,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return MaterialPage(
            key: state.pageKey,
            fullscreenDialog: true,
            child: AgentChatPage(
              launch: extra is AgentLaunch ? extra : const AgentLaunch(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (context, state) =>
            const MaterialPage(child: SettingsPage()),
      ),
      GoRoute(
        path: AppRoutes.aiSettings,
        pageBuilder: (context, state) =>
            const MaterialPage(child: AiSettingsPage()),
      ),
      GoRoute(
        path: AppRoutes.debug,
        redirect: (context, state) =>
            sl<AppConfig>().isDev ? null : AppRoutes.canvas,
        pageBuilder: (context, state) => MaterialPage(
          child: BlocProvider(
            create: (_) => sl<DebugMenuCubit>(),
            child: DebugMenuPage(config: sl<AppConfig>()),
          ),
        ),
      ),
    ],
  );
}

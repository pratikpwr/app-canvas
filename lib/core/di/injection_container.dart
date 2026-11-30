import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/core/analytics/analytics_route_observer.dart';
import 'package:app/core/analytics/analytics_service.dart';
import 'package:app/core/analytics/console_analytics_service.dart';
import 'package:app/core/bloc/app_bloc_observer.dart';
import 'package:app/core/config/app_config.dart';
import 'package:app/core/consent/consent_service.dart';
import 'package:app/core/database/app_database.dart';
import 'package:app/core/feature_flags/feature_flag.dart';
import 'package:app/core/feature_flags/feature_flag_service.dart';
import 'package:app/core/feature_flags/local_feature_flag_service.dart';
import 'package:app/core/localization/locale_cubit.dart';
import 'package:app/core/logging/app_logger.dart';
import 'package:app/core/monitoring/crash_reporter.dart';
import 'package:app/core/monitoring/noop_crash_reporter.dart';
import 'package:app/core/monitoring/sentry_crash_reporter.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/network_info.dart';
import 'package:app/core/notifications/local_notification_service.dart';
import 'package:app/core/notifications/notification_service.dart';
import 'package:app/core/usecases/usecase.dart';
import 'package:app/core/utils/id_generator.dart';
import 'package:app/features/agent/data/llm/llm_client_factory.dart';
import 'package:app/features/agent/data/llm/llm_http.dart';
import 'package:app/features/agent/data/repositories/drift_chat_history_repository.dart';
import 'package:app/features/agent/data/repositories/llm_settings_repository_impl.dart';
import 'package:app/features/agent/domain/repositories/chat_history_repository.dart';
import 'package:app/features/agent/domain/services/agent_runner.dart';
import 'package:app/features/agent/domain/services/agent_toolbox.dart';
import 'package:app/features/agent/presentation/bloc/agent_chat_cubit.dart';
import 'package:app/features/agent/presentation/bloc/ai_settings_cubit.dart';
import 'package:app/features/data_store/data/repositories/drift_data_store_repository.dart';
import 'package:app/features/data_store/domain/repositories/data_store_repository.dart';
import 'package:app/features/mini_apps/data/repositories/drift_mini_app_repository.dart';
import 'package:app/features/mini_apps/data/samples/sample_seeder.dart';
import 'package:app/features/mini_apps/domain/repositories/mini_app_repository.dart';
import 'package:app/features/mini_apps/domain/services/mini_app_builder.dart';
import 'package:app/features/mini_apps/presentation/bloc/canvas_cubit.dart';
import 'package:app/features/mini_apps/presentation/runtime/mini_app_session.dart';
import 'package:app/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:app/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:app/features/settings/domain/entities/app_settings.dart';
import 'package:app/features/settings/domain/repositories/settings_repository.dart';
import 'package:app/features/settings/domain/usecases/get_settings.dart';
import 'package:app/features/settings/domain/usecases/save_settings.dart';
import 'package:app/features/debug/presentation/bloc/debug_menu_cubit.dart';
import 'package:app/features/settings/presentation/bloc/theme_cubit.dart';

/// Application-wide [GetIt] service locator.
final GetIt sl = GetIt.instance;

Future<void> configureDependencies(AppConfig config) async {
  // ── External ────────────────────────────────────────────────────────────
  final sharedPreferences = await SharedPreferences.getInstance();
  sl
    ..registerLazySingleton(() => sharedPreferences)
    ..registerLazySingleton(() => const FlutterSecureStorage())
    ..registerLazySingleton(Connectivity.new)
    ..registerLazySingleton(AppDatabase.new);

  // ── Config ───────────────────────────────────────────────────────────────
  sl.registerSingleton(config);

  // ── Monitoring ───────────────────────────────────────────────────────────
  final CrashReporter crashReporter =
      config.enableSentry && config.sentryDsn.isNotEmpty
          ? SentryCrashReporter(dsn: config.sentryDsn)
          : const NoopCrashReporter();
  await crashReporter.init();
  sl.registerSingleton<CrashReporter>(crashReporter);

  // ── Logging ──────────────────────────────────────────────────────────────
  sl.registerSingleton(AppLogger(crashReporter: sl()));

  // ── Consent ──────────────────────────────────────────────────────────────
  sl.registerSingleton<ConsentService>(InMemoryConsentService());

  // ── Analytics ────────────────────────────────────────────────────────────
  sl
    ..registerLazySingleton<AnalyticsService>(
      () => ConsoleAnalyticsService(logger: sl()),
    )
    ..registerLazySingleton(
      () => AnalyticsRouteObserver(
        analyticsService: sl(),
        consentService: sl(),
      ),
    );

  // ── Feature flags ────────────────────────────────────────────────────────
  final featureFlags = LocalFeatureFlagService(
    devOverrides: config.isDev
        ? {
            FeatureFlag.newHomeLayout: true,
            FeatureFlag.debugMenu: true,
          }
        : const {},
  );
  await featureFlags.initialize();
  sl
    ..registerSingleton<FeatureFlagService>(featureFlags)
    ..registerSingleton<LocalFeatureFlagService>(featureFlags);

  // ── Network ──────────────────────────────────────────────────────────────
  sl
    ..registerLazySingleton<NetworkInfo>(
      () => NetworkInfoImpl(connectivity: sl()),
    )
    ..registerLazySingleton(
      () => createDioClient(config: sl(), logger: sl()),
    );

  // ── Notifications ────────────────────────────────────────────────────────
  sl.registerLazySingleton<NotificationService>(
    () => LocalNotificationService(logger: sl()),
  );

  // ── Features ─────────────────────────────────────────────────────────────
  _initSettingsFeature();
  _initMiniAppsFeature();
  _initAgentFeature();
  if (config.isDev) _initDebugFeature();
}

void _initMiniAppsFeature() {
  sl
    ..registerLazySingleton(IdGenerator.new)
    ..registerLazySingleton<DataStoreRepository>(
      () => DriftDataStoreRepository(database: sl(), ids: sl<IdGenerator>()),
    )
    ..registerLazySingleton<MiniAppRepository>(
      () => DriftMiniAppRepository(database: sl()),
    )
    ..registerLazySingleton(
      () => MiniAppBuilder(apps: sl(), store: sl(), ids: sl<IdGenerator>()),
    )
    ..registerLazySingleton(MiniAppSession.new)
    ..registerLazySingleton(
      () => SampleSeeder(
        preferences: sl(),
        apps: sl(),
        builder: sl(),
        logger: sl(),
      ),
    )
    ..registerFactory(() => CanvasCubit(repository: sl(), builder: sl()));
}

void _initAgentFeature() {
  sl
    ..registerLazySingleton(() => LlmClientFactory(dio: createLlmDio()))
    ..registerLazySingleton<ChatHistoryRepository>(
      () => DriftChatHistoryRepository(database: sl()),
    )
    ..registerLazySingleton<LlmSettingsRepository>(
      () => LlmSettingsRepositoryImpl(
        preferences: sl(),
        secureStorage: sl(),
      ),
    )
    ..registerLazySingleton(
      () => AgentToolbox(apps: sl(), builder: sl(), store: sl()),
    )
    ..registerLazySingleton(
      () => AgentRunner(
        clients: sl<LlmClientFactory>().create,
        toolbox: sl(),
        apps: sl(),
        store: sl(),
      ),
    )
    ..registerFactory(
      () => AgentChatCubit(runner: sl(), history: sl(), settings: sl()),
    )
    ..registerFactory(() => AiSettingsCubit(repository: sl()));
}

void _initDebugFeature() {
  sl.registerFactory(
    () => DebugMenuCubit(featureFlagService: sl()),
  );
}

void _initSettingsFeature() {
  sl
    ..registerLazySingleton<SettingsLocalDataSource>(
      () => SharedPrefsSettingsDataSource(sharedPreferences: sl()),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(localDataSource: sl()),
    )
    ..registerLazySingleton(() => GetSettings(repository: sl()))
    ..registerLazySingleton(() => SaveSettings(repository: sl()));
}

/// Builds the global [AppBlocObserver] after DI is configured.
AppBlocObserver buildBlocObserver() => AppBlocObserver(
      logger: sl(),
      crashReporter: sl(),
    );

/// Loads persisted settings and returns initialised cubits.
Future<
    ({
      AppSettings settings,
      ThemeCubit themeCubit,
      LocaleCubit localeCubit,
    })> loadSettingsAndBuildCubits() async {
  final getSettings = sl<GetSettings>();
  final saveSettings = sl<SaveSettings>();

  final result = await getSettings(const NoParams());
  final settings = result.fold((_) => const AppSettings(), (s) => s);

  final themeCubit = ThemeCubit(
    initialThemeMode: settings.themeMode,
    onSave: (mode) async {
      final current = await getSettings(const NoParams());
      final updated =
          current.fold((_) => AppSettings(themeMode: mode), (s) => s.copyWith(themeMode: mode));
      await saveSettings(updated);
    },
  );

  final localeCubit = LocaleCubit(
    initialLocale: settings.locale,
    onSave: (locale) async {
      final current = await getSettings(const NoParams());
      final updated =
          current.fold((_) => AppSettings(locale: locale), (s) => s.copyWith(locale: locale));
      await saveSettings(updated);
    },
  );

  return (
    settings: settings,
    themeCubit: themeCubit,
    localeCubit: localeCubit,
  );
}

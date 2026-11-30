import 'package:flutter/foundation.dart';
import 'package:stac/stac.dart';

import 'package:app/features/data_store/domain/repositories/data_store_repository.dart';
import 'package:app/features/mini_apps/presentation/runtime/canvas_actions.dart';
import 'package:app/features/mini_apps/presentation/runtime/canvas_widgets.dart';
import 'package:app/features/mini_apps/presentation/runtime/mini_app_session.dart';

/// Starts Stac with the Canvas actions. Call it one time, before the first
/// mini app renders.
Future<void> initCanvasRuntime({
  required DataStoreRepository store,
  required MiniAppSession session,
  required AskAgentCallback onAskAgent,
}) {
  return Stac.initialize(
    parsers: canvasWidgetParsers(),
    actionParsers: canvasActionParsers(
      store: store,
      session: session,
      onAskAgent: onAskAgent,
    ),
    // Stac shows parse errors only in debug builds. In release builds a
    // broken widget shows nothing.
    showErrorWidgets: true,
    logStackTraces: kDebugMode,
  );
}

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/features/mini_apps/domain/entities/mini_app.dart';
import 'package:app/features/mini_apps/domain/repositories/mini_app_repository.dart';
import 'package:app/features/mini_apps/domain/services/mini_app_builder.dart';

final class CanvasState extends Equatable {
  const CanvasState({this.apps = const [], this.loaded = false});

  final List<MiniApp> apps;
  final bool loaded;

  @override
  List<Object?> get props => [apps, loaded];
}

/// Lists the mini apps on the canvas (home) screen.
class CanvasCubit extends Cubit<CanvasState> {
  CanvasCubit({
    required MiniAppRepository repository,
    required MiniAppBuilder builder,
  })  : _repository = repository,
        _builder = builder,
        super(const CanvasState());

  final MiniAppRepository _repository;
  final MiniAppBuilder _builder;
  StreamSubscription<List<MiniApp>>? _subscription;

  void start() {
    _subscription ??= _repository.watchAll().listen(
          (apps) => emit(CanvasState(apps: apps, loaded: true)),
        );
  }

  Future<bool> delete(String appId) async {
    final result = await _builder.delete(appId);
    return result.isRight();
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

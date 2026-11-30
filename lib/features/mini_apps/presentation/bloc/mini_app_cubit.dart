import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:app/features/mini_apps/domain/entities/mini_app.dart';
import 'package:app/features/mini_apps/domain/repositories/mini_app_repository.dart';
import 'package:app/features/mini_apps/domain/services/mini_app_builder.dart';

sealed class MiniAppState extends Equatable {
  const MiniAppState();

  @override
  List<Object?> get props => [];
}

final class MiniAppLoading extends MiniAppState {
  const MiniAppLoading();
}

final class MiniAppReady extends MiniAppState {
  const MiniAppReady(this.app);

  final MiniApp app;

  @override
  List<Object?> get props => [app];
}

/// The mini app does not exist, for example after a delete.
final class MiniAppMissing extends MiniAppState {
  const MiniAppMissing();
}

/// Follows one mini app in the repository. The page rebuilds when the agent
/// changes the app.
class MiniAppCubit extends Cubit<MiniAppState> {
  MiniAppCubit({
    required String appId,
    required MiniAppRepository repository,
    required MiniAppBuilder builder,
  })  : _appId = appId,
        _repository = repository,
        _builder = builder,
        super(const MiniAppLoading());

  final String _appId;
  final MiniAppRepository _repository;
  final MiniAppBuilder _builder;
  StreamSubscription<MiniApp?>? _subscription;

  void start() {
    _subscription ??= _repository.watchById(_appId).listen(
          (app) => emit(app == null ? const MiniAppMissing() : MiniAppReady(app)),
          onError: (Object _) => emit(const MiniAppMissing()),
        );
  }

  /// Deletes the mini app and the data that only this mini app uses.
  Future<bool> delete() async {
    final result = await _builder.delete(_appId);
    return result.isRight();
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}

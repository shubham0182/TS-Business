import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../data/sync_service.dart';

part 'connectivity_state.dart';

class ConnectivityCubit extends Cubit<ConnectivityState> {
  final SyncService _syncService;
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  ConnectivityCubit(this._syncService) : super(const ConnectivityState()) {
    _init();
  }

  Future<void> _init() async {
    final results = await _connectivity.checkConnectivity();
    _updateStatus(results);

    _subscription = _connectivity.onConnectivityChanged.listen(_onChange);
  }

  void _onChange(List<ConnectivityResult> results) {
    final wasOffline = state.isOffline;
    _updateStatus(results);

    if (wasOffline && !state.isOffline) {
      _syncService.processQueue();
    }
  }

  void _updateStatus(List<ConnectivityResult> results) {
    final isOffline = results.isEmpty ||
        results.every((r) => r == ConnectivityResult.none);
    emit(state.copyWith(
      isOffline: isOffline,
      pendingSync: _syncService.pendingCount,
    ));
  }

  void refreshPendingCount() {
    emit(state.copyWith(pendingSync: _syncService.pendingCount));
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}

part of 'connectivity_cubit.dart';

class ConnectivityState extends Equatable {
  final bool isOffline;
  final int pendingSync;

  const ConnectivityState({
    this.isOffline = false,
    this.pendingSync = 0,
  });

  ConnectivityState copyWith({
    bool? isOffline,
    int? pendingSync,
  }) {
    return ConnectivityState(
      isOffline: isOffline ?? this.isOffline,
      pendingSync: pendingSync ?? this.pendingSync,
    );
  }

  @override
  List<Object?> get props => [isOffline, pendingSync];
}

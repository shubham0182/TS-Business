part of 'auth_bloc.dart';

class AuthState extends Equatable {
  final bool isLoggedIn;
  final User? user;
  final String? error;

  const AuthState({
    this.isLoggedIn = false,
    this.user,
    this.error,
  });

  AuthState copyWith({
    bool? isLoggedIn,
    User? user,
    String? error,
  }) {
    return AuthState(
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      user: user ?? this.user,
      error: error,
    );
  }

  @override
  List<Object?> get props => [isLoggedIn, user, error];
}

part of 'auth_bloc.dart';

class AuthState extends Equatable {
  final bool isLoggedIn;
  final User? user;
  final String? error;
  final bool isLoading;

  const AuthState({
    this.isLoggedIn = false,
    this.user,
    this.error,
    this.isLoading = false,
  });

  AuthState copyWith({
    bool? isLoggedIn,
    User? user,
    String? error,
    bool? isLoading,
  }) {
    return AuthState(
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      user: user ?? this.user,
      error: error,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [isLoggedIn, user, error, isLoading];
}

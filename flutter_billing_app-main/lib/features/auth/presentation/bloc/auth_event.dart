part of 'auth_bloc.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class CheckAuthEvent extends AuthEvent {}

class LoginEvent extends AuthEvent {
  final String name;
  final String phone;

  const LoginEvent({required this.name, required this.phone});

  @override
  List<Object?> get props => [name, phone];
}

class GoogleLoginEvent extends AuthEvent {}

class LogoutEvent extends AuthEvent {}

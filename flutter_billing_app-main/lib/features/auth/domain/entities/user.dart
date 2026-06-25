import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String name;
  final String email;
  final String password;
  final String? phone;
  final String? photoUrl;
  final String authMethod;

  const User({
    required this.name,
    required this.email,
    required this.password,
    this.phone,
    this.photoUrl,
    this.authMethod = 'manual',
  });

  @override
  List<Object?> get props => [name, email, password, phone, photoUrl, authMethod];
}

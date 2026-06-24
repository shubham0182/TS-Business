import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String name;
  final String phone;
  final String? email;
  final String? photoUrl;
  final String authMethod;

  const User({
    required this.name,
    required this.phone,
    this.email,
    this.photoUrl,
    this.authMethod = 'manual',
  });

  @override
  List<Object?> get props => [name, phone, email, photoUrl, authMethod];
}

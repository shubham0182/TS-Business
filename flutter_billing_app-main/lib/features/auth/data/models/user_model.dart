import 'package:hive/hive.dart';
import '../../domain/entities/user.dart';

part 'user_model.g.dart';

@HiveType(typeId: 2)
class UserModel extends User {
  @override
  @HiveField(0)
  final String name;
  @override
  @HiveField(1)
  final String email;
  @override
  @HiveField(2)
  final String password;
  @override
  @HiveField(3)
  final String? phone;
  @override
  @HiveField(4)
  final String? photoUrl;
  @override
  @HiveField(5)
  final String authMethod;

  const UserModel({
    required this.name,
    required this.email,
    required this.password,
    this.phone,
    this.photoUrl,
    this.authMethod = 'manual',
  }) : super(
          name: name,
          email: email,
          password: password,
          phone: phone,
          photoUrl: photoUrl,
          authMethod: authMethod,
        );

  factory UserModel.fromEntity(User user) {
    return UserModel(
      name: user.name,
      email: user.email,
      password: user.password,
      phone: user.phone,
      photoUrl: user.photoUrl,
      authMethod: user.authMethod,
    );
  }

  User toEntity() => this;
}

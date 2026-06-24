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
  final String phone;
  @override
  @HiveField(2)
  final String? email;
  @override
  @HiveField(3)
  final String? photoUrl;
  @override
  @HiveField(4)
  final String authMethod;

  const UserModel({
    required this.name,
    required this.phone,
    this.email,
    this.photoUrl,
    this.authMethod = 'manual',
  }) : super(
          name: name,
          phone: phone,
          email: email,
          photoUrl: photoUrl,
          authMethod: authMethod,
        );

  factory UserModel.fromEntity(User user) {
    return UserModel(
      name: user.name,
      phone: user.phone,
      email: user.email,
      photoUrl: user.photoUrl,
      authMethod: user.authMethod,
    );
  }

  User toEntity() => this;
}

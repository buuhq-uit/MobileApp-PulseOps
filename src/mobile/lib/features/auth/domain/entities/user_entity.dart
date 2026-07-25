import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String id;
  final String email;
  final String fullName;
  final String workspaceDomain;
  final String token;

  const UserEntity({
    required this.id,
    required this.email,
    required this.fullName,
    required this.workspaceDomain,
    required this.token,
  });

  @override
  List<Object?> get props => [id, email, fullName, workspaceDomain, token];
}

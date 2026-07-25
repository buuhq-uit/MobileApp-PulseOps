import 'package:equatable/equatable.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository repository;

  LoginUseCase(this.repository);

  Future<UserEntity> call(LoginParams params) async {
    return await repository.loginWithEmail(
      email: params.email,
      password: params.password,
      workspaceDomain: params.workspaceDomain,
    );
  }
}

class LoginParams extends Equatable {
  final String email;
  final String password;
  final String workspaceDomain;

  const LoginParams({
    required this.email,
    required this.password,
    required this.workspaceDomain,
  });

  @override
  List<Object?> get props => [email, password, workspaceDomain];
}

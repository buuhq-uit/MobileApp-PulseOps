import 'package:equatable/equatable.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class LoginWithSSOUseCase {
  final AuthRepository repository;

  LoginWithSSOUseCase(this.repository);

  Future<UserEntity> call(LoginWithSSOParams params) async {
    return await repository.loginWithSSO(
      provider: params.provider,
      workspaceDomain: params.workspaceDomain,
    );
  }
}

class LoginWithSSOParams extends Equatable {
  final String provider;
  final String workspaceDomain;

  const LoginWithSSOParams({
    required this.provider,
    required this.workspaceDomain,
  });

  @override
  List<Object?> get props => [provider, workspaceDomain];
}

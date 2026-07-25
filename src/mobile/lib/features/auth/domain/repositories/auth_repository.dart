import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<UserEntity> loginWithEmail({
    required String email,
    required String password,
    required String workspaceDomain,
  });

  Future<UserEntity> loginWithSSO({
    required String provider,
    required String workspaceDomain,
  });
}

import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl({required this.remoteDataSource});

  @override
  Future<UserEntity> loginWithEmail({
    required String email,
    required String password,
    required String workspaceDomain,
  }) async {
    try {
      final userModel = await remoteDataSource.loginWithEmail(
        email: email,
        password: password,
        workspaceDomain: workspaceDomain,
      );
      return userModel;
    } catch (e) {
      // Re-throw exception or map to domain Failure objects if required.
      // For simplicity, we re-throw the exceptions and display the message.
      rethrow;
    }
  }

  @override
  Future<UserEntity> loginWithSSO({
    required String provider,
    required String workspaceDomain,
  }) async {
    try {
      final userModel = await remoteDataSource.loginWithSSO(
        provider: provider,
        workspaceDomain: workspaceDomain,
      );
      return userModel;
    } catch (e) {
      rethrow;
    }
  }
}

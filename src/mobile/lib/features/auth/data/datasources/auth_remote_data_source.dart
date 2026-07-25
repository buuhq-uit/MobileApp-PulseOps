import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
    required String workspaceDomain,
  });

  Future<UserModel> loginWithSSO({
    required String provider,
    required String workspaceDomain,
  });
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  @override
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
    required String workspaceDomain,
  }) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));

    // Simulated validation logic
    if (email.isEmpty || password.isEmpty || workspaceDomain.isEmpty) {
      throw Exception('Missing required credentials.');
    }

    if (email == 'error@pulseops.com') {
      throw Exception('Invalid email or password.');
    }
    
    if (workspaceDomain != 'pulseops.com' && workspaceDomain != 'corp.pulseops.com') {
      throw Exception('Workspace domain "$workspaceDomain" does not exist.');
    }

    // Mock successful login response
    return UserModel(
      id: 'usr_pulse_001',
      email: email,
      fullName: 'John Doe (Enterprise Admin)',
      workspaceDomain: workspaceDomain,
      token: 'jwt_mock_token_xyz123abc456',
    );
  }

  @override
  Future<UserModel> loginWithSSO({
    required String provider,
    required String workspaceDomain,
  }) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));

    if (workspaceDomain.isEmpty) {
      throw Exception('Workspace domain must be specified for SSO.');
    }

    // Mock successful SSO response
    return UserModel(
      id: 'usr_pulse_sso_${provider.toLowerCase()}',
      email: 'sso.user@$workspaceDomain',
      fullName: 'SSO Corporate User',
      workspaceDomain: workspaceDomain,
      token: 'jwt_sso_mock_token_${provider.toLowerCase()}',
    );
  }
}

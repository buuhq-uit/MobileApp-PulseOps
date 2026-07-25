import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../../../core/api_client.dart';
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
    final response = await http.post(
      Uri.parse('${ApiClient.baseUrl}/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      
      final user = UserModel(
        id: (data['userId'] ?? '').toString(),
        email: data['email'] ?? data['username'] ?? email,
        fullName: data['username'] ?? 'User',
        workspaceDomain: workspaceDomain,
        token: data['accessToken'] ?? '',
      );

      // Save token globally for subsequent monitoring requests
      ApiClient.token = user.token;

      // Register device FCM token if needed by the backend - we can call /api/auth/register-device
      try {
        String? fcmToken;
        try {
          fcmToken = await FirebaseMessaging.instance.getToken();
          debugPrint("Real FCM Token: $fcmToken");
        } catch (fcmError) {
          debugPrint("Error getting FCM Token: $fcmError");
        }

        await http.post(
          Uri.parse('${ApiClient.baseUrl}/api/auth/register-device'),
          headers: ApiClient.headers,
          body: jsonEncode({
            'username': user.fullName,
            'fcmToken': fcmToken ?? 'fcm_mock_token_for_mobile_app_123',
          }),
        );
      } catch (e) {
        // Suppress FCM register errors since notifications are optional locally
      }

      return user;
    } else {
      String errorMessage = 'Login failed. Status code: ${response.statusCode}';
      try {
        final errData = jsonDecode(response.body);
        if (errData is Map && errData.containsKey('message')) {
          errorMessage = errData['message'];
        }
      } catch (_) {}
      throw Exception(errorMessage);
    }
  }

  @override
  Future<UserModel> loginWithSSO({
    required String provider,
    required String workspaceDomain,
  }) async {
    // SSO still mocked or redirected locally
    await Future.delayed(const Duration(seconds: 1));
    return UserModel(
      id: 'usr_pulse_sso_${provider.toLowerCase()}',
      email: 'sso.user@$workspaceDomain',
      fullName: 'SSO Corporate User',
      workspaceDomain: workspaceDomain,
      token: 'jwt_sso_mock_token_${provider.toLowerCase()}',
    );
  }
}

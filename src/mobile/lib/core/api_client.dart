class ApiClient {
  static String? token;
  // Use 10.0.2.2 for Android emulator to connect to local host machine's port 8080
  static const String baseUrl = 'http://10.0.2.2:8080';

  static Map<String, String> get headers {
    final Map<String, String> headersMap = {
      'Content-Type': 'application/json',
    };
    if (token != null) {
      headersMap['Authorization'] = 'Bearer $token';
    }
    return headersMap;
  }
}

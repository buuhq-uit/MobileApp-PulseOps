import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../core/api_client.dart';
import '../models/system_model.dart';
import '../models/service_model.dart';
import '../models/anomaly_model.dart';

abstract class MonitoringRemoteDataSource {
  Future<List<SystemModel>> getAllSystems();
  Future<List<ServiceModel>> getServicesBySystem(int systemId);
  Future<List<AnomalyModel>> evaluateAllAnomalies();
  Future<List<AnomalyModel>> getNotificationHistory();
}

class MonitoringRemoteDataSourceImpl implements MonitoringRemoteDataSource {
  @override
  Future<List<SystemModel>> getAllSystems() async {
    final response = await http.get(
      Uri.parse('${ApiClient.baseUrl}/api/systems'),
      headers: ApiClient.headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => SystemModel.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load systems: ${response.statusCode}');
    }
  }

  @override
  Future<List<ServiceModel>> getServicesBySystem(int systemId) async {
    final response = await http.get(
      Uri.parse('${ApiClient.baseUrl}/api/systems/$systemId/services'),
      headers: ApiClient.headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => ServiceModel.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load services: ${response.statusCode}');
    }
  }

  @override
  Future<List<AnomalyModel>> evaluateAllAnomalies() async {
    final response = await http.post(
      Uri.parse('${ApiClient.baseUrl}/api/anomaly/evaluate-all'),
      headers: ApiClient.headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => AnomalyModel.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to evaluate anomalies: ${response.statusCode}');
    }
  }

  @override
  Future<List<AnomalyModel>> getNotificationHistory() async {
    final response = await http.get(
      Uri.parse('${ApiClient.baseUrl}/api/notifications'),
      headers: ApiClient.headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body) as List<dynamic>;
      return list.map((e) => AnomalyModel.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load notifications: ${response.statusCode}');
    }
  }
}

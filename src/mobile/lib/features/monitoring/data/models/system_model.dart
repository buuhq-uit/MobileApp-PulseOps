import '../../domain/entities/system_entity.dart';

class SystemModel extends SystemEntity {
  const SystemModel({
    required super.id,
    required super.name,
    required super.domain,
    required super.description,
    required super.totalServices,
    required super.runningCount,
    required super.downCount,
    required super.maintenanceCount,
  });

  factory SystemModel.fromJson(Map<String, dynamic> json) {
    return SystemModel(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      domain: json['domain'] as String? ?? '',
      description: json['description'] as String? ?? '',
      totalServices: json['totalServices'] as int? ?? 0,
      runningCount: (json['runningCount'] as num? ?? 0).toInt(),
      downCount: (json['downCount'] as num? ?? 0).toInt(),
      maintenanceCount: (json['maintenanceCount'] as num? ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'domain': domain,
      'description': description,
      'totalServices': totalServices,
      'runningCount': runningCount,
      'downCount': downCount,
      'maintenanceCount': maintenanceCount,
    };
  }
}

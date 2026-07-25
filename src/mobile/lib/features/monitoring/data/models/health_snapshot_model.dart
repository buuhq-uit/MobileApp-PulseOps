import '../../domain/entities/health_snapshot_entity.dart';

class HealthSnapshotModel extends HealthSnapshotEntity {
  const HealthSnapshotModel({
    required super.id,
    required super.serviceId,
    required super.serviceName,
    required super.status,
    required super.responseTimeMs,
    required super.errorRate,
    required super.details,
    required super.checkedAt,
  });

  factory HealthSnapshotModel.fromJson(Map<String, dynamic> json) {
    return HealthSnapshotModel(
      id: json['id'] as int,
      serviceId: json['serviceId'] as int,
      serviceName: json['serviceName'] as String? ?? '',
      status: json['status'] as String? ?? '',
      responseTimeMs: json['responseTimeMs'] as int? ?? 0,
      errorRate: (json['errorRate'] as num? ?? 0).toDouble(),
      details: json['details'] as String? ?? '',
      checkedAt: json['checkedAt'] != null
          ? DateTime.parse(json['checkedAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'serviceId': serviceId,
      'serviceName': serviceName,
      'status': status,
      'responseTimeMs': responseTimeMs,
      'errorRate': errorRate,
      'details': details,
      'checkedAt': checkedAt.toIso8601String(),
    };
  }
}

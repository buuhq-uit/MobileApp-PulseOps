import '../../domain/entities/anomaly_entity.dart';

class AnomalyModel extends AnomalyEntity {
  const AnomalyModel({
    required super.serviceId,
    required super.serviceName,
    required super.serviceKey,
    required super.systemId,
    required super.systemName,
    required super.systemDomain,
    required super.score,
    required super.severity,
    required super.reason,
    required super.evaluatedAt,
  });

  factory AnomalyModel.fromJson(Map<String, dynamic> json) {
    return AnomalyModel(
      serviceId: json['serviceId'] as int,
      serviceName: json['serviceName'] as String? ?? '',
      serviceKey: json['serviceKey'] as String? ?? '',
      systemId: json['systemId'] as int,
      systemName: json['systemName'] as String? ?? '',
      systemDomain: json['systemDomain'] as String? ?? '',
      score: (json['score'] as num? ?? 0).toDouble(),
      severity: json['severity'] as String? ?? 'NONE',
      reason: json['reason'] as String? ?? '',
      evaluatedAt: json['evaluatedAt'] != null
          ? DateTime.parse(json['evaluatedAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'serviceId': serviceId,
      'serviceName': serviceName,
      'serviceKey': serviceKey,
      'systemId': systemId,
      'systemName': systemName,
      'systemDomain': systemDomain,
      'score': score,
      'severity': severity,
      'reason': reason,
      'evaluatedAt': evaluatedAt.toIso8601String(),
    };
  }
}

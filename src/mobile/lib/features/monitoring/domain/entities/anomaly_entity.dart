import 'package:equatable/equatable.dart';

class AnomalyEntity extends Equatable {
  final int serviceId;
  final String serviceName;
  final String serviceKey;
  final int systemId;
  final String systemName;
  final String systemDomain;
  final double score;
  final String severity;
  final String reason;
  final DateTime evaluatedAt;

  const AnomalyEntity({
    required this.serviceId,
    required this.serviceName,
    required this.serviceKey,
    required this.systemId,
    required this.systemName,
    required this.systemDomain,
    required this.score,
    required this.severity,
    required this.reason,
    required this.evaluatedAt,
  });

  @override
  List<Object?> get props => [
        serviceId,
        serviceName,
        serviceKey,
        systemId,
        systemName,
        systemDomain,
        score,
        severity,
        reason,
        evaluatedAt,
      ];
}

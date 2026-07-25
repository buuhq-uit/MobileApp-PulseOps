import 'package:equatable/equatable.dart';

class HealthSnapshotEntity extends Equatable {
  final int id;
  final int serviceId;
  final String serviceName;
  final String status;
  final int responseTimeMs;
  final double errorRate;
  final String details;
  final DateTime checkedAt;

  const HealthSnapshotEntity({
    required this.id,
    required this.serviceId,
    required this.serviceName,
    required this.status,
    required this.responseTimeMs,
    required this.errorRate,
    required this.details,
    required this.checkedAt,
  });

  @override
  List<Object?> get props => [
        id,
        serviceId,
        serviceName,
        status,
        responseTimeMs,
        errorRate,
        details,
        checkedAt,
      ];
}

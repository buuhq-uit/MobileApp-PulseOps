import 'package:equatable/equatable.dart';

class DependencyInfo extends Equatable {
  final int id;
  final String serviceKey;
  final String name;
  final String serviceType;
  final String status;

  const DependencyInfo({
    required this.id,
    required this.serviceKey,
    required this.name,
    required this.serviceType,
    required this.status,
  });

  @override
  List<Object?> get props => [id, serviceKey, name, serviceType, status];
}

class ServiceEntity extends Equatable {
  final int id;
  final String serviceKey;
  final String name;
  final String version;
  final String description;
  final String serviceType;
  final String sourceRepo;
  final String ownerUsername;
  final String status;
  final String issueStatus;
  final String handledBy;
  final String issueNote;
  final List<DependencyInfo> dependencies;

  const ServiceEntity({
    required this.id,
    required this.serviceKey,
    required this.name,
    required this.version,
    required this.description,
    required this.serviceType,
    required this.sourceRepo,
    required this.ownerUsername,
    required this.status,
    required this.issueStatus,
    required this.handledBy,
    required this.issueNote,
    required this.dependencies,
  });

  @override
  List<Object?> get props => [
        id,
        serviceKey,
        name,
        version,
        description,
        serviceType,
        sourceRepo,
        ownerUsername,
        status,
        issueStatus,
        handledBy,
        issueNote,
        dependencies,
      ];
}

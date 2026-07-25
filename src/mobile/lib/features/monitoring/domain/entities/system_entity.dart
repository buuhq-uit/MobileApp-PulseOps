import 'package:equatable/equatable.dart';

class SystemEntity extends Equatable {
  final int id;
  final String name;
  final String domain;
  final String description;
  final int totalServices;
  final int runningCount;
  final int downCount;
  final int maintenanceCount;

  const SystemEntity({
    required this.id,
    required this.name,
    required this.domain,
    required this.description,
    required this.totalServices,
    required this.runningCount,
    required this.downCount,
    required this.maintenanceCount,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        domain,
        description,
        totalServices,
        runningCount,
        downCount,
        maintenanceCount,
      ];
}

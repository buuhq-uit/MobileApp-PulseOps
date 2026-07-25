import 'package:equatable/equatable.dart';
import '../../domain/entities/system_entity.dart';
import '../../domain/entities/service_entity.dart';
import '../../domain/entities/anomaly_entity.dart';

abstract class MonitoringState extends Equatable {
  const MonitoringState();

  @override
  List<Object?> get props => [];
}

class MonitoringInitial extends MonitoringState {}

class MonitoringLoading extends MonitoringState {}

class SystemsLoaded extends MonitoringState {
  final List<SystemEntity> systems;
  final List<AnomalyEntity> anomalies;

  const SystemsLoaded({
    required this.systems,
    this.anomalies = const [],
  });

  @override
  List<Object?> get props => [systems, anomalies];
}

class SystemServicesLoaded extends MonitoringState {
  final SystemEntity system;
  final List<ServiceEntity> services;
  final List<AnomalyEntity> anomalies;

  const SystemServicesLoaded({
    required this.system,
    required this.services,
    this.anomalies = const [],
  });

  @override
  List<Object?> get props => [system, services, anomalies];
}

class NotificationHistoryLoaded extends MonitoringState {
  final List<AnomalyEntity> notifications;

  const NotificationHistoryLoaded(this.notifications);

  @override
  List<Object?> get props => [notifications];
}

class NavigateToIncident extends MonitoringState {
  final SystemEntity system;
  final int serviceId;

  const NavigateToIncident({
    required this.system,
    required this.serviceId,
  });

  @override
  List<Object?> get props => [system, serviceId];
}

class MonitoringFailure extends MonitoringState {
  final String errorMessage;

  const MonitoringFailure(this.errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}

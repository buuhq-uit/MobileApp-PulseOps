import 'package:equatable/equatable.dart';
import '../../domain/entities/system_entity.dart';

abstract class MonitoringEvent extends Equatable {
  const MonitoringEvent();

  @override
  List<Object?> get props => [];
}

class LoadSystems extends MonitoringEvent {}

class LoadSystemServices extends MonitoringEvent {
  final SystemEntity system;

  const LoadSystemServices(this.system);

  @override
  List<Object?> get props => [system];
}

class EvaluateAllAnomaliesEvent extends MonitoringEvent {}

class LoadNotificationHistory extends MonitoringEvent {}

class HandleNotificationIncident extends MonitoringEvent {
  final int serviceId;

  const HandleNotificationIncident(this.serviceId);

  @override
  List<Object?> get props => [serviceId];
}

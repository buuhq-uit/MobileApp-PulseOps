import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/system_entity.dart';
import '../../domain/entities/service_entity.dart';
import '../../domain/entities/anomaly_entity.dart';
import '../../domain/usecases/get_systems_usecase.dart';
import '../../domain/usecases/get_services_usecase.dart';
import '../../domain/usecases/evaluate_all_anomalies_usecase.dart';
import '../../domain/usecases/get_notification_history_usecase.dart';
import 'monitoring_event.dart';
import 'monitoring_state.dart';

class MonitoringBloc extends Bloc<MonitoringEvent, MonitoringState> {
  final GetSystemsUseCase getSystemsUseCase;
  final GetServicesUseCase getServicesUseCase;
  final EvaluateAllAnomaliesUseCase evaluateAllAnomaliesUseCase;
  final GetNotificationHistoryUseCase getNotificationHistoryUseCase;

  List<SystemEntity> _cachedSystems = [];
  List<AnomalyEntity> _latestAnomalies = [];
  SystemEntity? _currentSystem;
  List<ServiceEntity> _currentServices = [];

  MonitoringBloc({
    required this.getSystemsUseCase,
    required this.getServicesUseCase,
    required this.evaluateAllAnomaliesUseCase,
    required this.getNotificationHistoryUseCase,
  }) : super(MonitoringInitial()) {
    on<LoadSystems>(_onLoadSystems);
    on<LoadSystemServices>(_onLoadSystemServices);
    on<EvaluateAllAnomaliesEvent>(_onEvaluateAllAnomalies);
    on<LoadNotificationHistory>(_onLoadNotificationHistory);
    on<HandleNotificationIncident>(_onHandleNotificationIncident);
  }

  Future<void> _onLoadSystems(LoadSystems event, Emitter<MonitoringState> emit) async {
    emit(MonitoringLoading());
    try {
      _cachedSystems = await getSystemsUseCase();
      _currentSystem = null;
      _currentServices = [];
      emit(SystemsLoaded(systems: _cachedSystems, anomalies: _latestAnomalies));
    } catch (e) {
      emit(MonitoringFailure('Failed to load systems: ${e.toString()}'));
    }
  }

  Future<void> _onLoadSystemServices(LoadSystemServices event, Emitter<MonitoringState> emit) async {
    emit(MonitoringLoading());
    try {
      _currentSystem = event.system;
      _currentServices = await getServicesUseCase(event.system.id);
      emit(SystemServicesLoaded(
        system: _currentSystem!,
        services: _currentServices,
        anomalies: _latestAnomalies,
      ));
    } catch (e) {
      emit(MonitoringFailure('Failed to load services: ${e.toString()}'));
    }
  }

  Future<void> _onEvaluateAllAnomalies(EvaluateAllAnomaliesEvent event, Emitter<MonitoringState> emit) async {
    emit(MonitoringLoading());
    try {
      _latestAnomalies = await evaluateAllAnomaliesUseCase();
      if (_currentSystem != null) {
        emit(SystemServicesLoaded(
          system: _currentSystem!,
          services: _currentServices,
          anomalies: _latestAnomalies,
        ));
      } else {
        emit(SystemsLoaded(systems: _cachedSystems, anomalies: _latestAnomalies));
      }
    } catch (e) {
      emit(MonitoringFailure('Failed to evaluate anomalies: ${e.toString()}'));
    }
  }

  Future<void> _onLoadNotificationHistory(LoadNotificationHistory event, Emitter<MonitoringState> emit) async {
    emit(MonitoringLoading());
    try {
      final notifications = await getNotificationHistoryUseCase();
      emit(NotificationHistoryLoaded(notifications));
    } catch (e) {
      emit(MonitoringFailure('Failed to load notifications: ${e.toString()}'));
    }
  }

  Future<void> _onHandleNotificationIncident(HandleNotificationIncident event, Emitter<MonitoringState> emit) async {
    emit(MonitoringLoading());
    try {
      final systems = await getSystemsUseCase();
      if (systems.isNotEmpty && _cachedSystems.isEmpty) {
        _cachedSystems = systems;
      }
      SystemEntity? foundSystem;
      for (final sys in systems) {
        final services = await getServicesUseCase(sys.id);
        final hasService = services.any((svc) => svc.id == event.serviceId);
        if (hasService) {
          foundSystem = sys;
          break;
        }
      }
      if (foundSystem != null) {
        emit(NavigateToIncident(system: foundSystem, serviceId: event.serviceId));
        emit(SystemsLoaded(systems: _cachedSystems, anomalies: _latestAnomalies));
      } else {
        emit(SystemsLoaded(systems: systems, anomalies: _latestAnomalies));
      }
    } catch (e) {
      emit(MonitoringFailure('Failed to handle notification incident: ${e.toString()}'));
    }
  }
}

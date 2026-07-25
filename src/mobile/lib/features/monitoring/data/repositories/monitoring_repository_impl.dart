import '../../domain/entities/system_entity.dart';
import '../../domain/entities/service_entity.dart';
import '../../domain/entities/anomaly_entity.dart';
import '../../domain/repositories/monitoring_repository.dart';
import '../datasources/monitoring_remote_data_source.dart';

class MonitoringRepositoryImpl implements MonitoringRepository {
  final MonitoringRemoteDataSource remoteDataSource;

  MonitoringRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<SystemEntity>> getAllSystems() async {
    final models = await remoteDataSource.getAllSystems();
    return List<SystemEntity>.from(models);
  }

  @override
  Future<List<ServiceEntity>> getServicesBySystem(int systemId) async {
    final models = await remoteDataSource.getServicesBySystem(systemId);
    return List<ServiceEntity>.from(models);
  }

  @override
  Future<List<AnomalyEntity>> evaluateAllAnomalies() async {
    final models = await remoteDataSource.evaluateAllAnomalies();
    return List<AnomalyEntity>.from(models);
  }

  @override
  Future<List<AnomalyEntity>> getNotificationHistory() async {
    final models = await remoteDataSource.getNotificationHistory();
    return List<AnomalyEntity>.from(models);
  }
}

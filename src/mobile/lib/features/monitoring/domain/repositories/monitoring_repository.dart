import '../entities/system_entity.dart';
import '../entities/service_entity.dart';
import '../entities/anomaly_entity.dart';

abstract class MonitoringRepository {
  Future<List<SystemEntity>> getAllSystems();
  Future<List<ServiceEntity>> getServicesBySystem(int systemId);
  Future<List<AnomalyEntity>> evaluateAllAnomalies();
  Future<List<AnomalyEntity>> getNotificationHistory();
}

import '../entities/anomaly_entity.dart';
import '../repositories/monitoring_repository.dart';

class GetNotificationHistoryUseCase {
  final MonitoringRepository repository;

  GetNotificationHistoryUseCase(this.repository);

  Future<List<AnomalyEntity>> call() async {
    return await repository.getNotificationHistory();
  }
}

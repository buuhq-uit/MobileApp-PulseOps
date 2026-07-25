import '../entities/anomaly_entity.dart';
import '../repositories/monitoring_repository.dart';

class EvaluateAllAnomaliesUseCase {
  final MonitoringRepository repository;

  EvaluateAllAnomaliesUseCase(this.repository);

  Future<List<AnomalyEntity>> call() async {
    return await repository.evaluateAllAnomalies();
  }
}

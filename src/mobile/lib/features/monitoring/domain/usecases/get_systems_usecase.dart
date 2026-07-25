import '../entities/system_entity.dart';
import '../repositories/monitoring_repository.dart';

class GetSystemsUseCase {
  final MonitoringRepository repository;

  GetSystemsUseCase(this.repository);

  Future<List<SystemEntity>> call() async {
    return await repository.getAllSystems();
  }
}

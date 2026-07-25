import '../entities/service_entity.dart';
import '../repositories/monitoring_repository.dart';

class GetServicesUseCase {
  final MonitoringRepository repository;

  GetServicesUseCase(this.repository);

  Future<List<ServiceEntity>> call(int systemId) async {
    return await repository.getServicesBySystem(systemId);
  }
}

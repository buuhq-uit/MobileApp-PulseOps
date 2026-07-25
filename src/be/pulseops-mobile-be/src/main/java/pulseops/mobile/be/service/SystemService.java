package pulseops.mobile.be.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import pulseops.mobile.be.domain.MonitoredSystem;
import pulseops.mobile.be.domain.ServiceEntity;
import pulseops.mobile.be.dto.service.ServiceResponse;
import pulseops.mobile.be.dto.system.SystemResponse;
import pulseops.mobile.be.repository.ServiceRepository;
import pulseops.mobile.be.repository.SystemRepository;

import java.util.List;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class SystemService {

    private final SystemRepository systemRepository;
    private final ServiceRepository serviceRepository;

    public List<SystemResponse> getAllSystems() {
        return systemRepository.findAll().stream()
                .map(this::toSystemResponse)
                .collect(Collectors.toList());
    }

    public SystemResponse getSystemById(Long id) {
        MonitoredSystem system = systemRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("System not found: " + id));
        return toSystemResponse(system);
    }

    public List<ServiceResponse> getServicesBySystemId(Long systemId) {
        systemRepository.findById(systemId)
                .orElseThrow(() -> new RuntimeException("System not found: " + systemId));
        return serviceRepository.findBySystemId(systemId).stream()
                .map(this::toServiceResponse)
                .collect(Collectors.toList());
    }

    public ServiceResponse getServiceById(Long id) {
        ServiceEntity service = serviceRepository.findById(id)
                .orElseThrow(() -> new RuntimeException("Service not found: " + id));
        return toServiceResponse(service);
    }

    private SystemResponse toSystemResponse(MonitoredSystem system) {
        List<ServiceEntity> services = serviceRepository.findBySystemId(system.getId());
        long runningCount = services.stream().filter(s -> "RUNNING".equalsIgnoreCase(s.getStatus())).count();
        long downCount = services.stream().filter(s -> "DOWN".equalsIgnoreCase(s.getStatus())).count();

        return SystemResponse.builder()
                .id(system.getId())
                .name(system.getName())
                .domain(system.getDomain())
                .description(system.getDescription())
                .totalServices(services.size())
                .runningCount(runningCount)
                .downCount(downCount)
                .build();
    }

    private ServiceResponse toServiceResponse(ServiceEntity svc) {
        List<ServiceResponse.DependencyInfo> deps = svc.getDependencies().stream()
                .map(dep -> ServiceResponse.DependencyInfo.builder()
                        .id(dep.getId())
                        .serviceKey(dep.getServiceKey())
                        .name(dep.getName())
                        .serviceType(dep.getServiceType())
                        .status(dep.getStatus())
                        .build())
                .collect(Collectors.toList());

        return ServiceResponse.builder()
                .id(svc.getId())
                .serviceKey(svc.getServiceKey())
                .name(svc.getName())
                .version(svc.getVersion())
                .description(svc.getDescription())
                .serviceType(svc.getServiceType())
                .sourceRepo(svc.getSourceRepo())
                .status(svc.getStatus())
                .dependencies(deps)
                .build();
    }
}

package pulseops.mobile.be.service;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import pulseops.mobile.be.domain.MonitoredSystem;
import pulseops.mobile.be.domain.ServiceEntity;
import pulseops.mobile.be.dto.service.IssueUpdateRequest;
import pulseops.mobile.be.dto.service.MaintenanceRequest;
import pulseops.mobile.be.dto.service.ServiceResponse;
import pulseops.mobile.be.dto.system.SystemResponse;
import pulseops.mobile.be.repository.ServiceRepository;
import pulseops.mobile.be.repository.SystemRepository;

import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

@Slf4j
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class SystemService {

    /** Valid issue status values */
    private static final Set<String> VALID_ISSUE_STATUSES =
            Set.of("NONE", "OPEN", "IN_PROGRESS", "RESOLVED");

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

    // ──────────────────────────────────────────────────────────────────────────
    // Maintenance
    // ──────────────────────────────────────────────────────────────────────────

    /**
     * Toggle MAINTENANCE mode for a service.
     * MAINTENANCE: health check continues, anomaly score computed, but NO notification sent.
     */
    @Transactional
    public ServiceResponse setMaintenance(Long serviceId, MaintenanceRequest req) {
        ServiceEntity svc = serviceRepository.findById(serviceId)
                .orElseThrow(() -> new RuntimeException("Service not found: " + serviceId));

        if (req.isEnabled()) {
            svc.setStatus("MAINTENANCE");
            svc.setIssueNote(req.getReason());
            svc.setIssueStatus("NONE"); // maintenance is planned, not an issue
            log.info("[Maintenance] Service '{}' set to MAINTENANCE. Reason: {}", svc.getName(), req.getReason());
        } else {
            svc.setStatus("RUNNING");
            svc.setIssueNote(null);
            log.info("[Maintenance] Service '{}' maintenance ended, restored to RUNNING.", svc.getName());
        }

        return toServiceResponse(serviceRepository.save(svc));
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Issue tracking
    // ──────────────────────────────────────────────────────────────────────────

    /**
     * Update the issue tracking fields for a service.
     * Called manually by operators via API when they start/finish handling an incident.
     */
    @Transactional
    public ServiceResponse updateIssue(Long serviceId, IssueUpdateRequest req) {
        ServiceEntity svc = serviceRepository.findById(serviceId)
                .orElseThrow(() -> new RuntimeException("Service not found: " + serviceId));

        if (req.getIssueStatus() != null) {
            String status = req.getIssueStatus().toUpperCase();
            if (!VALID_ISSUE_STATUSES.contains(status)) {
                throw new IllegalArgumentException(
                        "Invalid issueStatus: " + req.getIssueStatus() +
                        ". Valid values: NONE, OPEN, IN_PROGRESS, RESOLVED");
            }
            svc.setIssueStatus(status);

            // Auto-clear handler when issue is resolved/closed
            if ("RESOLVED".equals(status) || "NONE".equals(status)) {
                if (req.getHandledBy() == null) svc.setHandledBy(null);
            }
        }

        if (req.getHandledBy() != null) {
            svc.setHandledBy(req.getHandledBy().isBlank() ? null : req.getHandledBy());
            // Auto-escalate to IN_PROGRESS if someone picks it up
            if ("OPEN".equals(svc.getIssueStatus()) && !req.getHandledBy().isBlank()) {
                svc.setIssueStatus("IN_PROGRESS");
                log.info("[Issue] Service '{}' picked up by '{}'", svc.getName(), req.getHandledBy());
            }
        }

        if (req.getNote() != null) {
            svc.setIssueNote(req.getNote().isBlank() ? null : req.getNote());
        }

        log.info("[Issue] Service '{}' issue updated: status={}, handledBy={}",
                svc.getName(), svc.getIssueStatus(), svc.getHandledBy());

        return toServiceResponse(serviceRepository.save(svc));
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Mapping helpers
    // ──────────────────────────────────────────────────────────────────────────

    private SystemResponse toSystemResponse(MonitoredSystem system) {
        List<ServiceEntity> services = serviceRepository.findBySystemId(system.getId());
        long runningCount     = services.stream().filter(s -> "RUNNING".equalsIgnoreCase(s.getStatus())).count();
        long downCount        = services.stream().filter(s -> "DOWN".equalsIgnoreCase(s.getStatus())).count();
        long maintenanceCount = services.stream().filter(s -> "MAINTENANCE".equalsIgnoreCase(s.getStatus())).count();

        return SystemResponse.builder()
                .id(system.getId())
                .name(system.getName())
                .domain(system.getDomain())
                .description(system.getDescription())
                .totalServices(services.size())
                .runningCount(runningCount)
                .downCount(downCount)
                .maintenanceCount(maintenanceCount)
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
                .ownerUsername(svc.getOwnerUsername())
                .status(svc.getStatus())
                .issueStatus(svc.getIssueStatus())
                .handledBy(svc.getHandledBy())
                .issueNote(svc.getIssueNote())
                .dependencies(deps)
                .build();
    }
}

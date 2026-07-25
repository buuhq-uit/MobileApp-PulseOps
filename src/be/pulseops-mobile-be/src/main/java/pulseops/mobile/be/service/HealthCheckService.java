package pulseops.mobile.be.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import pulseops.mobile.be.domain.HealthSnapshot;
import pulseops.mobile.be.domain.ServiceEntity;
import pulseops.mobile.be.dto.health.HealthSnapshotResponse;
import pulseops.mobile.be.repository.HealthSnapshotRepository;
import pulseops.mobile.be.repository.ServiceRepository;

import java.time.LocalDateTime;
import java.util.*;

@Slf4j
@Service
@RequiredArgsConstructor
public class HealthCheckService {

    private final ServiceRepository serviceRepository;
    private final HealthSnapshotRepository healthSnapshotRepository;
    private final AnomalyService anomalyService;

    /** @Lazy to avoid circular dependency: HealthCheckService -> AnomalyService -> NotificationService */
    @Lazy
    @Autowired
    private NotificationService notificationService;

    @Value("${pulseops.health-check.simulate:true}")
    private boolean simulate;

    private final Random random = new Random();

    /**
     * Check health of a single service and persist snapshot.
     * When simulate=true: 90% chance UP, 10% chance DOWN.
     * When simulate=false: attempt to call service.healthCheckUrl/actuator/health.
     */
    @Transactional
    public HealthSnapshotResponse checkService(Long serviceId) {
        ServiceEntity service = serviceRepository.findById(serviceId)
                .orElseThrow(() -> new RuntimeException("Service not found: " + serviceId));

        HealthSnapshot snapshot = simulate ? simulateHealthCheck(service) : realHealthCheck(service);

        boolean isUp = "UP".equals(snapshot.getStatus());
        String currentStatus = service.getStatus();

        // MAINTENANCE: keep status unchanged, still record health data
        if ("MAINTENANCE".equals(currentStatus)) {
            log.info("[HealthCheck] service={} is in MAINTENANCE – status preserved, health data recorded.",
                    service.getName());
        } else {
            String newStatus = isUp ? "RUNNING" : "DOWN";

            // AUTO-OPEN issue when service goes DOWN
            // Reopen if: no previous issue (NONE) OR was resolved but failed again (RESOLVED)
            // Keep IN_PROGRESS if someone is already handling it
            if ("DOWN".equals(newStatus) && !"DOWN".equals(currentStatus)) {
                String currentIssue = service.getIssueStatus();
                if ("NONE".equals(currentIssue) || "RESOLVED".equals(currentIssue)) {
                    service.setIssueStatus("OPEN");
                    log.warn("[Issue] Service '{}' went DOWN – issueStatus set to OPEN (was: {})",
                            service.getName(), currentIssue);
                }
                // If IN_PROGRESS: someone is already on it, keep status unchanged

                // Notify: service went DOWN (immediate alert, regardless of anomaly score)
                notificationService.sendStatusChangeAlert(service, currentStatus, newStatus);
            }

            // AUTO-RESOLVE issue when service recovers (was OPEN, no one handling)
            if ("RUNNING".equals(newStatus) && "DOWN".equals(currentStatus)) {
                if ("OPEN".equals(service.getIssueStatus())) {
                    service.setIssueStatus("RESOLVED");
                    log.info("[Issue] Service '{}' recovered – issueStatus auto-set to RESOLVED", service.getName());
                }

                // Notify: service recovered (let team know issue may be closed)
                notificationService.sendStatusChangeAlert(service, currentStatus, newStatus);
            }

            service.setStatus(newStatus);
        }

        serviceRepository.save(service);
        healthSnapshotRepository.save(snapshot);
        log.info("[HealthCheck] service={} status={} responseTime={}ms",
                service.getName(), snapshot.getStatus(), snapshot.getResponseTimeMs());

        // Trigger anomaly evaluation (handles MAINTENANCE internally)
        anomalyService.evaluate(service);

        return toResponse(snapshot, service);
    }

    /** Check all services */
    @Transactional
    public List<HealthSnapshotResponse> checkAllServices() {
        List<ServiceEntity> services = serviceRepository.findAll();
        List<HealthSnapshotResponse> results = new ArrayList<>();
        for (ServiceEntity svc : services) {
            try {
                results.add(checkService(svc.getId()));
            } catch (Exception e) {
                log.error("Error checking service {}: {}", svc.getName(), e.getMessage());
            }
        }
        return results;
    }

    /** Get latest health snapshot for a service */
    @Transactional(readOnly = true)
    public HealthSnapshotResponse getLatestHealth(Long serviceId) {
        ServiceEntity service = serviceRepository.findById(serviceId)
                .orElseThrow(() -> new RuntimeException("Service not found: " + serviceId));

        HealthSnapshot snapshot = healthSnapshotRepository
                .findTopByServiceIdOrderByCheckedAtDesc(serviceId)
                .orElse(null);

        if (snapshot == null) {
            return HealthSnapshotResponse.builder()
                    .serviceId(serviceId)
                    .serviceName(service.getName())
                    .status("UNKNOWN")
                    .details("No health check data available yet")
                    .checkedAt(LocalDateTime.now())
                    .build();
        }
        return toResponse(snapshot, service);
    }

    // ────────────────────────────────────────────────────────────────────────
    // Private helpers
    // ────────────────────────────────────────────────────────────────────────

    private HealthSnapshot simulateHealthCheck(ServiceEntity service) {
        // Infrastructure services (DB, Cache, MQ) always UP in simulation
        boolean isInfra = List.of("Database", "Cache", "Message Queue")
                .contains(service.getServiceType());

        // 90% UP for regular services, 100% UP for infra
        boolean isUp = isInfra || random.nextDouble() > 0.10;

        int responseTime = isUp ? (50 + random.nextInt(450)) : 0;
        double errorRate = isUp ? (random.nextDouble() * 0.05) : 1.0;

        String details = buildMockDetails(isUp, service.getName());

        return HealthSnapshot.builder()
                .service(service)
                .status(isUp ? "UP" : "DOWN")
                .responseTimeMs(responseTime)
                .errorRate(errorRate)
                .details(details)
                .checkedAt(LocalDateTime.now())
                .build();
    }

    private HealthSnapshot realHealthCheck(ServiceEntity service) {
        // Fallback to simulate if no healthCheckUrl is configured
        if (service.getHealthCheckUrl() == null || service.getHealthCheckUrl().isBlank()) {
            log.warn("No healthCheckUrl for service {}. Falling back to simulate.", service.getName());
            return simulateHealthCheck(service);
        }

        long startTime = System.currentTimeMillis();
        try {
            org.springframework.web.client.RestTemplate restTemplate = new org.springframework.web.client.RestTemplate();
            String url = service.getHealthCheckUrl();
            if (!url.contains("/actuator")) {
                url = url + "/actuator/health";
            }
            String response = restTemplate.getForObject(url, String.class);
            int responseTime = (int) (System.currentTimeMillis() - startTime);
            boolean isUp = response != null && response.contains("\"status\":\"UP\"");

            return HealthSnapshot.builder()
                    .service(service)
                    .status(isUp ? "UP" : "DOWN")
                    .responseTimeMs(responseTime)
                    .errorRate(isUp ? 0.0 : 1.0)
                    .details(response)
                    .checkedAt(LocalDateTime.now())
                    .build();
        } catch (Exception e) {
            int responseTime = (int) (System.currentTimeMillis() - startTime);
            log.warn("Health check failed for {}: {}", service.getName(), e.getMessage());
            return HealthSnapshot.builder()
                    .service(service)
                    .status("DOWN")
                    .responseTimeMs(responseTime)
                    .errorRate(1.0)
                    .details("{\"error\": \"" + e.getMessage() + "\"}")
                    .checkedAt(LocalDateTime.now())
                    .build();
        }
    }

    private String buildMockDetails(boolean isUp, String serviceName) {
        if (isUp) {
            return String.format("{\"status\":\"UP\",\"service\":\"%s\",\"source\":\"mock\"}", serviceName);
        } else {
            return String.format("{\"status\":\"DOWN\",\"service\":\"%s\",\"source\":\"mock\",\"error\":\"Connection refused\"}", serviceName);
        }
    }

    private HealthSnapshotResponse toResponse(HealthSnapshot snapshot, ServiceEntity service) {
        return HealthSnapshotResponse.builder()
                .id(snapshot.getId())
                .serviceId(service.getId())
                .serviceName(service.getName())
                .status(snapshot.getStatus())
                .responseTimeMs(snapshot.getResponseTimeMs())
                .errorRate(snapshot.getErrorRate())
                .details(snapshot.getDetails())
                .checkedAt(snapshot.getCheckedAt())
                .build();
    }
}

package pulseops.mobile.be.service;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import pulseops.mobile.be.domain.AnomalyEvent;
import pulseops.mobile.be.domain.HealthSnapshot;
import pulseops.mobile.be.domain.ServiceEntity;
import pulseops.mobile.be.dto.anomaly.AnomalyResponse;
import pulseops.mobile.be.repository.AnomalyEventRepository;
import pulseops.mobile.be.repository.HealthSnapshotRepository;
import pulseops.mobile.be.repository.ServiceRepository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Collectors;

/**
 * Simple Anomaly Detection:
 * - Score = fraction of DOWN snapshots in last N checks
 * - 0.0 = all UP (normal)
 * - 1.0 = all DOWN (critical)
 * - Severity: NORMAL (<0.3), WARNING (0.3-0.7), CRITICAL (>=0.7)
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class AnomalyService {

    private static final int WINDOW_SIZE = 10; // last 10 health checks

    private final HealthSnapshotRepository healthSnapshotRepository;
    private final AnomalyEventRepository anomalyEventRepository;
    private final ServiceRepository serviceRepository;

    /** @Lazy to break circular dependency: AnomalyService <-> NotificationService */
    @Lazy
    @Autowired
    private NotificationService notificationService;

    @Value("${pulseops.anomaly.threshold:0.7}")
    private double anomalyThreshold;

    /**
     * Evaluate anomaly score for a service based on recent health snapshots.
     */
    @Transactional
    public AnomalyEvent evaluate(ServiceEntity service) {
        List<HealthSnapshot> recent = healthSnapshotRepository
                .findLatestByServiceId(service.getId(), WINDOW_SIZE);

        if (recent.isEmpty()) {
            return null;
        }

        long downCount = recent.stream()
                .filter(h -> "DOWN".equalsIgnoreCase(h.getStatus()))
                .count();

        double score = (double) downCount / recent.size();
        String severity = determineSeverity(score);
        String reason = buildReason(score, downCount, recent.size(), service.getName());

        AnomalyEvent event = AnomalyEvent.builder()
                .service(service)
                .score(score)
                .severity(severity)
                .reason(reason)
                .notificationSent(false)
                .evaluatedAt(LocalDateTime.now())
                .build();

        anomalyEventRepository.save(event);
        log.info("[Anomaly] service={} score={} severity={}", service.getName(), score, severity);

        // Trigger push notification for WARNING / CRITICAL
        // EXCEPTION: MAINTENANCE mode = no notification (planned downtime)
        if (!"NORMAL".equals(severity) && !"MAINTENANCE".equals(service.getStatus())) {
            notificationService.sendAnomalyAlert(event, service);
        } else if ("MAINTENANCE".equals(service.getStatus()) && !"NORMAL".equals(severity)) {
            log.info("[Anomaly] Service '{}' is MAINTENANCE – score={} severity={}, notification suppressed.",
                    service.getName(), score, severity);
        }

        return event;
    }

    /**
     * Get latest anomaly score for a service.
     */
    @Transactional(readOnly = true)
    public AnomalyResponse getLatestAnomaly(Long serviceId) {
        ServiceEntity service = serviceRepository.findById(serviceId)
                .orElseThrow(() -> new RuntimeException("Service not found: " + serviceId));

        return anomalyEventRepository.findTopByServiceIdOrderByEvaluatedAtDesc(serviceId)
                .map(event -> toResponse(event, service))
                .orElse(AnomalyResponse.builder()
                        .serviceId(serviceId)
                        .serviceName(service.getName())
                        .serviceKey(service.getServiceKey())
                        .systemId(service.getSystem().getId())
                        .systemName(service.getSystem().getName())
                        .systemDomain(service.getSystem().getDomain())
                        .score(0.0)
                        .severity("UNKNOWN")
                        .reason("No anomaly data available yet")
                        .evaluatedAt(LocalDateTime.now())
                        .build());
    }

    /**
     * Evaluate all services and return summary.
     */
    @Transactional
    public List<AnomalyResponse> evaluateAll() {
        List<ServiceEntity> services = serviceRepository.findAll();
        return services.stream()
                .map(svc -> {
                    AnomalyEvent event = evaluate(svc);
                    return event != null ? toResponse(event, svc) : AnomalyResponse.builder()
                            .serviceId(svc.getId())
                            .serviceName(svc.getName())
                            .serviceKey(svc.getServiceKey())
                            .systemId(svc.getSystem().getId())
                            .systemName(svc.getSystem().getName())
                            .systemDomain(svc.getSystem().getDomain())
                            .score(0.0)
                            .severity("UNKNOWN")
                            .reason("No data")
                            .evaluatedAt(LocalDateTime.now())
                            .build();
                })
                .collect(Collectors.toList());
    }

    private String determineSeverity(double score) {
        if (score >= anomalyThreshold) return "CRITICAL";
        if (score >= 0.3) return "WARNING";
        return "NORMAL";
    }

    private String buildReason(double score, long downCount, int total, String serviceName) {
        if (score == 0.0) return String.format("%s is healthy (%d/%d checks passed)", serviceName, total, total);
        if (score >= 1.0) return String.format("%s is DOWN in all recent checks (%d/%d)", serviceName, downCount, total);
        return String.format("%s had %d DOWN out of last %d checks (score=%.2f)", serviceName, downCount, total, score);
    }

    private AnomalyResponse toResponse(AnomalyEvent event, ServiceEntity service) {
        return AnomalyResponse.builder()
                .serviceId(service.getId())
                .serviceName(service.getName())
                .serviceKey(service.getServiceKey())
                .systemId(service.getSystem().getId())
                .systemName(service.getSystem().getName())
                .systemDomain(service.getSystem().getDomain())
                .score(event.getScore())
                .severity(event.getSeverity())
                .reason(event.getReason())
                .evaluatedAt(event.getEvaluatedAt())
                .build();
    }
}

package pulseops.mobile.be.controller;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import pulseops.mobile.be.dto.anomaly.AnomalyResponse;
import pulseops.mobile.be.dto.health.HealthSnapshotResponse;
import pulseops.mobile.be.service.AnomalyService;
import pulseops.mobile.be.service.HealthCheckService;

import java.util.List;

@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
@Tag(name = "Health Check & Anomaly", description = "Service health monitoring and anomaly detection")
@SecurityRequirement(name = "bearerAuth")
public class HealthCheckController {

    private final HealthCheckService healthCheckService;
    private final AnomalyService anomalyService;

    // ── Health Check ──────────────────────────────────────────────────────────

    @PostMapping("/health-check/trigger")
    @Operation(summary = "Trigger health check for all services manually")
    public ResponseEntity<List<HealthSnapshotResponse>> triggerAll() {
        return ResponseEntity.ok(healthCheckService.checkAllServices());
    }

    @PostMapping("/health-check/services/{id}/trigger")
    @Operation(summary = "Trigger health check for a specific service")
    public ResponseEntity<HealthSnapshotResponse> triggerOne(@PathVariable Long id) {
        return ResponseEntity.ok(healthCheckService.checkService(id));
    }

    @GetMapping("/services/{id}/health")
    @Operation(summary = "Get latest health snapshot for a service")
    public ResponseEntity<HealthSnapshotResponse> getLatestHealth(@PathVariable Long id) {
        return ResponseEntity.ok(healthCheckService.getLatestHealth(id));
    }

    // ── Anomaly ───────────────────────────────────────────────────────────────

    @GetMapping("/services/{id}/anomaly")
    @Operation(summary = "Get latest anomaly score for a service")
    public ResponseEntity<AnomalyResponse> getAnomaly(@PathVariable Long id) {
        return ResponseEntity.ok(anomalyService.getLatestAnomaly(id));
    }

    @PostMapping("/anomaly/evaluate-all")
    @Operation(summary = "Evaluate anomaly score for all services")
    public ResponseEntity<List<AnomalyResponse>> evaluateAll() {
        return ResponseEntity.ok(anomalyService.evaluateAll());
    }
}

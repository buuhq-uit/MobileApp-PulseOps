package pulseops.mobile.be.controller;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import pulseops.mobile.be.dto.service.IssueUpdateRequest;
import pulseops.mobile.be.dto.service.MaintenanceRequest;
import pulseops.mobile.be.dto.service.ServiceResponse;
import pulseops.mobile.be.dto.system.SystemResponse;
import pulseops.mobile.be.service.SystemService;

import java.util.List;

@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
@Tag(name = "Systems & Services", description = "Monitored systems and services information")
@SecurityRequirement(name = "bearerAuth")
public class SystemController {

    private final SystemService systemService;

    @GetMapping("/systems")
    @Operation(summary = "Get all monitored systems")
    public ResponseEntity<List<SystemResponse>> getAllSystems() {
        return ResponseEntity.ok(systemService.getAllSystems());
    }

    @GetMapping("/systems/{id}")
    @Operation(summary = "Get system by ID")
    public ResponseEntity<SystemResponse> getSystemById(@PathVariable Long id) {
        return ResponseEntity.ok(systemService.getSystemById(id));
    }

    @GetMapping("/systems/{id}/services")
    @Operation(summary = "Get all services of a system")
    public ResponseEntity<List<ServiceResponse>> getServicesBySystem(@PathVariable Long id) {
        return ResponseEntity.ok(systemService.getServicesBySystemId(id));
    }

    @GetMapping("/services/{id}")
    @Operation(summary = "Get service detail by ID")
    public ResponseEntity<ServiceResponse> getServiceById(@PathVariable Long id) {
        return ResponseEntity.ok(systemService.getServiceById(id));
    }

    // ── Maintenance ──────────────────────────────────────────────────────────

    @PutMapping("/services/{id}/maintenance")
    @Operation(
        summary = "Toggle maintenance mode",
        description = "Set MAINTENANCE to suppress anomaly alerts during planned downtime. " +
                      "Health check still runs and data is recorded."
    )
    public ResponseEntity<ServiceResponse> setMaintenance(
            @PathVariable Long id,
            @RequestBody MaintenanceRequest req) {
        return ResponseEntity.ok(systemService.setMaintenance(id, req));
    }

    // ── Issue tracking ───────────────────────────────────────────────────────

    @PutMapping("/services/{id}/issue")
    @Operation(
        summary = "Update issue tracking",
        description = "Update issue status (OPEN/IN_PROGRESS/RESOLVED/NONE) and assign a handler. " +
                      "Assigning handledBy auto-escalates OPEN → IN_PROGRESS."
    )
    public ResponseEntity<ServiceResponse> updateIssue(
            @PathVariable Long id,
            @RequestBody IssueUpdateRequest req) {
        return ResponseEntity.ok(systemService.updateIssue(id, req));
    }
}

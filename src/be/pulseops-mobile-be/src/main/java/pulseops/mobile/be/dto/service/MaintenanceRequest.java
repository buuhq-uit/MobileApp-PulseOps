package pulseops.mobile.be.dto.service;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Request body for updating a service's maintenance mode.
 * PUT /api/services/{id}/maintenance
 */
@Data
public class MaintenanceRequest {
    /** true = bật MAINTENANCE, false = tắt (restore về RUNNING) */
    private boolean enabled;

    /** Lý do bảo trì (bắt buộc khi enabled=true) */
    private String reason;
}

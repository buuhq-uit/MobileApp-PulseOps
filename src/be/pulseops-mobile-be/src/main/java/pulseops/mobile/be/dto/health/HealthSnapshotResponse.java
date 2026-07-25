package pulseops.mobile.be.dto.health;

import lombok.Builder;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@Builder
public class HealthSnapshotResponse {
    private Long id;
    private Long serviceId;
    private String serviceName;
    private String status;
    private Integer responseTimeMs;
    private Double errorRate;
    private String details;
    private LocalDateTime checkedAt;
}

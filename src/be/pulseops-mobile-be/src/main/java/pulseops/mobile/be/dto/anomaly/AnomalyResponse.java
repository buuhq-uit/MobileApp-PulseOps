package pulseops.mobile.be.dto.anomaly;

import lombok.Builder;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@Builder
public class AnomalyResponse {
    private Long serviceId;
    private String serviceName;
    private String serviceKey;
    // ── System info ──
    private Long systemId;
    private String systemName;
    private String systemDomain;
    // ── Anomaly data ──
    private Double score;
    private String severity;
    private String reason;
    private LocalDateTime evaluatedAt;
}

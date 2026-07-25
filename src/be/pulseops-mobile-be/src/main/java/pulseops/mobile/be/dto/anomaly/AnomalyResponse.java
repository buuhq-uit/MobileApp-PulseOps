package pulseops.mobile.be.dto.anomaly;

import lombok.Builder;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@Builder
public class AnomalyResponse {
    private Long serviceId;
    private String serviceName;
    private Double score;
    private String severity;
    private String reason;
    private LocalDateTime evaluatedAt;
}

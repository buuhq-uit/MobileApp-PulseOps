package pulseops.mobile.be.dto.service;

import lombok.Builder;
import lombok.Data;

import java.util.List;

@Data
@Builder
public class ServiceResponse {
    private Long id;
    private String serviceKey;
    private String name;
    private String version;
    private String description;
    private String serviceType;
    private String sourceRepo;
    private String ownerUsername;
    private String status;
    // ── Issue tracking ──
    private String issueStatus;   // NONE | OPEN | IN_PROGRESS | RESOLVED
    private String handledBy;     // username xử lý
    private String issueNote;     // ghi chú về sự cố / bảo trì
    private List<DependencyInfo> dependencies;

    @Data
    @Builder
    public static class DependencyInfo {
        private Long id;
        private String serviceKey;
        private String name;
        private String serviceType;
        private String status;
    }
}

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
    private String status;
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

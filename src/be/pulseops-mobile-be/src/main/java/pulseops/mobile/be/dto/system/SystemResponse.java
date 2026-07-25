package pulseops.mobile.be.dto.system;

import lombok.Builder;
import lombok.Data;

import java.util.List;

@Data
@Builder
public class SystemResponse {
    private Long id;
    private String name;
    private String domain;
    private String description;
    private int totalServices;
    private long runningCount;
    private long downCount;
    private long maintenanceCount; // số service đang trong chế độ bảo trì
}

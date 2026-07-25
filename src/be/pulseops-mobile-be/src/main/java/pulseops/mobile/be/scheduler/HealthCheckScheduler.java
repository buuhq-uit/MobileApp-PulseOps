package pulseops.mobile.be.scheduler;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import pulseops.mobile.be.service.HealthCheckService;

@Slf4j
@Component
@RequiredArgsConstructor
public class HealthCheckScheduler {

    private final HealthCheckService healthCheckService;

    /**
     * Run health check for all services every 60 seconds.
     * Interval configurable via pulseops.health-check.interval-ms (but @Scheduled needs fixed value).
     * Default: every 60000ms = 1 minute.
     */
    @Scheduled(fixedDelayString = "${pulseops.health-check.interval-ms:60000}")
    public void runHealthChecks() {
        log.info("[Scheduler] Starting health check for all services...");
        try {
            var results = healthCheckService.checkAllServices();
            long upCount = results.stream().filter(r -> "UP".equals(r.getStatus())).count();
            long downCount = results.stream().filter(r -> "DOWN".equals(r.getStatus())).count();
            log.info("[Scheduler] Health check completed: {} services checked, {} UP, {} DOWN",
                    results.size(), upCount, downCount);
        } catch (Exception e) {
            log.error("[Scheduler] Health check run failed: {}", e.getMessage(), e);
        }
    }
}

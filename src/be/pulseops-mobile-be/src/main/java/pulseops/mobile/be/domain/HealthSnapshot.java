package pulseops.mobile.be.domain;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

@Entity
@Table(name = "health_snapshots")
@Getter @Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class HealthSnapshot {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "service_id", nullable = false)
    private ServiceEntity service;

    /** UP | DOWN | UNKNOWN */
    @Column(nullable = false, length = 20)
    private String status;

    /** Response time in milliseconds */
    @Column(name = "response_time_ms")
    private Integer responseTimeMs;

    /** Error rate: 0.0 – 1.0 */
    @Column(name = "error_rate")
    @Builder.Default
    private Double errorRate = 0.0;

    /** Raw JSON detail from actuator/health or mock */
    @Column(columnDefinition = "TEXT")
    private String details;

    @Column(name = "checked_at", nullable = false)
    private LocalDateTime checkedAt;

    @PrePersist
    protected void onCreate() {
        if (checkedAt == null) checkedAt = LocalDateTime.now();
    }
}

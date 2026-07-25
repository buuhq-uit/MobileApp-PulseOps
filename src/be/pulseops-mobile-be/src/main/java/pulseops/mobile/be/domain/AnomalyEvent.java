package pulseops.mobile.be.domain;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;

@Entity
@Table(name = "anomaly_events")
@Getter @Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class AnomalyEvent {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "service_id", nullable = false)
    private ServiceEntity service;

    /** 0.0 – 1.0 anomaly score */
    @Column(nullable = false)
    private Double score;

    /** NORMAL | WARNING | CRITICAL */
    @Column(nullable = false, length = 20)
    @Builder.Default
    private String severity = "NORMAL";

    @Column(length = 500)
    private String reason;

    @Column(name = "notification_sent")
    @Builder.Default
    private Boolean notificationSent = false;

    @Column(name = "evaluated_at", nullable = false)
    private LocalDateTime evaluatedAt;

    @PrePersist
    protected void onCreate() {
        if (evaluatedAt == null) evaluatedAt = LocalDateTime.now();
    }
}

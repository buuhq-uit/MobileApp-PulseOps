package pulseops.mobile.be.domain;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "services")
@Getter @Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ServiceEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "system_id", nullable = false)
    private MonitoredSystem system;

    @Column(name = "service_key", nullable = false, unique = true, length = 50)
    private String serviceKey;

    @Column(nullable = false, length = 150)
    private String name;

    @Column(length = 20)
    private String version;

    @Column(length = 500)
    private String description;

    @Column(name = "service_type", length = 50)
    private String serviceType;

    @Column(name = "health_check_url", length = 500)
    private String healthCheckUrl;

    @Column(name = "source_repo", length = 500)
    private String sourceRepo;

    /** RUNNING | DOWN | UNKNOWN */
    @Column(nullable = false, length = 20)
    @Builder.Default
    private String status = "RUNNING";

    /** Services that this service depends on */
    @ManyToMany(fetch = FetchType.LAZY)
    @JoinTable(
            name = "service_dependencies",
            joinColumns = @JoinColumn(name = "service_id"),
            inverseJoinColumns = @JoinColumn(name = "depends_on_id")
    )
    @Builder.Default
    private List<ServiceEntity> dependencies = new ArrayList<>();

    @OneToMany(mappedBy = "service", cascade = CascadeType.ALL, orphanRemoval = true)
    @Builder.Default
    private List<HealthSnapshot> healthSnapshots = new ArrayList<>();

    @Column(name = "created_at", nullable = false, updatable = false)
    private LocalDateTime createdAt;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;

    @PrePersist
    protected void onCreate() {
        createdAt = LocalDateTime.now();
        updatedAt = LocalDateTime.now();
    }

    @PreUpdate
    protected void onUpdate() {
        updatedAt = LocalDateTime.now();
    }
}

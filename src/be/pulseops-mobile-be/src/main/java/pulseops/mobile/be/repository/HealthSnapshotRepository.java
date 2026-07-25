package pulseops.mobile.be.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import pulseops.mobile.be.domain.HealthSnapshot;

import java.util.List;
import java.util.Optional;

@Repository
public interface HealthSnapshotRepository extends JpaRepository<HealthSnapshot, Long> {

    /** Lấy snapshot mới nhất của một service */
    Optional<HealthSnapshot> findTopByServiceIdOrderByCheckedAtDesc(Long serviceId);

    /** Lấy N snapshots gần nhất (dùng cho anomaly detection) */
    @Query("SELECT h FROM HealthSnapshot h WHERE h.service.id = :serviceId ORDER BY h.checkedAt DESC LIMIT :limit")
    List<HealthSnapshot> findLatestByServiceId(@Param("serviceId") Long serviceId, @Param("limit") int limit);

    List<HealthSnapshot> findByServiceIdOrderByCheckedAtDesc(Long serviceId);
}

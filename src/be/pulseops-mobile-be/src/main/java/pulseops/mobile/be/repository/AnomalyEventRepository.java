package pulseops.mobile.be.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import pulseops.mobile.be.domain.AnomalyEvent;

import java.util.Optional;

@Repository
public interface AnomalyEventRepository extends JpaRepository<AnomalyEvent, Long> {

    Optional<AnomalyEvent> findTopByServiceIdOrderByEvaluatedAtDesc(Long serviceId);

    /** Các event chưa gửi notification */
    java.util.List<AnomalyEvent> findByNotificationSentFalseAndScoreGreaterThanEqual(Double threshold);

    /** Các event đã gửi notification, xếp theo thời gian mới nhất */
    java.util.List<AnomalyEvent> findByNotificationSentTrueOrderByEvaluatedAtDesc();
}

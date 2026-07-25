package pulseops.mobile.be.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import pulseops.mobile.be.domain.MonitoredSystem;

@Repository
public interface SystemRepository extends JpaRepository<MonitoredSystem, Long> {
}

package pulseops.mobile.be.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import pulseops.mobile.be.domain.MonitoredSystem;

import java.util.Optional;

@Repository
public interface SystemRepository extends JpaRepository<MonitoredSystem, Long> {
    Optional<MonitoredSystem> findByName(String name);
}

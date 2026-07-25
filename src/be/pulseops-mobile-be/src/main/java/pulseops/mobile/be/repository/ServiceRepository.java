package pulseops.mobile.be.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import pulseops.mobile.be.domain.ServiceEntity;

import java.util.List;
import java.util.Optional;

@Repository
public interface ServiceRepository extends JpaRepository<ServiceEntity, Long> {
    List<ServiceEntity> findBySystemId(Long systemId);
    Optional<ServiceEntity> findByServiceKey(String serviceKey);
}

package pulseops.mobile.be.config;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;
import pulseops.mobile.be.domain.*;
import pulseops.mobile.be.repository.*;

import java.util.List;

/**
 * Seeds initial data (roles, users, system, services) on first startup.
 * Safe to run multiple times – checks existence before inserting.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class DataInitializer implements ApplicationRunner {

    private final RoleRepository roleRepository;
    private final UserRepository userRepository;
    private final SystemRepository systemRepository;
    private final ServiceRepository serviceRepository;
    private final PasswordEncoder passwordEncoder;

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        seedRoles();
        seedUsers();
        seedSystem();
        seedServices();
        seedSampleSystem();   // second demo system, idempotent
        log.info("[DataInitializer] Seed data ready.");
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Roles
    // ──────────────────────────────────────────────────────────────────────────
    private void seedRoles() {
        if (roleRepository.count() > 0) return;
        roleRepository.saveAll(List.of(
                Role.builder().name("ADMIN").description("Administrator with full access").build(),
                Role.builder().name("VIEWER").description("Read-only access").build()
        ));
        log.info("[DataInitializer] Roles seeded.");
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Users
    // ──────────────────────────────────────────────────────────────────────────
    private void seedUsers() {
        if (userRepository.count() > 0) return;

        Role adminRole  = roleRepository.findByName("ADMIN").orElseThrow();
        Role viewerRole = roleRepository.findByName("VIEWER").orElseThrow();

        String defaultPassword = passwordEncoder.encode("admin123");

        // ── System admin ──
        User admin = User.builder()
                .username("admin")
                .email("admin@pulseops.local")
                .passwordHash(defaultPassword)
                .enabled(true)
                .build();
        admin.getRoles().add(adminRole);

        // ── Generic read-only viewer ──
        User viewer = User.builder()
                .username("viewer")
                .email("viewer@pulseops.local")
                .passwordHash(defaultPassword)
                .enabled(true)
                .build();
        viewer.getRoles().add(viewerRole);

        // ── Service owner: buu.huynh ──
        User buuHuynh = User.builder()
                .username("buu.huynh")
                .email("buu.huynh@pulseops.local")
                .passwordHash(defaultPassword)
                .enabled(true)
                .build();
        buuHuynh.getRoles().add(viewerRole);

        // ── Service owner: hoang.tran ──
        User hoangTran = User.builder()
                .username("hoang.tran")
                .email("hoang.tran@pulseops.local")
                .passwordHash(defaultPassword)
                .enabled(true)
                .build();
        hoangTran.getRoles().add(viewerRole);

        userRepository.saveAll(List.of(admin, viewer, buuHuynh, hoangTran));
        log.info("[DataInitializer] Users seeded: admin, viewer, buu.huynh, hoang.tran (all password: admin123)");
    }

    // ──────────────────────────────────────────────────────────────────────────
    // System
    // ──────────────────────────────────────────────────────────────────────────
    private void seedSystem() {
        if (systemRepository.count() > 0) return;

        MonitoredSystem system = MonitoredSystem.builder()
                .name("Omni System")
                .domain("Finance")
                .description("Hệ thống quản lý tài chính cá nhân tích hợp")
                .build();
        systemRepository.save(system);
        log.info("[DataInitializer] System seeded.");
    }

    // ──────────────────────────────────────────────────────────────────────────
    // Services (12 Omni services with owner assignment)
    // ──────────────────────────────────────────────────────────────────────────
    private void seedServices() {
        if (serviceRepository.count() > 0) return;

        MonitoredSystem system = systemRepository.findAll().get(0);

        // ── Layer 3: Infrastructure ──
        ServiceEntity postgres = svc(system, "SVC_10", "Omni Postgres DB", "Database",
                "Database", "RUNNING", null, "hoang.tran");
        ServiceEntity redis = svc(system, "SVC_11", "Omni Redis", "Cache",
                "Cache", "RUNNING", null, "hoang.tran");
        ServiceEntity rabbit = svc(system, "SVC_12", "Omni RabbitMQ", "Message Queue",
                "Message Queue", "RUNNING", null, "buu.huynh");
        serviceRepository.saveAll(List.of(postgres, redis, rabbit));

        // ── Layer 2: Identity ──
        ServiceEntity identity = svc(system, "SVC_9", "Omni Identity Provider",
                "Hệ thống quản lý người dùng", "Api", "RUNNING",
                "github.com/kitarooo/Omni-Identity-Provider", "buu.huynh");
        identity.getDependencies().add(postgres);
        serviceRepository.save(identity);

        // ── Layer 2: Core APIs ──
        ServiceEntity portalApi = svc(system, "SVC_2", "Omni Portal Api",
                "API cho ứng dụng web quản lý tài chính cá nhân", "Api", "RUNNING",
                "github.com/kitarooo/Omni-portal-api", "buu.huynh");
        portalApi.getDependencies().addAll(List.of(postgres, redis, rabbit));

        ServiceEntity mobileApi = svc(system, "SVC_4", "Omni Mobile Api",
                "API cho ứng dụng di động quản lý tài chính cá nhân", "Api", "RUNNING",
                "github.com/kitarooo/Omni-MobileApp-Api", "buu.huynh");
        mobileApi.getDependencies().addAll(List.of(postgres, redis, rabbit));

        ServiceEntity repaymentApi = svc(system, "SVC_5", "Omni RePayment Api",
                "Hệ thống API xử lý thanh toán", "Api", "RUNNING",
                "github.com/kitarooo/Omni-Repayment-Api", "hoang.tran");
        repaymentApi.getDependencies().addAll(List.of(postgres, redis, rabbit));

        ServiceEntity repaymentJob = svc(system, "SVC_6", "Omni RePayment Job",
                "Hệ thống xử lý thanh toán", "Job", "RUNNING",
                "github.com/kitarooo/Omni-Repayment-Job", "hoang.tran");
        repaymentJob.getDependencies().addAll(List.of(postgres, redis, rabbit));

        ServiceEntity notification = svc(system, "SVC_8", "Omni Notification",
                "Hệ thống thông báo", "Api", "RUNNING",
                "github.com/kitarooo/Omni-Notification", "hoang.tran");
        notification.getDependencies().addAll(List.of(postgres, redis, rabbit));

        ServiceEntity report = svc(system, "SVC_7", "Omni Report",
                "Hệ thống báo cáo tài chính", "Website", "RUNNING",
                "github.com/kitarooo/Omni-Report", "hoang.tran");
        report.getDependencies().addAll(List.of(postgres, redis, rabbit));

        serviceRepository.saveAll(List.of(portalApi, mobileApi, repaymentApi, repaymentJob, notification, report));

        // ── Layer 1: Frontends ──
        ServiceEntity portal = svc(system, "SVC_1", "Omni Portal",
                "Hệ thống quản lý tài chính cá nhân", "Website", "RUNNING",
                "github.com/kitarooo/Omni-portal", "buu.huynh");
        serviceRepository.save(portal);

        ServiceEntity mobileApp = svc(system, "SVC_3", "Omni Mobile App",
                "Ứng dụng di động quản lý tài chính cá nhân", "Mobile App", "RUNNING",
                "github.com/kitarooo/Omni-MobileApp", "buu.huynh");
        mobileApp.getDependencies().add(mobileApi);
        serviceRepository.save(mobileApp);

        log.info("[DataInitializer] 12 Omni services seeded with owner assignments.");
    }

    // ─────────────────────────────────────────────────────────────────────────────
    // Sample System – second demo system (idempotent, checked by name)
    // ─────────────────────────────────────────────────────────────────────────────
    private void seedSampleSystem() {
        if (systemRepository.findByName("Sample System").isPresent()) {
            log.info("[DataInitializer] Sample System already exists, skipping.");
            return;
        }

        // ── Create system ──
        MonitoredSystem sample = MonitoredSystem.builder()
                .name("Sample System")
                .domain("Demo")
                .description("Hệ thống mẫu dùng để demo các tính năng của PulseOps")
                .build();
        systemRepository.save(sample);

        // ── Infrastructure ──
        ServiceEntity sampleDb = svc(sample, "SAMPLE_DB", "Sample Database",
                "PostgreSQL database của Sample System", "Database", "RUNNING",
                null, "hoang.tran");
        serviceRepository.save(sampleDb);

        // ── Backend API ──
        ServiceEntity sampleApi = svc(sample, "SAMPLE_API", "Sample API",
                "REST API xử lý nghiệp vụ chính của Sample System", "Api", "RUNNING",
                "github.com/kitarooo/Sample-Api", "buu.huynh");
        sampleApi.getDependencies().add(sampleDb);
        serviceRepository.save(sampleApi);

        log.info("[DataInitializer] Sample System seeded: 2 services (Sample Database, Sample API)");
    }

    // ─────────────────────────────────────────────────────────────────────────────
    // Helper
    // ─────────────────────────────────────────────────────────────────────────────
    private ServiceEntity svc(MonitoredSystem system, String key, String name,
                               String description, String type, String status,
                               String repo, String ownerUsername) {
        return ServiceEntity.builder()
                .system(system)
                .serviceKey(key)
                .name(name)
                .version("1.0.0")
                .description(description)
                .serviceType(type)
                .status(status)
                .sourceRepo(repo)
                .ownerUsername(ownerUsername)
                .build();
    }
}

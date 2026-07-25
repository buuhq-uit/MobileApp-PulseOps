# sample content for project context documentation

## 1. Kiến trúc hệ thống

```
┌─────────────────────────────────────────┐
│           PulseOps Mobile App           │  ← Flutter
│  (Màn hình dashboard, alert, detail)    │
└──────────────────┬──────────────────────┘
                   │  REST API + JWT
                   ▼
┌─────────────────────────────────────────┐
│         PulseOps Backend                │  ← Spring Boot :8080
│                                         │
│  ┌──────────┐  ┌────────────────────┐   │
│  │ Auth API │  │ System/Service API │   │
│  └──────────┘  └────────────────────┘   │
│                                         │
│  ┌──────────────────────────────────┐   │
│  │       Health Check Scheduler     │   │
│  │  (mỗi 60 giây – tự động chạy)   │   │
│  └───────────────┬──────────────────┘   │
│                  │                      │
│  ┌───────────────▼──────────────────┐   │
│  │       Anomaly Detection Engine   │   │
│  │  score = DOWN / 10 lần gần nhất  │   │
│  └───────────────┬──────────────────┘   │
│                  │ WARNING / CRITICAL   │
│  ┌───────────────▼──────────────────┐   │
│  │      FCM Notification Service    │   │
│  │  Gửi push tới thiết bị người dùng│   │
│  └──────────────────────────────────┘   │
│                                         │
└──────────────────┬──────────────────────┘
                   │
                   ▼
┌─────────────────────────────────────────┐
│           PostgreSQL Database           │
│  users, roles, systems, services,       │
│  health_snapshots, anomaly_events       │
└─────────────────────────────────────────┘
```

---

## 2. File Structure



```text
src/main/
├── java/pulseops/mobile/be/
│   ├── MobileBeApp.java              ← @EnableScheduling thêm
│   ├── config/
│   │   ├── FcmConfig.java            ← Firebase init (conditional)
│   │   ├── GlobalExceptionHandler.java
│   │   └── OpenApiConfig.java        ← Swagger + JWT scheme
│   ├── controller/
│   │   ├── AuthController.java       ← POST /api/auth/login|register
│   │   ├── SystemController.java     ← GET /api/systems/**  /api/services/**
│   │   ├── HealthCheckController.java ← POST trigger, GET health, anomaly
│   │   └── NotificationController.java ← POST /api/notifications/push
│   ├── domain/                       ← 6 JPA entities
│   ├── dto/                          ← Request/Response DTOs
│   ├── repository/                   ← 5 Spring Data repositories
│   ├── scheduler/
│   │   └── HealthCheckScheduler.java ← @Scheduled mỗi 60s
│   ├── security/                     ← JWT auth stack
│   └── service/                      ← Business logic
└── resources/
    ├── application.yml
    ├── firebase/README.md
    └── db/changelog/
        ├── db.changelog-master.xml
        └── v1/
            ├── 01-create-tables.xml  ← 8 bảng
            └── 02-seed-data.xml      ← 12 services Omni + admin user

```

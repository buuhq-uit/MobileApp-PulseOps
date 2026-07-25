# PulseOps – System Design

## 1. Kiến trúc hệ thống

```
┌─────────────────────────────────────────────┐
│           PulseOps Mobile App               │  ← Flutter
│  Dashboard | Alert | Service Detail         │
│  (đăng nhập, xem health, nhận push notify)  │
└──────────────────┬──────────────────────────┘
                   │  REST API + JWT Bearer Token
                   ▼
┌─────────────────────────────────────────────┐
│         PulseOps Backend  :8080             │  ← Spring Boot 3.5
│                                             │
│  ┌─────────────┐  ┌──────────────────────┐  │
│  │  Auth API   │  │  System/Service API  │  │
│  │  /api/auth  │  │  /api/systems        │  │
│  └─────────────┘  │  /api/services       │  │
│                   │  + maintenance       │  │
│                   │  + issue tracking    │  │
│                   └──────────────────────┘  │
│                                             │
│  ┌──────────────────────────────────────┐   │
│  │       Health Check Scheduler         │   │
│  │  @Scheduled – mỗi 60 giây           │   │
│  │  Mock: 90% UP / 10% DOWN             │   │
│  │  Real: HTTP GET /actuator/health     │   │
│  └─────────────────┬────────────────────┘   │
│                    │                        │
│  ┌─────────────────▼────────────────────┐   │
│  │       Anomaly Detection Engine       │   │
│  │  score = DOWN / last 10 checks       │   │
│  │  NORMAL(<0.3) WARNING(0.3-0.7)       │   │
│  │  CRITICAL(≥0.7)                      │   │
│  └─────────────────┬────────────────────┘   │
│                    │ WARNING/CRITICAL        │
│                    │ (skip nếu MAINTENANCE)  │
│  ┌─────────────────▼────────────────────┐   │
│  │      FCM Notification Service        │   │
│  │  → Gửi đến: owner + all ADMINs      │   │
│  │  Mock mode: log ra console           │   │
│  │  Real mode: Firebase Admin SDK       │   │
│  └──────────────────────────────────────┘   │
│                                             │
└──────────────────┬──────────────────────────┘
                   │
                   ▼
┌─────────────────────────────────────────────┐
│           PostgreSQL 16 Database            │
│                                             │
│  users ←─── user_roles ───→ roles           │
│  (fcm_token)                                │
│                                             │
│  monitored_systems ─── services             │
│                          │  ├── owner_username
│                          │  ├── status (RUNNING/DOWN/MAINTENANCE)
│                          │  ├── issue_status (NONE/OPEN/IN_PROGRESS/RESOLVED)
│                          │  ├── handled_by
│                          │  └── issue_note
│                          │                 │
│                          ├── health_snapshots
│                          └── anomaly_events
│                              └── service_dependencies (self-ref)
└─────────────────────────────────────────────┘
```

---

## 2. Service Status & Issue Tracking Flow

```
Service DOWN phát hiện lần đầu
        │
        ▼
issueStatus = OPEN (tự động)
        │
        │  [Operator gọi PUT /api/services/{id}/issue]
        ▼  { handledBy: "hoang.tran" }
issueStatus = IN_PROGRESS (tự động escalate)
        │
        │  [Service recover]  hoặc  [Operator resolve]
        ▼
issueStatus = RESOLVED (tự động/thủ công)

──────────────────────────────────────────────

Service cần bảo trì có kế hoạch:
PUT /api/services/{id}/maintenance { enabled: true, reason: "..." }
        │
        ▼
status = MAINTENANCE
  - Health check vẫn chạy (lưu lịch sử)
  - Anomaly score vẫn tính (lưu lịch sử)
  - KHÔNG gửi push notification
        │
        │  [Sau bảo trì xong]
        ▼
PUT /api/services/{id}/maintenance { enabled: false }
status = RUNNING
```

---

## 3. Notification Strategy

```
Anomaly event (WARNING/CRITICAL)
        │
        ├── service.status == MAINTENANCE?
        │       YES → log "suppressed", không gửi
        │       NO  → tiếp tục
        │
        ▼
Lấy danh sách recipients:
  - Owner của service (ownerUsername → tìm User → fcmToken)
  - Tất cả users có role ADMIN (fcmToken)
        │
        ▼
Gửi FCM push notification:
  title: "⚠️ Omni Report – WARNING"
  body:  "Omni Report had 3 DOWN out of last 10 checks (score=0.30)"
  data:  { serviceId, severity, score }
```

---

## 4. File Structure

```text
src/be/
├── pulseops-bom/               ← Bill of Materials (version management)
├── pulseops-common/            ← Shared utilities (mở rộng sau)
└── pulseops-mobile-be/
    └── src/main/java/pulseops/mobile/be/
        ├── config/
        │   ├── DataInitializer.java      ← Seed: roles, 4 users, 12 services
        │   ├── FcmConfig.java            ← Firebase (conditional on property)
        │   ├── GlobalExceptionHandler.java
        │   └── OpenApiConfig.java        ← Swagger + JWT scheme
        ├── controller/
        │   ├── AuthController.java       ← POST /api/auth/login|register
        │   ├── SystemController.java     ← Systems, Services, Maintenance, Issue
        │   ├── HealthCheckController.java
        │   └── NotificationController.java
        ├── domain/                       ← 6 JPA Entities
        │   ├── User.java                 ← fcmToken field
        │   ├── Role.java
        │   ├── MonitoredSystem.java
        │   ├── ServiceEntity.java        ← status, ownerUsername, issueStatus, handledBy
        │   ├── HealthSnapshot.java
        │   └── AnomalyEvent.java         ← score, severity, notificationSent
        ├── dto/                          ← Request/Response DTOs
        │   ├── service/
        │   │   ├── ServiceResponse.java
        │   │   ├── MaintenanceRequest.java
        │   │   └── IssueUpdateRequest.java
        │   └── ...
        ├── repository/                   ← Spring Data JPA
        ├── scheduler/
        │   └── HealthCheckScheduler.java ← @Scheduled every 60s
        ├── security/                     ← JWT stack
        └── service/
            ├── AuthService.java
            ├── SystemService.java        ← maintenance + issue logic
            ├── HealthCheckService.java   ← MAINTENANCE-aware check
            ├── AnomalyService.java       ← skip notify nếu MAINTENANCE
            └── NotificationService.java  ← owner + admin recipients
```

---

## 5. Database Schema

| Bảng | Mô tả | Fields quan trọng |
|------|--------|-------------------|
| `users` | Tài khoản hệ thống | `username`, `fcm_token` |
| `roles` | Phân quyền | `ADMIN`, `VIEWER` |
| `user_roles` | Join table | - |
| `monitored_systems` | Hệ thống được giám sát | `name`, `domain` |
| `services` | Services trong system | `status`, `owner_username`, `issue_status`, `handled_by`, `issue_note` |
| `service_dependencies` | Quan hệ phụ thuộc | self-referencing many-to-many |
| `health_snapshots` | Lịch sử health check | `status`, `response_time_ms`, `error_rate` |
| `anomaly_events` | Lịch sử anomaly | `score`, `severity`, `notification_sent` |

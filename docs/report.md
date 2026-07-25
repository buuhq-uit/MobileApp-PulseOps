# Báo Cáo Đồ Án: PulseOps Mobile App

> **Môn học:** Mobile App  
> **Đề tài:** PulseOps – Hệ thống giám sát sức khỏe dịch vụ qua ứng dụng di động  
> **Thư mục source:** `src/be/` (Backend), `src/mobile/` (Flutter – đang phát triển)

---

## 1. Tổng quan đề tài

**PulseOps** là ứng dụng di động cho phép đội ngũ kỹ thuật theo dõi sức khỏe (health status) của các hệ thống phần mềm trong thời gian thực. Khi phát hiện bất thường, hệ thống tự động gửi cảnh báo đẩy (push notification) đến điện thoại của người dùng.

### Hệ thống được giám sát: Omni System

Omni là hệ thống quản lý tài chính cá nhân gồm 12 services phân thành 3 tầng:

| Tầng | Services | Mô tả |
|------|----------|--------|
| **Frontend** | Omni Portal (Website), Omni Mobile App | Giao diện người dùng |
| **Backend API** | Omni Portal Api, Omni Mobile Api, Omni RePayment Api, Omni RePayment Job, Omni Report, Omni Notification, Omni Identity Provider | Xử lý nghiệp vụ |
| **Infrastructure** | Omni Postgres DB, Omni Redis, Omni RabbitMQ | Cơ sở dữ liệu, cache, message queue |

---

## 2. Tech Stack

| Thành phần | Công nghệ |
|-----------|-----------|
| Backend | Java 21 + Spring Boot 3.5 |
| Bảo mật | Spring Security + JWT (jjwt 0.12) |
| Cơ sở dữ liệu | PostgreSQL 16 (Docker) |
| ORM | Spring Data JPA + Hibernate 6 |
| Push Notification | Firebase Cloud Messaging (FCM) |
| API Docs | Springdoc OpenAPI / Swagger UI |
| Mobile App | Flutter (đang phát triển) |
| Infra | Docker Compose |

---

## 3. Kiến trúc hệ thống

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

## 4. Thiết kế cơ sở dữ liệu

```
roles ──── user_roles ──── users
                               └── fcm_token (FCM device token)

systems ──── services ──── service_dependencies (self-ref)
                 │
                 ├──── health_snapshots (lịch sử health check)
                 │       └── status, response_time_ms, error_rate
                 │
                 └──── anomaly_events
                         └── score, severity, reason, notification_sent
```

**Seeding dữ liệu khởi động** (tự động qua `DataInitializer`):
- 2 roles: `ADMIN`, `VIEWER`
- 2 users: `admin / admin123` (ADMIN), `viewer / admin123` (VIEWER)
- 1 system: Omni System
- 12 services với đầy đủ dependency relationships

---

## 5. Các tính năng đã triển khai

### 5.1 Xác thực & Phân quyền (JWT)

- Đăng nhập trả về JWT token (thời hạn 24h)
- Tất cả API (trừ login/register) yêu cầu `Authorization: Bearer <token>`
- Phân quyền theo role: ADMIN, VIEWER
- Mobile gửi `fcmToken` khi login → backend lưu để push notification

### 5.2 Quản lý System & Service

- Xem danh sách systems với thống kê UP/DOWN
- Xem chi tiết từng service kèm **dependency graph** (service phụ thuộc vào service nào)
- Dữ liệu phản ánh đúng kiến trúc thực tế của Omni System

### 5.3 Anomaly Detection Engine

**Thuật toán (đơn giản, phù hợp demo):**

```
score = số lần DOWN / 10 lần check gần nhất

score < 0.3   → NORMAL   (bình thường)
score 0.3–0.7 → WARNING  (cảnh báo)  
score ≥ 0.7   → CRITICAL (nguy hiểm)
```

- Health check tự động mỗi **60 giây** qua Spring Scheduler
- Mock simulation: 90% UP / 10% DOWN (cho phép test không cần hệ thống thật)
- Hỗ trợ real check: gọi `{url}/actuator/health` nếu service có URL cấu hình
- Toàn bộ lịch sử lưu vào bảng `health_snapshots` và `anomaly_events`

### 5.4 Push Notification (FCM)

- Khi anomaly score vượt ngưỡng WARNING/CRITICAL → tự động gửi push notification
- Gửi đến **tất cả** users có FCM token trong database
- **Mock mode** (mặc định): log ra console, không cần Firebase key
- **Real mode**: bật `pulseops.fcm.enabled=true` + cung cấp `serviceAccountKey.json`

### 5.5 REST API hoàn chỉnh

| Method | Endpoint | Chức năng |
|--------|----------|-----------|
| POST | `/api/auth/login` | Đăng nhập, nhận JWT |
| POST | `/api/auth/register` | Đăng ký tài khoản |
| GET | `/api/systems` | Danh sách systems + thống kê |
| GET | `/api/systems/{id}/services` | Services + dependencies của system |
| GET | `/api/services/{id}/health` | Health snapshot mới nhất |
| GET | `/api/services/{id}/anomaly` | Anomaly score + severity |
| POST | `/api/health-check/trigger` | Trigger check thủ công |
| POST | `/api/anomaly/evaluate-all` | Tính score toàn bộ |
| POST | `/api/notifications/push` | Gửi push notification |

**Swagger UI:** `http://localhost:8080/swagger-ui.html`

---

## 6. Kết quả demo

### Login API
```bash
curl -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"admin123"}'
```

Response:
```json
{
  "token": "eyJhbGciOiJIUzI1NiJ9...",
  "username": "admin",
  "roles": ["ADMIN"],
  "expiresIn": 86400
}
```

### Services API – trả về 12 services với dependencies
```bash
curl http://localhost:8080/api/systems/1/services \
  -H "Authorization: Bearer <token>"
```

Response (rút gọn):
```json
[
  {"id":1, "name":"Omni Postgres DB", "serviceType":"Database", "status":"RUNNING", "dependencies":[]},
  {"id":6, "name":"Omni Mobile Api",  "serviceType":"Api",      "status":"RUNNING",
   "dependencies":[
     {"name":"Omni Postgres DB"}, {"name":"Omni Redis"}, {"name":"Omni RabbitMQ"}
   ]
  },
  ...
]
```

### Scheduler log (tự động mỗi 60s)
```
[Scheduler] Starting health check for all services...
[HealthCheck] service=Omni Portal    status=UP   responseTime=435ms
[HealthCheck] service=Omni Report    status=DOWN responseTime=0ms
[Anomaly]     service=Omni Report    score=0.125 severity=NORMAL
[Scheduler]   12 services checked, 11 UP, 1 DOWN
```

---

## 7. Cấu trúc source code

```
src/be/
├── pulseops-bom/          # Bill of Materials (quản lý version)
├── pulseops-common/       # Shared utilities (mở rộng sau)
└── pulseops-mobile-be/    # Spring Boot application
    └── src/main/java/pulseops/mobile/be/
        ├── config/
        │   ├── DataInitializer.java    # Seed dữ liệu khi khởi động
        │   ├── FcmConfig.java          # Firebase initialization
        │   ├── OpenApiConfig.java      # Swagger config
        │   └── GlobalExceptionHandler  # Xử lý lỗi tập trung
        ├── controller/                 # REST endpoints
        ├── service/                    # Business logic
        │   ├── HealthCheckService      # Mock + real health check
        │   ├── AnomalyService          # Tính anomaly score
        │   └── NotificationService     # FCM push
        ├── scheduler/
        │   └── HealthCheckScheduler    # @Scheduled mỗi 60s
        ├── security/                   # JWT authentication
        ├── domain/                     # JPA entities
        └── repository/                 # Spring Data JPA

infras/
└── docker-compose.yml     # PostgreSQL 16
```

---

## 8. Hướng phát triển tiếp theo

| Hạng mục | Mô tả |
|----------|-------|
| **Flutter Mobile App** | Màn hình login, dashboard services, chi tiết health, nhận push notification |
| **Firebase FCM thật** | Tạo project Firebase, lấy `serviceAccountKey.json`, bật `fcm.enabled=true` |
| **Real health-check** | Tích hợp URL thật của các service để kiểm tra `/actuator/health` |
| **Anomaly nâng cao** | Thu thập metrics (CPU, RAM, latency), dùng thuật toán Z-score hoặc ML |
| **Websocket** | Real-time dashboard cập nhật status không cần reload |
| **Multi-system** | Mở rộng giám sát nhiều hệ thống cùng lúc |

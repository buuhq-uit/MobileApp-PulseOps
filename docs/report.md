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
- 2 roles: `ADMIN`, `VIEWER`
- 4 users: `admin`, `viewer`, `buu.huynh`, `hoang.tran` (tất cả password: `admin123`)
- 1 system: Omni System
- 12 services với đầy đủ dependency relationships và `ownerUsername`

| Username | Role | Owner của services |
|----------|------|---------------------|
| `admin` | ADMIN | Quản trị toàn hệ thống |
| `viewer` | VIEWER | Chỉ xem |
| `buu.huynh` | VIEWER | Portal, Mobile App/Api, Identity Provider, RabbitMQ |
| `hoang.tran` | VIEWER | RePayment, Report, Notification, Postgres DB, Redis |

---

## 5. Các tính năng đã triển khai

### 5.1 Xác thực & Phân quyền (JWT)

- Đăng nhập trả về JWT token (thời hạn 24h)
- Tất cả API (trừ login/register) yêu cầu `Authorization: Bearer <token>`
- Phân quyền theo role: ADMIN, VIEWER
- Mobile gửi `fcmToken` khi login → backend lưu để push notification

### 5.2 Quản lý System & Service

- Xem danh sách systems với thống kê UP / DOWN / **MAINTENANCE**
- Xem chi tiết từng service kèm **dependency graph**
- Mỗi service có trưᤁng `ownerUsername` – có chủ sở hữu rõ ràng
- Trưᤁng issue tracking: `issueStatus`, `handledBy`, `issueNote`

### 5.3 Anomaly Detection Engine

#### Tổng quan

Hệ thống sử dụng phương pháp **Sliding Window Failure Rate** – đơn giản, dễ giải thích, phù hợp với giai đoạn demo mà vẫn đảm bảo tính thực tế.

#### Cơ chế thu thập dữ liệu (Health Check)

Mỗi 60 giây, `HealthCheckScheduler` kích hoạt `HealthCheckService` để kiểm tra tất cả services:

```
Với mỗi service:
  1. Nếu service có healthCheckUrl:
       → Gọi HTTP GET {healthCheckUrl}/actuator/health
       → status = UP nếu HTTP 200 + body.status = "UP"
       → status = DOWN nếu timeout / lỗi / status khác
  2. Nếu không có URL (mock mode):
       → Sinh ngẫu nhiên: 90% UP, 10% DOWN
       → Infrastructure services (DB/Redis/MQ): luôn UP
  3. Lưu kết quả vào bảng health_snapshots:
       (service_id, status, response_time_ms, error_rate, checked_at)
```

#### Công thức tính Anomaly Score

Sau mỗi lần health check, `AnomalyService` tính score theo **cửa sổ trượt 10 lần kiểm tra gần nhất**:

```
            số lần DOWN trong 10 lần gần nhất
score  =  ─────────────────────────────────────
                          10
```

**Ví dụ minh họa:**

| Lần check | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | Score | Severity |
|-----------|---|---|---|---|---|---|---|---|---|----|----|---------|
| UP/DOWN   | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅  | **0.0** | NORMAL |
| UP/DOWN   | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅  | **0.2** | NORMAL |
| UP/DOWN   | ❌ | ✅ | ❌ | ✅ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅  | **0.4** | ⚠️ WARNING |
| UP/DOWN   | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌  | **0.8** | 🚨 CRITICAL |

#### Phân loại mức độ nghiêm trọng

```
score = 0.0          → NORMAL    – Service hoàn toàn ổn định
0.0 < score < 0.3    → NORMAL    – Có vài lỗi nhỏ, chưa đáng lo
0.3 ≤ score < 0.7    → WARNING   – Cần chú ý, có dấu hiệu bất thường
score ≥ 0.7          → CRITICAL  – Nguy hiểm, service gần như DOWN hoàn toàn
```

Ngưỡng `0.7` có thể cấu hình qua `application.yml`:
```yaml
pulseops:
  anomaly:
    threshold: 0.7   # CRITICAL khi score >= giá trị này
```

#### Luồng xử lý hoàn chỉnh

```
[Mỗi 60 giây]
        │
        ▼
HealthCheckScheduler.runHealthChecks()
        │
        ├──► HealthCheckService.checkService(service)
        │         │
        │         ├── Gọi HTTP / Mock simulation
        │         ├── Tính responseTimeMs
        │         └── Lưu HealthSnapshot vào DB
        │
        └──► AnomalyService.evaluate(service)
                  │
                  ├── Lấy 10 HealthSnapshot gần nhất từ DB
                  ├── Đếm số lần DOWN
                  ├── score = downCount / 10
                  ├── Xác định severity (NORMAL / WARNING / CRITICAL)
                  ├── Lưu AnomalyEvent vào DB
                  │
                  └── Nếu severity ≠ NORMAL:
                            │
                            ▼
                    NotificationService.sendAnomalyAlert()
                            │
                            ├── Lấy tất cả users có fcmToken
                            ├── Gửi FCM push notification
                            │     title: "🚨 Omni Report – CRITICAL"
                            │     body:  "Omni Report had 8 DOWN out of last 10 checks (score=0.80)"
                            └── Đánh dấu notificationSent = true trong DB
```

#### Ưu điểm của phương pháp này

| Tiêu chí | Đánh giá |
|----------|----------|
| **Đơn giản** | Không cần model ML, dễ giải thích cho stakeholder |
| **Real-time** | Cập nhật mỗi 60s, phát hiện bất thường nhanh |
| **Chống nhiễu** | Cửa sổ 10 lần tránh báo nhầm khi có 1-2 lỗi thoáng qua |
| **Configurable** | Ngưỡng cảnh báo cấu hình qua YAML, không cần deploy lại |
| **Traceable** | Toàn bộ lịch sử lưu DB, có thể query audit |

- Health check tự động mỗi **60 giây** qua Spring Scheduler
- Mock simulation: 90% UP / 10% DOWN (cho phép test không cần hệ thống thật)
- Hỗ trợ real check: gọi `{url}/actuator/health` nếu service có URL cấu hình
- Toàn bộ lịch sử lưu vào bảng `health_snapshots` và `anomaly_events`


### 5.4 Push Notification (FCM)

- Khi anomaly score vượt ngưỡng WARNING/CRITICAL → tự động gửi push notification
- Gửi đến: **owner của service** + tất cả **ADMIN** users có FCM token
- **MAINTENANCE exception**: nếu service đang bảo trì → không gửi notify
- **Mock mode** (mặc định): log ra console, không cần Firebase key
- **Real mode**: bật `pulseops.fcm.enabled=true` + cung cấp `serviceAccountKey.json`

### 5.5 Maintenance Mode

**Vấn đề:** Khi có lịch bảo trì có kế hoạch, hệ thống vẫn phát hiện DOWN và gửi cảnh báo nhầm lẫn.

**Giải pháp:** Thêm trạng thái `MAINTENANCE` cho service:
- Health check vẫn chạy (lưu lịch sử để audit)
- Anomaly score vẫn tính
- **Không gửi push notification**

```bash
# Bật bảo trì
PUT /api/services/7/maintenance
{ "enabled": true, "reason": "Nâng cấp schema DB - 2h" }

# Tắt bảo trì (service tự động về RUNNING)
PUT /api/services/7/maintenance
{ "enabled": false }
```

### 5.6 Issue Tracking

**Vấn đề:** Khi service DOWN, không biết ai đang xử lý, trạng thái nào.

**Giải pháp:** Thêm 3 fields vào ServiceEntity: `issueStatus`, `handledBy`, `issueNote`

| issueStatus | Trigger | Mô tả |
|-------------|---------|--------|
| `NONE` | Mặc định | Không có sự cố |
| `OPEN` | **Tự động** khi DOWN lần đầu | Cần người nhận |
| `IN_PROGRESS` | **Tự động** khi gán `handledBy` | Đang xử lý |
| `RESOLVED` | Tự động khi recover (nếu OPEN) / gọi API | Đã giải quyết |

```bash
# Nhận xử lý sự cố → tự động chuyển OPEN → IN_PROGRESS
PUT /api/services/7/issue
{ "handledBy": "hoang.tran", "note": "Restart pod, kiểm tra log" }

# Đóng ticket
PUT /api/services/7/issue
{ "issueStatus": "RESOLVED", "note": "Đã fix, service ổn định" }
```

### 5.7 REST API hoàn chỉnh

**Auth:**

| Method | Endpoint | Chức năng |
|--------|----------|-----------|
| POST | `/api/auth/login` | Đăng nhập, nhận JWT |
| POST | `/api/auth/register` | Đăng ký tài khoản |

**System & Service:**

| Method | Endpoint | Chức năng |
|--------|----------|-----------|
| GET | `/api/systems` | Danh sách systems + thống kê |
| GET | `/api/systems/{id}/services` | Services + dependencies + issueStatus |
| GET | `/api/services/{id}` | Chi tiết service |
| PUT | `/api/services/{id}/maintenance` | Bật/tắt bảo trì |
| PUT | `/api/services/{id}/issue` | Cập nhật issue / gán người xử lý |

**Monitoring:**

| Method | Endpoint | Chức năng |
|--------|----------|-----------|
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

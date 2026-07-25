# PulseOps Backend – Walkthrough

## ✅ Build Status: SUCCESS (38 source files compiled)

---

## Những gì đã triển khai

### Phase 1 – Dependencies & Config
| File | Thay đổi |
|------|---------|
| [pulseops-bom/pom.xml](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-bom/pom.xml) | Thêm `firebase-admin 9.4.3` |
| [pulseops-mobile-be/pom.xml](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-mobile-be/pom.xml) | Thêm: security, jjwt, liquibase, firebase-admin, validation |
| [application.yml](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-mobile-be/src/main/resources/application.yml) | Full config: DB, JWT, Liquibase, FCM, Anomaly, HealthCheck |

### Phase 2 – Liquibase DB Migrations
| File | Nội dung |
|------|---------|
| [db.changelog-master.xml](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-mobile-be/src/main/resources/db/changelog/db.changelog-master.xml) | Master changelog |
| [01-create-tables.xml](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-mobile-be/src/main/resources/db/changelog/v1/01-create-tables.xml) | Tạo 8 bảng |
| [02-seed-data.xml](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-mobile-be/src/main/resources/db/changelog/v1/02-seed-data.xml) | Seed: 2 roles, 2 users, 1 system, 12 services, dependencies |

**Các bảng trong DB:**
```
roles → users → user_roles
systems → services → service_dependencies
services → health_snapshots
services → anomaly_events
```

### Phase 3-4 – Domain Entities & Repositories
- `User`, `Role`, `MonitoredSystem`, `ServiceEntity`, `HealthSnapshot`, `AnomalyEvent`
- Repositories với custom queries

### Phase 5 – Security + JWT
| File | Chức năng |
|------|----------|
| [JwtTokenProvider](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-mobile-be/src/main/java/pulseops/mobile/be/security/JwtTokenProvider.java) | Generate/validate JWT (jjwt 0.12) |
| [JwtAuthenticationFilter](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-mobile-be/src/main/java/pulseops/mobile/be/security/JwtAuthenticationFilter.java) | Extract Bearer token từ request |
| [SecurityConfig](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-mobile-be/src/main/java/pulseops/mobile/be/security/SecurityConfig.java) | Stateless JWT, permit /api/auth/**, /swagger-ui/** |
| [UserDetailsServiceImpl](file:///home/kitaro/learning/MobileApp-PulseOps/src/be/pulseops-mobile-be/src/main/java/pulseops/mobile/be/security/UserDetailsServiceImpl.java) | Load user + roles từ DB |

### Phase 6 – Auth API
```
POST /api/auth/login     → trả về JWT + user info
POST /api/auth/register  → đăng ký user mới (role VIEWER)
```
- Login cũng update `fcm_token` nếu được gửi kèm

### Phase 7 – System & Service API
```
GET /api/systems                    → tất cả systems + running/down count
GET /api/systems/{id}               → chi tiết system
GET /api/systems/{id}/services      → danh sách services của system
GET /api/services/{id}             → chi tiết service + dependencies
```

### Phase 8 – Health Check
```
POST /api/health-check/trigger              → trigger tất cả services
POST /api/health-check/services/{id}/trigger → trigger 1 service
GET  /api/services/{id}/health             → snapshot mới nhất
```
- **Mock mode** (default): 90% UP, 10% DOWN, infra (DB/Redis/RabbitMQ) luôn UP
- **Real mode**: gọi `{healthCheckUrl}/actuator/health`
- Scheduler chạy **mỗi 60 giây** tự động

### Phase 9 – Anomaly Detection
```
GET  /api/services/{id}/anomaly   → anomaly score mới nhất
POST /api/anomaly/evaluate-all    → evaluate tất cả services
```
**Thuật toán:**
- Score = `DOWN_count / last_10_checks` (0.0 = normal, 1.0 = all down)
- NORMAL: score < 0.3 | WARNING: 0.3-0.7 | CRITICAL: ≥ 0.7

### Phase 10 – FCM Push Notification
```
POST /api/notifications/push  → gửi notification đến device/user
```
- `fcm.enabled=false` → chỉ log (không cần Firebase key)
- `fcm.enabled=true` → gửi thật qua Firebase

---

## Cách chạy

### 1. Setup PostgreSQL
```sql
CREATE USER pulseops WITH PASSWORD 'pulseops';
CREATE DATABASE pulseops OWNER pulseops;
```

### 2. Chạy Backend
```bash
cd src/be
# Dùng Maven trực tiếp (không qua Nexus nội bộ)
export PATH="/home/kitaro/.sdkman/candidates/maven/3.9.16/bin:$PATH"
mvn spring-boot:run -pl pulseops-mobile-be \
  -s .mvn/settings-local.xml \
  -DskipTests
```

### 3. Swagger UI
```
http://localhost:8080/swagger-ui.html
```

### 4. Test API nhanh
```bash
# Login
curl -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"admin123"}'

# Dùng token để xem services
curl http://localhost:8080/api/systems/1/services \
  -H "Authorization: Bearer <token>"
```

---

## Firebase Setup
Xem hướng dẫn chi tiết: [firebase_setup_guide.md](file:///home/kitaro/.gemini/antigravity-ide/brain/6aa9879a-30d4-46b8-a5e9-0d2934ae8a0d/firebase_setup_guide.md)

---

## Credentials mặc định
| User | Password | Role |
|------|----------|------|
| admin | admin123 | ADMIN |
| viewer | admin123 | VIEWER |

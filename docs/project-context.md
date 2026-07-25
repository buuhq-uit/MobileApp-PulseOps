# project context

## 1 Context:
- Ngữ cảnh: Tôi đang làm đồ án cuối khóa môn Mobile App
- Tên đề tài: PulseOps Mobile App
- Mục tiêu: theo dõi sức khỏe của các hệ thống
- Module phát hiện bất thường Anomoly Detection Engine
    - Demo Đơn giản: 
        - Demo đơn giản gọi các api health-check từ hệ thống để kiểm tra trạng thái của các service
        - Mở rộng:
            - Agent giám sát các service và thu thập log và metrics từ các service.
            - Hiển thị thông tin sức khỏe của các service
            - Tính toán

- System cần giám sát theo dõi sức khỏe trong đồ án:
    - Tên system: Omni System
    - Domain: Finance`
    - Các servic trong hệ thống

|ServiceId | System  |  Service | Version| Description | Type | Depend of | Status | source repo |Owner|
| ---      |  ---    | ---      | ---    | ---         | ---  | ---       | ---    | ---         |---|
|1         | Omni    | Omni Portal | 1.0.0| Hệ thống quản lý tài chính cá nhân | Website | 1 | Running | github.com/kitarooo/Omni-portal |buu.huynh|
|2         | Omni    | Omni Portal Api | 1.0.0| API cho ứng dụng web quản lý tài chính cá nhân | Api |10, 11, 12| Running | github.com/kitarooo/Omni-portal-api |buu.huynh|
|3         | Omni    | Omni Mobile App | 1.0.0| Ứng dụng di động quản lý tài chính cá nhân | Mobile App | 4 | Running | github.com/kitarooo/Omni-MobileApp |buu.huynh|
|4         | Omni    | Omni Mobile Api | 1.0.0| API cho ứng dụng di động quản lý tài chính cá nhân | Api |10, 11, 12| Running | github.com/kitarooo/Omni-MobileApp-Api |buu.huynh|
|5         | Omni    | Omni RePayment Api | 1.0.0| Hệ thống API xử lý thanh toán | Api |10, 11, 12| Running | github.com/kitarooo/Omni-Repayment-Api |hoang.tran|
|6         | Omni    | Omni RePayment Job | 1.0.0| Hệ thống xử lý thanh toán | Job |10, 11, 12| Running | github.com/kitarooo/Omni-Repayment-Job |hoang.tran|
|7         | Omni    | Omni Report | 1.0.0| Hệ thống báo cáo tài chính | Website |10, 11, 12| Running | github.com/kitarooo/Omni-Report |hoang.tran|
|8         | Omni    | Omni Notification | 1.0.0| Hệ thống thông báo | Api |10, 11, 12| Running | github.com/kitarooo/Omni-Notification |hoang.tran|
|9         | Omni    | Omni Identity Provider | 1.0.0| Hệ thống quản lý người dùng | Api |10| Running | github.com/kitarooo/Omni-Identity-Provider |buu.huynh|
|10        | Omni    | Omni Postgres DB | 1.0.0| Database | Database |-| Running | - |hoang.tran|
|11        | Omni    | Omni Redis | 1.0.0| Cache | Cache |-| Running | - |hoang.tran|
|12        | Omni    | Omni RabbitMQ | 1.0.0| Message Queue | Message Queue |-| Running | - |buu.huynh|

## 2 Tech stack:
- Flutter for PulseOps Mobile App
- Java Springboot for PulseOps Backend
- Notification: Firebase Cloud Messaging

## 3 System design: 
- docs/system-design.md
- Gợi ý thiết kế hệ thống

## 4 Các tính năng đã triển khai:

### 4.1 PulseOps Backend (Java Spring Boot)

**Infrastructure:**
- PostgreSQL 16 qua Docker (`infras/docker-compose.yml`)
- JPA `ddl-auto: update` – tự tạo/update schema từ entities
- `DataInitializer` – seed khi khởi động: 2 roles, 4 users, 1 system, 12 services
- JWT stateless (jjwt 0.12), phân quyền ADMIN / VIEWER
- Swagger UI: `http://localhost:8080/swagger-ui.html`

**Users mặc định** (password: `admin123`):

| Username | Role | Email |
|----------|------|-------|
| `admin` | ADMIN | admin@pulseops.local |
| `viewer` | VIEWER | viewer@pulseops.local |
| `buu.huynh` | VIEWER | buu.huynh@pulseops.local |
| `hoang.tran` | VIEWER | hoang.tran@pulseops.local |

**Tự động hóa (Scheduler 60s):**
- Health check toàn bộ 12 services → lưu `health_snapshots`
- Tính anomaly score → lưu `anomaly_events`
- Gửi FCM push notification khi WARNING/CRITICAL (trừ MAINTENANCE)
- Auto-set `issueStatus=OPEN` khi service lần đầu DOWN
- Auto-set `issueStatus=RESOLVED` khi service recover

---

### 4.2 Bảng API Backend

**Auth:**

| Method | Endpoint | Ý nghĩa | Auth |
|--------|----------|---------|------|
| POST | `/api/auth/login` | Đăng nhập, nhận JWT + lưu fcmToken | ❌ |
| POST | `/api/auth/register` | Đăng ký tài khoản | ❌ |

**System & Service:**

| Method | Endpoint | Ý nghĩa | Auth |
|--------|----------|---------|------|
| GET | `/api/systems` | Danh sách systems + thống kê UP/DOWN/MAINTENANCE | ✅ |
| GET | `/api/systems/{id}/services` | Services + owner + issueStatus + dependencies | ✅ |
| GET | `/api/services/{id}` | Chi tiết service | ✅ |
| PUT | `/api/services/{id}/maintenance` | Bật/tắt chế độ bảo trì | ✅ |
| PUT | `/api/services/{id}/issue` | Cập nhật issueStatus / gán người xử lý | ✅ |

**Monitoring:**

| Method | Endpoint | Ý nghĩa | Auth |
|--------|----------|---------|------|
| GET | `/api/services/{id}/health` | Health snapshot mới nhất | ✅ |
| GET | `/api/services/{id}/anomaly` | Anomaly score + severity | ✅ |
| POST | `/api/health-check/trigger` | Trigger check thủ công toàn bộ | ✅ |
| POST | `/api/anomaly/evaluate-all` | Tính score toàn bộ | ✅ |
| POST | `/api/notifications/push` | Gửi push notification | ✅ |

**Service Status:**

| Status | Ý nghĩa | Alert |
|--------|---------|-------|
| `RUNNING` | Bình thường | ✅ nếu anomaly |
| `DOWN` | Đang lỗi | ✅ gửi notify |
| `MAINTENANCE` | Bảo trì có kế hoạch | ❌ không notify |

**Issue Status (tự động + thủ công):**

| issueStatus | Khi nào |
|-------------|--------|
| `NONE` | Bình thường / đã đóng |
| `OPEN` | Tự động khi service DOWN |
| `IN_PROGRESS` | Tự động khi gán `handledBy` |
| `RESOLVED` | Tự động khi recover; hoặc gọi API |

**Anomaly Score:** `score = DOWN_count / 10 lần check gần nhất`
- NORMAL: score < 0.3
- WARNING: 0.3 ≤ score < 0.7
- CRITICAL: score ≥ 0.7

**Notification logic:**
- Gửi đến: owner của service + tất cả ADMIN users
- Không gửi nếu service đang ở status `MAINTENANCE`

## 5 Triển khai:
### 5.1 PulseOps Backend:
- Thư mục: `src/be/` (multi-module Maven)
- DB: PostgreSQL 16, tự tạo schema qua JPA, seed data qua `DataInitializer`
- Entities: `User`, `Role`, `MonitoredSystem`, `ServiceEntity`, `HealthSnapshot`, `AnomalyEvent`
- Service fields mới: `ownerUsername`, `issueStatus`, `handledBy`, `issueNote`
- Scheduler: `HealthCheckScheduler` chạy mỗi 60s
- Push: FCM (mock mode mặc định, real mode khi có serviceAccountKey.json)


### 5.2 PulseOps Mobile App: khoan vội làm

# 5 Verify


```shell

# Reset DB hoàn toàn
sudo docker exec pulseops-postgres psql -U pulseops -d pulseops -c "
DROP SCHEMA public CASCADE; CREATE SCHEMA public;
"

cd src/be
mvn clean install -DskipTests 

mvn spring-boot:run -pl pulseops-mobile-be -DskipTests


http://localhost:8080/swagger-ui.html
```


```shell


curl -X POST http://localhost:8080/api/auth/login   -H "Content-Type: application/json"   -d '{"username":"admin","password":"admin123"}'

curl http://localhost:8080/api/systems/1/services \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJhZG1pbiIsImlhdCI6MTc4NDk1NDMyNSwiZXhwIjoxNzg1MDQwNzI1fQ.s6ldaI9x3ZyPynLZzyhHo1-EAYIpKd42h_W_bGJ0zbA"

# Bật bảo trì cho service 7 (Omni Report)
curl -X  PUT /api/services/7/maintenance -H "Content-Type: application/json" \
-d { "enabled": true, "reason": "Nâng cấp schema DB - 2h" } \
-H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJhZG1pbiIsImlhdCI6MTc4NDk1NDMyNSwiZXhwIjoxNzg1MDQwNzI1fQ.s6ldaI9x3ZyPynLZzyhHo1-EAYIpKd42h_W_bGJ0zbA"

# Assign hoang.tran xử lý sự cố
curl -X PUT /api/services/7/issue -H "Content-Type: application/json" \
-d { "issueStatus": "IN_PROGRESS", "handledBy": "hoang.tran", "note": "Restart pod, kiểm tra log" } \
-H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJhZG1pbiIsImlhdCI6MTc4NDk1NDMyNSwiZXhwIjoxNzg1MDQwNzI1fQ.s6ldaI9x3ZyPynLZzyhHo1-EAYIpKd42h_W_bGJ0zbA"

# Đóng ticket sau khi xong
curl -X PUT /api/services/7/issue -H "Content-Type: application/json" \
-d { "issueStatus": "RESOLVED", "note": "Đã fix, service ổn định" } \
-H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJhZG1pbiIsImlhdCI6MTc4NDk1NDMyNSwiZXhwIjoxNzg1MDQwNzI1fQ.s6ldaI9x3ZyPynLZzyhHo1-EAYIpKd42h_W_bGJ0zbA"
```
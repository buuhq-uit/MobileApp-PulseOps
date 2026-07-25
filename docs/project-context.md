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

|ServiceId | System  |  Service | Version| Description | Type | Depend of | Status | source repo |
| ---      |  ---    | ---      | ---    | ---         | ---  | ---       | ---    | ---         |
|1         | Omni    | Omni Portal | 1.0.0| Hệ thống quản lý tài chính cá nhân | Website | 1 | Running | github.com/kitarooo/Omni-portal |
|2         | Omni    | Omni Portal Api | 1.0.0| API cho ứng dụng web quản lý tài chính cá nhân | Api |10, 11, 12| Running | github.com/kitarooo/Omni-portal-api |
|3         | Omni    | Omni Mobile App | 1.0.0| Ứng dụng di động quản lý tài chính cá nhân | Mobile App | 4 | Running | github.com/kitarooo/Omni-MobileApp |
|4         | Omni    | Omni Mobile Api | 1.0.0| API cho ứng dụng di động quản lý tài chính cá nhân | Api |10, 11, 12| Running | github.com/kitarooo/Omni-MobileApp-Api |
|5         | Omni    | Omni RePayment Api | 1.0.0| Hệ thống API xử lý thanh toán | Api |10, 11, 12| Running | github.com/kitarooo/Omni-Repayment-Api |
|6         | Omni    | Omni RePayment Job | 1.0.0| Hệ thống xử lý thanh toán | Job |10, 11, 12| Running | github.com/kitarooo/Omni-Repayment-Job |
|7         | Omni    | Omni Report | 1.0.0| Hệ thống báo cáo tài chính | Website |10, 11, 12| Running | github.com/kitarooo/Omni-Report |
|8         | Omni    | Omni Notification | 1.0.0| Hệ thống thông báo | Api |10, 11, 12| Running | github.com/kitarooo/Omni-Notification |
|9         | Omni    | Omni Identity Provider | 1.0.0| Hệ thống quản lý người dùng | Api |10| Running | github.com/kitarooo/Omni-Identity-Provider |
|10        | Omni    | Omni Postgres DB | 1.0.0| Database | Database |-| Running | - |
|11        | Omni    | Omni Redis | 1.0.0| Cache | Cache |-| Running | - |
|12        | Omni    | Omni RabbitMQ | 1.0.0| Message Queue | Message Queue |-| Running | - |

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
- PostgreSQL chạy qua Docker (`infras/docker-compose.yml`)
- JPA `ddl-auto: update` – tự tạo schema từ entities
- `DataInitializer` – seed dữ liệu khi khởi động (roles, users, 12 Omni services)
- JWT stateless authentication (jjwt 0.12)
- Swagger UI tại `http://localhost:8080/swagger-ui.html`

**Tự động hóa:**
- Scheduler chạy mỗi 60 giây: kiểm tra health tất cả services, tính anomaly score
- Mock health-check: 90% UP / 10% DOWN (có thể gọi thật qua `/actuator/health`)

---

### 4.2 Bảng API Backend

| Method | Endpoint | Ý nghĩa | Auth |
|--------|----------|---------|------|
| POST | `/api/auth/login` | Đăng nhập, trả JWT token. Mobile gửi kèm `fcmToken` để backend lưu cho push notification | ❌ |
| POST | `/api/auth/register` | Đăng ký tài khoản mới (role VIEWER mặc định) | ❌ |
| GET | `/api/systems` | Danh sách tất cả monitored systems kèm số service đang UP/DOWN | ✅ |
| GET | `/api/systems/{id}` | Chi tiết một system | ✅ |
| GET | `/api/systems/{id}/services` | Tất cả services thuộc system, kèm danh sách dependencies | ✅ |
| GET | `/api/services/{id}` | Chi tiết một service + danh sách dependencies | ✅ |
| GET | `/api/services/{id}/health` | Snapshot health mới nhất của service (status, responseTime, errorRate) | ✅ |
| GET | `/api/services/{id}/anomaly` | Anomaly score mới nhất (0.0–1.0), severity: NORMAL/WARNING/CRITICAL | ✅ |
| POST | `/api/health-check/trigger` | Trigger thủ công health check toàn bộ services | ✅ |
| POST | `/api/health-check/services/{id}/trigger` | Trigger health check cho một service | ✅ |
| POST | `/api/anomaly/evaluate-all` | Tính anomaly score cho toàn bộ services | ✅ |
| POST | `/api/notifications/push` | Gửi push notification đến device qua FCM | ✅ |

**Anomaly Score:** `score = số lần DOWN / 10 lần check gần nhất`
- NORMAL: score < 0.3
- WARNING: 0.3 ≤ score < 0.7
- CRITICAL: score ≥ 0.7

## 5 Triển khai:
### 5.1 PulseOps Backend: 
- Triển khai trong thư mục src/be
- Triển khai thiết kế  Db. 
    Có bảng user, role,... để phân quyền
    Có bảng system và các service cũng như qun hệ giữ chúng
    Các bảng khác có liên quan
- Sedding data cho db
- Các Api và các logic
    Cấp jwt cho mobile và xác thực jwt cho mobile
    Api cung cấp thông tin của các service để mobile app hiển thị
    Api dùng để tính toán anomaly score dựa trên các thông số
    Api push notification thông qua firebase cloud messaging
    
- Đề xuất các việc khác

### 5.2 PulseOps Mobile App: khoan vội làm

```shell
cd src/be
mvn clean install -DskipTests 

mvn spring-boot:run -pl pulseops-mobile-be -DskipTests


http://localhost:8080/swagger-ui.html
```


```shell




curl -X POST http://localhost:8080/api/auth/login   -H "Content-Type: application/json"   -d '{"username":"admin","password":"admin123"}'

curl http://localhost:8080/api/systems/1/services \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJhZG1pbiIsImlhdCI6MTc4NDk1NDMyNSwiZXhwIjoxNzg1MDQwNzI1fQ.s6ldaI9x3ZyPynLZzyhHo1-EAYIpKd42h_W_bGJ0zbA"
```
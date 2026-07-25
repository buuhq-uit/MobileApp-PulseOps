# 🔥 Hướng dẫn tạo Firebase Project & FCM Setup

## Bước 1: Tạo Firebase Project

1. Truy cập **[Firebase Console](https://console.firebase.google.com/)**
2. Click **"Add project"** (Thêm dự án)
3. Đặt tên: `PulseOps` → Next
4. **Bỏ chọn** Google Analytics (không cần) → Click **"Create project"**
5. Chờ project được tạo → Click **"Continue"**

---

## Bước 2: Lấy Service Account Key (cho Backend)

> [!IMPORTANT]
> File `serviceAccountKey.json` chỉ dùng cho **server-side** (backend), KHÔNG chia sẻ hoặc commit lên git.

1. Trong Firebase Console, vào **Project Settings** (bánh răng ⚙️ góc trên trái)
2. Chọn tab **"Service accounts"**
3. Chọn **"Java"** trong phần Firebase Admin SDK
4. Click **"Generate new private key"**
5. Confirm → file `serviceAccountKey.json` sẽ được download

---

## Bước 3: Đặt file vào project

```bash
# Tạo thư mục firebase trong resources
mkdir -p src/be/pulseops-mobile-be/src/main/resources/firebase

# Copy file vừa download vào đây
cp ~/Downloads/pulseops-firebase-adminsdk-*.json \
   src/be/pulseops-mobile-be/src/main/resources/firebase/serviceAccountKey.json
```

> [!CAUTION]
> Thêm vào `.gitignore` để tránh commit key lên repo:
> ```
> # Firebase service account key
> src/be/pulseops-mobile-be/src/main/resources/firebase/serviceAccountKey.json
> ```

---

## Bước 4: Enable FCM trong application.yml

Sửa `application.yml`:
```yaml
pulseops:
  fcm:
    enabled: true   # ← đổi từ false sang true
    service-account-key: classpath:firebase/serviceAccountKey.json
```

---

## Bước 5: FCM Token – Giải thích & Flutter Integration

### 🔗 Mối quan hệ giữa Bước 4 và Bước 5

```
Bước 4 (Backend – Server Key)          Bước 5 (Mobile – Device Token)
─────────────────────────────          ──────────────────────────────
serviceAccountKey.json                 FCM Token (chuỗi ~150 ký tự)
        │                                        │
        │ = "Chứng minh thư" của backend         │ = "Địa chỉ nhà" của thiết bị
        │ → Firebase tin tưởng backend            │ → Firebase biết gửi đến máy nào
        │                                        │
        └──────────► Firebase Cloud Messaging ◄──┘
                              │
                              ▼
                     Gửi push notification
                     đến đúng thiết bị
```

**Tóm lại:**
- **Bước 4** = Backend cần `serviceAccountKey.json` để **xác thực với Firebase** (chứng minh mình có quyền gửi notification)
- **Bước 5** = Mobile app cần lấy **FCM Token** (định danh của từng thiết bị) rồi gửi lên backend để backend biết **gửi đến máy nào**

---

### 📱 FCM Token là gì?

- Là một chuỗi ký tự dài (~150 ký tự) **Firebase tự sinh** cho mỗi lần cài app trên thiết bị
- **Mỗi thiết bị có 1 token riêng** – backend lưu token này vào bảng `users.fcm_token`
- Khi backend muốn gửi push notification cho user `hoang.tran` → backend lấy `fcm_token` của user đó → gửi qua Firebase API → Firebase chuyển đến điện thoại của `hoang.tran`

---

### 🔄 Luồng hoàn chỉnh

```
1. User mở Flutter app lần đầu
        │
        ▼
2. Flutter gọi Firebase để lấy FCM Token
   token = await FirebaseMessaging.instance.getToken()
   → Firebase trả về: "fXjK9...abc123" (chuỗi ~150 ký tự)
        │
        ▼
3. User đăng nhập → chỉ cần username + password
   POST /api/auth/login
   { "username": "hoang.tran", "password": "admin123" }
        │
        ▼
4. Backend trả về JWT token (không cần fcmToken ở bước này)
        │
        ▼
5. Sau khi login thành công → Flutter gọi API đăng ký thiết bị
   POST /api/auth/register-device
   Authorization: Bearer <jwt_token>
   { "username": "hoang.tran", "fcmToken": "fXjK9...abc123" }
        │
        ▼
6. Backend lưu token vào DB: users.fcm_token = "fXjK9...abc123"
        │
        ▼
7. Khi Omni Report bị anomaly (owner = hoang.tran):
   Backend lấy users.fcm_token của hoang.tran
        │
        ▼
8. Backend dùng serviceAccountKey.json gọi Firebase API:
   "Gửi đến token fXjK9...abc123 với nội dung: ⚠️ Omni Report – WARNING"
        │
        ▼
9. Firebase chuyển notification đến điện thoại hoang.tran ✅
```

> [!TIP]
> **Tại sao tách register-device ra?**
> - Login chỉ là xác thực (username/password), không liên quan đến device
> - User có thể login trên web mà không cần FCM token
> - Khi reinstall app hoặc đổi điện thoại, chỉ cần gọi lại `/register-device` mà không cần login lại
> - Dễ mở rộng hơn khi cần 1 user đăng ký nhiều thiết bị (tablet + phone)


---

### Flutter Setup (chi tiết)

**1. Thêm Firebase vào Flutter project:**
```bash
# Cài FlutterFire CLI
dart pub global activate flutterfire_cli

# Trong thư mục Flutter project
flutterfire configure --project=<your-firebase-project-id>

flutterfire configure --project=pulseops-uit

# Lệnh này tự tạo: lib/firebase_options.dart, android/app/google-services.json, ios/GoogleService-Info.plist
```

**2. pubspec.yaml:**
```yaml
dependencies:
  firebase_core: ^3.0.0
  firebase_messaging: ^15.0.0
```

**3. Khởi tạo Firebase trong `main.dart`:**
```dart
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart'; // auto-generated bởi flutterfire configure

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,  // ← từ firebase_options.dart
  );
  runApp(MyApp());
}
```

**4. Lấy FCM Token và gửi lên backend khi login:**
```dart
// lib/services/auth_service.dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AuthService {
  final String baseUrl = 'http://localhost:8080';

  Future<String?> login(String username, String password) async {
    // 1. Lấy FCM token từ Firebase
    String? fcmToken = await FirebaseMessaging.instance.getToken();
    print('FCM Token: $fcmToken');  // Log để debug

    // 2. Gửi login request kèm fcmToken
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
        'fcmToken': fcmToken,   // ← Backend lưu token này
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['token'];  // JWT token để dùng các API khác
    }
    return null;
  }
}
```

**5. Xử lý notification khi app đang chạy:**
```dart
// Lắng nghe notification khi app foreground
FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  print('Nhận notification: ${message.notification?.title}');
  print('Body: ${message.notification?.body}');
  // Hiển thị dialog hoặc snackbar trong app
});
```

> [!NOTE]
> `google-services.json` (Android) và `GoogleService-Info.plist` (iOS) là cấu hình phía **client** (tương đương việc app biết kết nối vào Firebase project nào). Khác với `serviceAccountKey.json` là cấu hình phía **server**. Cả hai đều lấy từ cùng một Firebase project.


---

## Bước 6: Test push notification

Sau khi có FCM token (copy từ log Flutter), test qua Swagger UI:

```
POST /api/notifications/push
Authorization: Bearer <jwt_token>
{
  "fcmToken": "<fcm_token_from_flutter>",
  "title": "Test Alert",
  "body": "PulseOps Backend is working!",
  "severity": "NORMAL"
}
```

Hoặc test thẳng từ Firebase Console:
1. Vào **Messaging** → **Send your first message**
2. Nhập **Notification title** và **Text**
3. Target → **Single device** → paste FCM token
4. Click **Send message**

---

## Cấu trúc Firebase trong Flutter (thêm sau)

Để hoàn chỉnh Flutter integration:
```
android/app/google-services.json     ← từ Firebase Console (Android)
ios/Runner/GoogleService-Info.plist  ← từ Firebase Console (iOS)
```

Lấy các file này tại: **Firebase Console → Project Settings → Your apps → Add app**

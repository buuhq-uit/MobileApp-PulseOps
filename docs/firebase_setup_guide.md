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

## Bước 5: Lấy FCM Token từ Flutter App (Mobile)

Trong Flutter app, thêm dependency `firebase_messaging` và lấy token:

```dart
// pubspec.yaml
dependencies:
  firebase_messaging: ^15.0.0
  firebase_core: ^3.0.0
```

```dart
// lib/services/fcm_service.dart
import 'package:firebase_messaging/firebase_messaging.dart';

class FcmService {
  Future<String?> getToken() async {
    String? token = await FirebaseMessaging.instance.getToken();
    print('FCM Token: $token');
    return token;
  }
}
```

- Khi login, gửi FCM token lên backend trong field `fcmToken` của `LoginRequest`
- Backend sẽ tự lưu vào database và dùng để push notification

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

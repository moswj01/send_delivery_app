# Google Sign-In Integration Guide (Android)

## ขั้นตอนการตั้งค่า Google Sign-In สำหรับ Flutter Android

### 1. ดาวน์โหลด google-services.json

- ไปที่ [Google Cloud Console](https://console.cloud.google.com/)
- เลือก Project: **wj-dev-291518**
- ไปที่ **Google Auth Platform** → **Clients** → **Client ID for Android**
- คลิก **Download** เพื่อดาวน์โหลด `google-services.json`
- วางไฟล์ไว้ที่ `android/app/google-services.json`

### 2. ตั้งค่า build.gradle

**android/build.gradle** - เพิ่มในส่วน buildscript dependencies:

```gradle
classpath 'com.google.gms:google-services:4.3.15'
```

**android/app/build.gradle** - เพิ่มในส่วน plugins:

```gradle
id 'com.google.gms.google-services'
```

### 3. ติดตั้ง Dependencies

รันคำสั่ง:

```bash
flutter pub get
```

### 4. ใช้งาน Google Sign-In

#### ปุ่ม Google Login

```dart
import 'package:send/widgets/google_login_button.dart';

// ใช้งานใน Widget
GoogleLoginButton(
  onLoginSuccess: () {
    // ทำอะไรหลังจาก login สำเร็จ
  },
  onLoginFailed: () {
    // ทำอะไรถ้า login ล้มเหลว
  },
)
```

#### เรียกใช้ในหน้า Google Login

```dart
import 'package:send/app/modules/home/views/google_login_page.dart';

// นำทางไปยังหน้า Google Login
Get.to(() => GoogleLoginPage());
```

#### เรียก API โดยตรงจาก Controller

```dart
final homeController = Get.find<HomeController>();

// ล็อกอินด้วย Google
await homeController.loginWithGoogleDirect();

// ล็อกออต
await homeController.logout();
```

### 5. ดึง Token หลังจาก Login

```dart
import 'package:send/services/google_sign_in_service.dart';

// ดึง ID Token
final idToken = await GoogleSignInService.getIdToken();

// ดึง Access Token
final accessToken = await GoogleSignInService.getAccessToken();

// ดึงชื่อและอีเมล
final email = await GoogleSignInService.getUserEmail();
final name = await GoogleSignInService.getUserName();

// ตรวจสอบว่ากำลังเข้าสู่ระบบอยู่หรือไม่
final isSignedIn = await GoogleSignInService.isSignedIn();
```

### 6. Troubleshooting

#### ปัญหา: "Sign in with Google ไม่ทำงาน"

- ตรวจสอบว่า `google-services.json` มีอยู่ในโฟลเดอร์ `android/app/`
- ตรวจสอบว่า SHA-1 ตรงกับค่าที่ตั้งใน Google Cloud Console
- รัน `flutter clean && flutter pub get && flutter run`

#### ปัญหา: "SHA-1 certificate fingerprint ไม่ถูกต้อง"

รันคำสั่งนี้เพื่อได้รับ SHA-1:

```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

หรือสำหรับ Production keystore:

```bash
keytool -keystore [path-to-keystore] -list -v
```

#### ปัญหา: "Unable to find package google_sign_in"

```bash
flutter pub get
flutter clean
flutter pub get
```

### 7. Client ID ที่ใช้

```
Android Client ID:
949255951485-lcm73a2hauo09ntta6hkf88slrc6pu1j.apps.googleusercontent.com

Package name: com.sendcompany.send_delivery
SHA-1: AB:2C:7E:76:D5:72:DA:72:98:89:6A:9B:5C:DD:E4:81:D5:F3:F5:69
```

### 8. Flow ของ Google Login

```
User clicks Google Login Button
    ↓
Opens Google Sign-In Dialog
    ↓
User selects Google Account
    ↓
Google returns: Account + IdToken + AccessToken
    ↓
Save user data to SharedPreferences
    ↓
Update HomeController state
    ↓
Navigate to main page (/main-nav)
```

---

**Note:** ไม่ต้องใช้ Strapi สำหรับ Google Sign-In
Token ที่ได้จาก Google สามารถใช้เพื่อยืนยันตัวตนกับ backend ได้โดยตรง

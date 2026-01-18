// ตัวอย่างการใช้งาน Google Sign-In

// ═══════════════════════════════════════════════════════════════════
// 1. ใช้ปุ่ม GoogleLoginButton ในหน้า UI
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'widgets/google_login_button.dart';
import 'app/modules/home/controllers/home_controller.dart';

class MyLoginPage extends StatefulWidget {
@override
State<MyLoginPage> createState() => \_MyLoginPageState();
}

class \_MyLoginPageState extends State<MyLoginPage> {
final HomeController \_homeController = Get.find<HomeController>();

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(title: Text('Login')),
body: Center(
child: Padding(
padding: EdgeInsets.all(24),
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Text('เข้าสู่ระบบ SENd'),
SizedBox(height: 40),

              // ใช้ GoogleLoginButton
              Obx(() => GoogleLoginButton(
                isLoading: _homeController.isLoading.value,
                onLoginSuccess: () {
                  print('✓ Login successful');
                  // ระบบจะนำทางไปยังหน้าหลักอัตโนมัติ
                },
              )),
            ],
          ),
        ),
      ),
    );

}
}

// ═══════════════════════════════════════════════════════════════════
// 2. เรียกใช้ loginWithGoogleDirect() จากควบคุมต่างๆ
// ═══════════════════════════════════════════════════════════════════

class ManualGoogleLoginExample {
static Future<void> manualLogin() async {
final homeController = Get.find<HomeController>();

    // ล็อกอินด้วย Google
    bool success = await homeController.loginWithGoogleDirect();

    if (success) {
      print('✓ Login successful');
      // ตัวควบคุมจะนำทางไปยังหน้าหลักอัตโนมัติ
    } else {
      print('❌ Login failed: ${homeController.errorMessage.value}');
    }

}
}

// ═══════════════════════════════════════════════════════════════════
// 3. ใช้ GoogleSignInService โดยตรง
// ═══════════════════════════════════════════════════════════════════

import 'services/google_sign_in_service.dart';

class DirectGoogleSignInExample {
static Future<void> example() async {
// Sign in
final account = await GoogleSignInService.signIn();

    if (account != null) {
      print('User: ${account.email}');
      print('Name: ${account.displayName}');

      // ดึง tokens
      final idToken = await GoogleSignInService.getIdToken();
      final accessToken = await GoogleSignInService.getAccessToken();

      print('ID Token: $idToken');
      print('Access Token: $accessToken');
    }

    // Sign out
    await GoogleSignInService.signOut();

}

// ตรวจสอบว่า user กำลังเข้าสู่ระบบอยู่หรือไม่
static Future<void> checkSignInStatus() async {
final isSignedIn = await GoogleSignInService.isSignedIn();
if (isSignedIn) {
final email = await GoogleSignInService.getUserEmail();
final name = await GoogleSignInService.getUserName();
print('User is signed in: $email ($name)');
} else {
print('User is not signed in');
}
}
}

// ═══════════════════════════════════════════════════════════════════
// 4. ล็อกออตด้วย Google
// ═══════════════════════════════════════════════════════════════════

class GoogleLogoutExample {
static Future<void> logout() async {
final homeController = Get.find<HomeController>();

    // ล็อกออต (จะ sign out จาก Google โดยอัตโนมัติ)
    await homeController.logout();

    // ระบบจะนำทางกลับไปหน้า home อัตโนมัติ

}
}

// ═══════════════════════════════════════════════════════════════════
// 5. ใช้ Google Sign-In ใน Provider Pattern (Optional)
// ═══════════════════════════════════════════════════════════════════

/\*
หากต้องการใช้ provider pattern (เช่น Riverpod หรือ Provider package)
สามารถสร้าง Provider wrapper เพื่อจัดการ Google Sign-In:

final googleSignInProvider = FutureProvider<GoogleSignInAccount?>((ref) async {
return await GoogleSignInService.signIn();
});

// ใช้ใน Widget
Consumer(
builder: (context, ref, child) {
final account = ref.watch(googleSignInProvider);

    return account.when(
      data: (account) => Text('Logged in as: ${account?.email}'),
      loading: () => CircularProgressIndicator(),
      error: (err, stack) => Text('Error: $err'),
    );

},
)
\*/

// ═══════════════════════════════════════════════════════════════════
// 6. Integration กับ Backend (Optional)
// ═══════════════════════════════════════════════════════════════════

/\*
หากต้องการส่ง token ไปยัง backend เพื่อการยืนยัน:

class BackendAuthService {
static Future<bool> verifyGoogleToken(String idToken) async {
final response = await http.post(
Uri.parse('https://your-backend.com/auth/verify-google'),
headers: {'Content-Type': 'application/json'},
body: jsonEncode({'token': idToken}),
);

    return response.statusCode == 200;

}

// ใช้ใน login flow
static Future<void> loginWithGoogleAndBackend() async {
final account = await GoogleSignInService.signIn();

    if (account != null) {
      final auth = await account.authentication;
      final idToken = auth.idToken;

      // ส่ง token ไปยัง backend
      bool verified = await verifyGoogleToken(idToken!);

      if (verified) {
        print('✓ Token verified by backend');
        // ล็อกอิน
      }
    }

}
}
\*/

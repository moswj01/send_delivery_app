// Example: Facebook Login Button Implementation
// Add this to your login screen widget

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:send/app/modules/home/controllers/home_controller.dart';

class FacebookLoginButton extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return SizedBox(
          height: 56,
          child: Center(child: CircularProgressIndicator()),
        );
      }

      return Column(
        children: [
          // Facebook Login Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () async {
                final success = await controller.facebookLogin();
                if (!success && controller.errorMessage.value.isNotEmpty) {
                  Get.snackbar(
                    'ข้อผิดพลาด',
                    controller.errorMessage.value,
                    backgroundColor: Colors.red.shade50,
                    colorText: Colors.red.shade900,
                    snackPosition: SnackPosition.BOTTOM,
                  );
                }
              },
              icon: Icon(Icons.facebook),
              label: Text('เข้าสู่ระบบด้วย Facebook'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1877F2), // Facebook Blue
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          SizedBox(height: 16),
          // Error message display
          if (controller.errorMessage.value.isNotEmpty)
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                border: Border.all(color: Colors.red.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                controller.errorMessage.value,
                style: TextStyle(color: Colors.red.shade900, fontSize: 14),
              ),
            ),
        ],
      );
    });
  }
}

// Alternative: Minimal Facebook Button (simple implementation)
class SimpleFacebookButton extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () => controller.facebookLogin(),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        child: Text('Facebook Login'),
      ),
    );
  }
}

// Alternative: Custom Facebook Button with custom styling
class CustomFacebookButton extends StatelessWidget {
  final VoidCallback? onSuccess;
  final Function(String)? onError;

  CustomFacebookButton({this.onSuccess, this.onError});

  HomeController get controller => Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return GestureDetector(
        onTap: controller.isLoading.value
            ? null
            : () async {
                final success = await controller.facebookLogin();
                if (success) {
                  onSuccess?.call();
                } else if (controller.errorMessage.value.isNotEmpty) {
                  onError?.call(controller.errorMessage.value);
                }
              },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          decoration: BoxDecoration(
            color: Color(0xFF1877F2),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF1877F2).withOpacity(0.3),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: controller.isLoading.value
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.facebook, color: Colors.white),
                    SizedBox(width: 12),
                    Text(
                      'Continue with Facebook',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
        ),
      );
    });
  }
}

// Example: Full Login Screen with Multiple Auth Options
class AuthScreenExample extends StatelessWidget {
  final HomeController controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('เข้าสู่ระบบ')),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'เลือกวิธีเข้าสู่ระบบ',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 32),
            // Facebook Login Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: Obx(
                () => ElevatedButton.icon(
                  onPressed: controller.isLoading.value
                      ? null
                      : () => controller.facebookLogin(),
                  icon: Icon(Icons.facebook),
                  label: Text('เข้าสู่ระบบด้วย Facebook'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF1877F2),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ),
            SizedBox(height: 16),
            // Phone/OTP Login Button (existing)
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Navigate to phone login
                  // Get.to(() => PhoneLoginScreen());
                },
                icon: Icon(Icons.phone),
                label: Text('เข้าสู่ระบบด้วยเบอร์โทรศัพท์'),
              ),
            ),
            SizedBox(height: 16),
            // Email/Password Login Button (if available)
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () {
                  // Navigate to email login
                  // Get.to(() => EmailLoginScreen());
                },
                icon: Icon(Icons.email),
                label: Text('เข้าสู่ระบบด้วยอีเมล'),
              ),
            ),
            SizedBox(height: 24),
            // Error message
            Obx(() {
              if (controller.errorMessage.value.isEmpty)
                return SizedBox.shrink();

              return Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  border: Border.all(color: Colors.red.shade200),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        controller.errorMessage.value,
                        style: TextStyle(color: Colors.red.shade900),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// Usage in your Main/Login Screen:
/*
// In your existing login screen:

class LoginScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            children: [
              // Your existing UI components
              // ...
              
              // Add Facebook Login Button
              FacebookLoginButton(),
              
              // Or use the custom version:
              // CustomFacebookButton(
              //   onSuccess: () {
              //     // Handle successful login
              //     Get.snackbar('สำเร็จ', 'เข้าสู่ระบบสำเร็จ');
              //   },
              //   onError: (error) {
              //     // Handle error
              //     Get.snackbar('ข้อผิดพลาด', error);
              //   },
              // ),
            ],
          ),
        ),
      ),
    );
  }
}
*/

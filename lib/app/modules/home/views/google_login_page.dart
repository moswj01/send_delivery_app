import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:send/widgets/google_login_button.dart';
import '../controllers/home_controller.dart';

class GoogleLoginPage extends StatefulWidget {
  @override
  State<GoogleLoginPage> createState() => _GoogleLoginPageState();
}

class _GoogleLoginPageState extends State<GoogleLoginPage> {
  final HomeController _homeController = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('เข้าสู่ระบบ'), elevation: 0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: 40),

              // Logo หรือ Title
              Text(
                'SENd',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade600,
                ),
              ),

              SizedBox(height: 16),

              Text(
                'Professional Laundry Delivery Service',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),

              SizedBox(height: 60),

              // Google Login Button
              Obx(
                () => GoogleLoginButton(
                  isLoading: _homeController.isLoading.value,
                  onLoginSuccess: () {
                    print('✓ Login successful, navigating to main page');
                  },
                  onLoginFailed: () {
                    print('❌ Login failed');
                  },
                ),
              ),

              SizedBox(height: 24),

              // Divider
              Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text('หรือ'),
                  ),
                  Expanded(child: Divider()),
                ],
              ),

              SizedBox(height: 24),

              // Email/Password Login Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.toNamed('/login'),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: Colors.grey[200],
                    foregroundColor: Colors.black87,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'เข้าสู่ระบบด้วยอีเมลและรหัสผ่าน',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),

              SizedBox(height: 24),

              // Register Link
              TextButton(
                onPressed: () => Get.toNamed('/register'),
                child: RichText(
                  text: TextSpan(
                    text: 'ยังไม่มีบัญชี? ',
                    style: TextStyle(color: Colors.grey[600]),
                    children: [
                      TextSpan(
                        text: 'สมัครสมาชิก',
                        style: TextStyle(
                          color: Colors.blue.shade600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 24),

              // Guest Mode Button
              TextButton(
                onPressed: () {
                  _homeController.enterAsGuest();
                  Get.offAllNamed('/main-nav');
                },
                child: Text(
                  'เข้าสู่ระบบเป็นผู้เยี่ยมชม',
                  style: TextStyle(color: Colors.grey[500], fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

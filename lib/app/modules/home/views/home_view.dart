import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:send/app/modules/home/register_view.dart';
import 'package:send/app/modules/home/views/otp_phone_input_view.dart';
import 'main_nav_view.dart';
import '../controllers/home_controller.dart';

class HomeView extends GetView<HomeController> {
  HomeView({super.key});
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE53935),
      body: Stack(
        children: [
          // Background image
          Positioned.fill(
            child: Image.asset('assets/login-bg.png', fit: BoxFit.cover),
          ),
          Center(
            child: SingleChildScrollView(
              child: Container(
                margin: EdgeInsets.only(top: 120),
                width: MediaQuery.of(context).size.width * 0.9,
                padding: const EdgeInsets.symmetric(
                  vertical: 32,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFB23A48).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top image
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'เข้าสู่ระบบ',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Email
                    TextField(
                      controller: emailController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: 'อีเมล เช่น username@gmail.com',
                        labelText: 'อีเมล',
                        labelStyle: GoogleFonts.notoSansThai(),
                        hintStyle: GoogleFonts.notoSansThai(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Password
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: 'รหัสผ่าน',
                        labelText: 'รหัสผ่าน',
                        labelStyle: GoogleFonts.notoSansThai(),
                        hintStyle: GoogleFonts.notoSansThai(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        suffixIcon: Icon(Icons.visibility_off),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {},
                        child: Text(
                          'ลืมรหัสผ่าน?',
                          style: GoogleFonts.notoSansThai(color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: Obx(
                        () => ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF142850),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: controller.isLoading.value
                              ? null
                              : () async {
                                  final email = emailController.text.trim();
                                  final password = passwordController.text
                                      .trim();
                                  final success = await controller.login(
                                    identifier: email,
                                    password: password,
                                  );
                                  if (success) {
                                    Get.offAll(() => const MainNavView());
                                  } else {
                                    if (controller
                                        .errorMessage
                                        .value
                                        .isNotEmpty) {
                                      Get.snackbar(
                                        'ผิดพลาด',
                                        controller.errorMessage.value,
                                        backgroundColor: Colors.red,
                                        colorText: Colors.white,
                                      );
                                    }
                                  }
                                },
                          child: controller.isLoading.value
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  'เข้าสู่ระบบ',
                                  style: GoogleFonts.notoSansThai(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Divider with text
                    Row(
                      children: [
                        const Expanded(
                          child: Divider(color: Colors.white54, thickness: 1),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'หรือเข้าสู่ระบบด้วย',
                            style: GoogleFonts.notoSansThai(
                              fontSize: 13,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                        const Expanded(
                          child: Divider(color: Colors.white54, thickness: 1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Social login buttons - all in one row, icon only
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _socialIconButton(
                          onTap: () => Get.to(() => const OtpPhoneInputView()),
                          icon: const Icon(
                            Icons.sms_outlined,
                            color: Colors.white,
                            size: 24,
                          ),
                          bgColor: const Color(0xFF25D366),
                        ),
                        const SizedBox(width: 16),
                        _socialIconButton(
                          onTap: () => controller.loginWithFacebook(),
                          icon: Image.asset(
                            'assets/fb.png',
                            width: 24,
                            height: 24,
                          ),
                          bgColor: const Color(0xFF1877F2),
                        ),
                        const SizedBox(width: 16),
                        _socialIconButton(
                          onTap: () => controller.loginWithGoogle(),
                          icon: Image.asset(
                            'assets/gg.png',
                            width: 24,
                            height: 24,
                          ),
                          bgColor: Colors.white,
                        ),
                        if (Platform.isIOS) ...[
                          const SizedBox(width: 16),
                          _socialIconButton(
                            onTap: () => controller.loginWithApple(),
                            icon: const Icon(
                              Icons.apple,
                              color: Colors.white,
                              size: 24,
                            ),
                            bgColor: Colors.black,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "ยังไม่มีบัญชี? ",
                          style: GoogleFonts.notoSansThai(color: Colors.white),
                        ),
                        TextButton(
                          onPressed: () {
                            Get.to(() => RegisterView());
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'สมัครสมาชิก',
                            style: GoogleFonts.notoSansThai(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Browse as guest
                    TextButton(
                      onPressed: () {
                        Get.offAll(() => const MainNavView());
                      },
                      child: Text(
                        'ดูบริการก่อน (ไม่ต้องเข้าสู่ระบบ)',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 14,
                          color: Colors.white70,
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white70,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Privacy Policy & Terms link
                    GestureDetector(
                      onTap: () => launchUrl(
                        Uri.parse(
                          'https://www.sendgooddelivery.com/privacy-policy',
                        ),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: Text(
                        'นโยบายความเป็นส่วนตัว & ข้อกำหนดการใช้งาน',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 12,
                          color: Colors.white70,
                          decoration: TextDecoration.underline,
                          decorationColor: Colors.white70,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _socialIconButton({
    required VoidCallback onTap,
    required Widget icon,
    required Color bgColor,
  }) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: bgColor == Colors.white
                ? Border.all(color: Colors.grey.shade300, width: 1)
                : null,
          ),
          child: Center(child: icon),
        ),
      ),
    );
  }
}

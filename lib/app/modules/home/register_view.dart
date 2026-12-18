import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'controllers/home_controller.dart';

class RegisterView extends StatelessWidget {
  RegisterView({
    Key? key,
    String? initialEmail,
    String? initialUsername,
    String? initialPhone,
  }) : _initialEmail = initialEmail,
       _initialUsername = initialUsername,
       _initialPhone = initialPhone,
       super(key: key);

  final String? _initialEmail;
  final String? _initialUsername;
  final String? _initialPhone;

  final HomeController controller = Get.find<HomeController>();
  final _formKey = GlobalKey<FormState>();
  late final _usernameController = TextEditingController(
    text: _initialUsername ?? '',
  );
  late final _emailController = TextEditingController(
    text: _initialEmail ?? '',
  );
  final _passwordController = TextEditingController();
  late final _phoneController = TextEditingController(
    text: _initialPhone ?? '',
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background image
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/login-bg.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Content
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Header with back button and title
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
                    child: Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: IconButton(
                            onPressed: () => Get.back(),
                            icon: const Icon(
                              Icons.arrow_back_ios_new,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // White container for form
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 150, 16, 16),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                        BoxShadow(
                          color: Colors.white.withOpacity(0.1),
                          blurRadius: 5,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Username field
                          TextFormField(
                            controller: _usernameController,
                            decoration: InputDecoration(
                              labelText: 'ชื่อผู้ใช้',
                              labelStyle: GoogleFonts.notoSansThai(
                                color: Colors.grey[600],
                              ),
                              floatingLabelStyle: GoogleFonts.notoSansThai(
                                color: const Color(0xFFFF9090),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Colors.grey,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFFF9090),
                                  width: 2,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              prefixIcon: const Icon(
                                Icons.person_outline,
                                color: Color(0xFFFF9090),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'กรุณากรอกชื่อผู้ใช้';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Email field
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'อีเมล',
                              labelStyle: GoogleFonts.notoSansThai(
                                color: Colors.grey[600],
                              ),
                              floatingLabelStyle: GoogleFonts.notoSansThai(
                                color: const Color(0xFFFF9090),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Colors.grey,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFFF9090),
                                  width: 2,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              prefixIcon: const Icon(
                                Icons.email_outlined,
                                color: Color(0xFFFF9090),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'กรุณากรอกอีเมล';
                              }
                              if (!GetUtils.isEmail(value)) {
                                return 'กรุณากรอกอีเมลให้ถูกต้อง';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Password field
                          TextFormField(
                            controller: _passwordController,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: 'รหัสผ่าน',
                              labelStyle: GoogleFonts.notoSansThai(
                                color: Colors.grey[600],
                              ),
                              floatingLabelStyle: GoogleFonts.notoSansThai(
                                color: const Color(0xFFFF9090),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Colors.grey,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFFF9090),
                                  width: 2,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              prefixIcon: const Icon(
                                Icons.lock_outline,
                                color: Color(0xFFFF9090),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'กรุณากรอกรหัสผ่าน';
                              }
                              if (value.length < 6) {
                                return 'รหัสผ่านต้องมีความยาวอย่างน้อย 6 ตัวอักษร';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Phone field
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: 'เบอร์โทรศัพท์',
                              labelStyle: GoogleFonts.notoSansThai(
                                color: Colors.grey[600],
                              ),
                              floatingLabelStyle: GoogleFonts.notoSansThai(
                                color: const Color(0xFFFF9090),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Colors.grey,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFFF9090),
                                  width: 2,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              prefixIcon: const Icon(
                                Icons.phone_outlined,
                                color: Color(0xFFFF9090),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'กรุณากรอกเบอร์โทรศัพท์';
                              }
                              if (!RegExp(r'^\d{10}$').hasMatch(value)) {
                                return 'กรุณากรอกเบอร์โทรศัพท์ให้ถูกต้อง';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),

                          // Register button
                          Obx(
                            () => ElevatedButton(
                              onPressed: controller.isLoading.value
                                  ? null
                                  : () {
                                      if (_formKey.currentState!.validate()) {
                                        controller.register(
                                          username: _usernameController.text
                                              .trim(),
                                          email: _emailController.text.trim(),
                                          password: _passwordController.text,
                                          phone: _phoneController.text.trim(),
                                        );
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFF9090),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: controller.isLoading.value
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      'สมัครสมาชิก',
                                      style: GoogleFonts.notoSansThai(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),

                          // Error message
                          Obx(
                            () => Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: controller.errorMessage.value.isNotEmpty
                                  ? Text(
                                      controller.errorMessage.value,
                                      style: GoogleFonts.notoSansThai(
                                        color: Colors.red,
                                        fontSize: 14,
                                      ),
                                      textAlign: TextAlign.center,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ),

                          const SizedBox(height: 16),
                          // Privacy policy & terms
                          Text.rich(
                            TextSpan(
                              style: GoogleFonts.notoSansThai(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                              children: [
                                const TextSpan(
                                  text: 'การสมัครสมาชิกแสดงว่าคุณยอมรับ ',
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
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
                                color: const Color(0xFFFF9090),
                                decoration: TextDecoration.underline,
                                decorationColor: const Color(0xFFFF9090),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

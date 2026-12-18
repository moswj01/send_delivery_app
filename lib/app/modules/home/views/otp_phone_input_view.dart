import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:send/app/modules/home/controllers/home_controller.dart';
import 'package:send/services/otp_service.dart';
import 'otp_input_view.dart';

class OtpPhoneInputView extends StatefulWidget {
  const OtpPhoneInputView({super.key});

  @override
  State<OtpPhoneInputView> createState() => _OtpPhoneInputViewState();
}

class _OtpPhoneInputViewState extends State<OtpPhoneInputView> {
  final TextEditingController _phoneController = TextEditingController();
  final HomeController _controller = Get.find<HomeController>();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _submitPhoneNumber() async {
    final phoneNumber = _phoneController.text.trim();

    if (phoneNumber.isEmpty) {
      Get.snackbar(
        'ผิดพลาด',
        'กรุณากรอกหมายเลขโทรศัพท์',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
      );
      return;
    }

    if (!OtpService.isValidPhoneNumber(phoneNumber)) {
      Get.snackbar(
        'ผิดพลาด',
        'หมายเลขโทรศัพท์ไม่ถูกต้อง\nเช่น 0812345678 หรือ +66812345678',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
      );
      return;
    }

    // Send OTP
    final success = await _controller.sendOtpToPhone(phoneNumber: phoneNumber);

    if (success) {
      // Navigate to OTP input page
      Get.to(() => OtpInputView(phoneNumber: phoneNumber));
    } else {
      if (_controller.errorMessage.value.isNotEmpty) {
        Get.snackbar(
          'ผิดพลาด',
          _controller.errorMessage.value,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
        );
      }
    }
  }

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
                margin: const EdgeInsets.symmetric(horizontal: 20),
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
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'เข้าสู่ระบบด้วย OTP',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'กรอกหมายเลขโทรศัพท์ของคุณ',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Phone Number Input
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: '0812345678 หรือ +66812345678',
                        labelText: 'หมายเลขโทรศัพท์',
                        labelStyle: GoogleFonts.notoSansThai(),
                        hintStyle: GoogleFonts.notoSansThai(),
                        prefixIcon: const Icon(Icons.phone),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'เราจะส่ง OTP 6 หลักไปยังหมายเลขของคุณ',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Submit Button
                    Obx(
                      () => SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF142850),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _controller.isLoading.value
                              ? null
                              : _submitPhoneNumber,
                          child: _controller.isLoading.value
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  'ส่ง OTP',
                                  style: GoogleFonts.notoSansThai(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Back Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white, width: 2),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () => Get.back(),
                        child: Text(
                          'ย้อนกลับ',
                          style: GoogleFonts.notoSansThai(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

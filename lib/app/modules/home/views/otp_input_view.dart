import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:send/app/modules/home/controllers/home_controller.dart';

class OtpInputView extends StatefulWidget {
  final String phoneNumber;

  const OtpInputView({super.key, required this.phoneNumber});

  @override
  State<OtpInputView> createState() => _OtpInputViewState();
}

class _OtpInputViewState extends State<OtpInputView> {
  late final List<TextEditingController> _otpControllers;
  late final List<FocusNode> _focusNodes;
  final HomeController _controller = Get.find<HomeController>();
  int _secondsRemaining = 300; // 5 minutes
  late Future<void> _timerFuture;

  @override
  void initState() {
    super.initState();
    _otpControllers = List.generate(6, (_) => TextEditingController());
    _focusNodes = List.generate(6, (_) => FocusNode());
    _startTimer();
  }

  void _startTimer() {
    _secondsRemaining = 300;
    _timerFuture = Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() {
          _secondsRemaining--;
        });
        return _secondsRemaining > 0;
      }
      return false;
    });
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  void _onOtpFieldChanged(String value, int index) {
    if (value.isNotEmpty) {
      if (value.length > 1) {
        _otpControllers[index].text = value[0];
      }

      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        // Auto-submit when all 6 digits are filled
        _focusNodes[index].unfocus();
      }
    }
  }

  String _getOtpCode() {
    return _otpControllers.map((c) => c.text).join();
  }

  bool _isOtpComplete() {
    return _otpControllers.every((c) => c.text.isNotEmpty);
  }

  void _submitOtp() async {
    final otp = _getOtpCode();

    if (!_isOtpComplete()) {
      Get.snackbar(
        'ผิดพลาด',
        'กรุณากรอก OTP 6 หลัก',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
      );
      return;
    }

    final success = await _controller.verifyOtpAndLogin(
      phoneNumber: widget.phoneNumber,
      otp: otp,
    );

    if (!success && _controller.errorMessage.value.isNotEmpty) {
      // Clear the form
      for (var controller in _otpControllers) {
        controller.clear();
      }
      _focusNodes[0].requestFocus();
    }
  }

  void _resendOtp() async {
    final success = await _controller.resendOtp(
      phoneNumber: widget.phoneNumber,
    );
    if (success) {
      // Reset form and timer
      for (var controller in _otpControllers) {
        controller.clear();
      }
      _focusNodes[0].requestFocus();
      _startTimer();
    }
  }

  @override
  void dispose() {
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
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
                        'ยืนยัน OTP',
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
                        'เราได้ส่ง OTP ไปยัง ${widget.phoneNumber}',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // OTP Input Fields
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(
                        6,
                        (index) => SizedBox(
                          width: 50,
                          height: 60,
                          child: TextField(
                            controller: _otpControllers[index],
                            focusNode: _focusNodes[index],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            maxLength: 1,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white,
                              counterText: '',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: Colors.blue[700]!,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onChanged: (value) {
                              _onOtpFieldChanged(value, index);
                            },
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Timer and Resend
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'หมดเวลาในอีก ${_formatTime(_secondsRemaining)}',
                          style: GoogleFonts.notoSansThai(
                            fontSize: 14,
                            color: _secondsRemaining < 60
                                ? Colors.red[100]
                                : Colors.white70,
                          ),
                        ),
                        TextButton(
                          onPressed: _secondsRemaining > 0 ? null : _resendOtp,
                          child: Text(
                            'ส่ง OTP ใหม่',
                            style: GoogleFonts.notoSansThai(
                              color: _secondsRemaining > 0
                                  ? Colors.white30
                                  : Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Verify Button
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
                          onPressed:
                              _controller.isLoading.value || !_isOtpComplete()
                              ? null
                              : _submitOtp,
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
                                  'ยืนยัน OTP',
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

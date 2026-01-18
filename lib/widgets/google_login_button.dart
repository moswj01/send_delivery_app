import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/google_sign_in_service.dart';

class GoogleLoginButton extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  final VoidCallback? onLoginFailed;
  final bool isLoading;

  const GoogleLoginButton({
    this.onLoginSuccess,
    this.onLoginFailed,
    this.isLoading = false,
  });

  @override
  State<GoogleLoginButton> createState() => _GoogleLoginButtonState();
}

class _GoogleLoginButtonState extends State<GoogleLoginButton> {
  late bool _isLoading;

  @override
  void initState() {
    super.initState();
    _isLoading = widget.isLoading;
  }

  @override
  void didUpdateWidget(GoogleLoginButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading != oldWidget.isLoading) {
      setState(() {
        _isLoading = widget.isLoading;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _isLoading ? null : _handleGoogleLogin,
      icon: _isLoading
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : Icon(Icons.login),
      label: Text(
        _isLoading ? 'กำลังเข้าสู่ระบบ...' : 'Sign in with Google',
        style: TextStyle(fontSize: 16),
      ),
      style: ElevatedButton.styleFrom(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        side: BorderSide(color: Colors.grey[300]!),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _isLoading = true);

    try {
      final account = await GoogleSignInService.signIn();

      if (account != null) {
        final auth = await account.authentication;

        print('✓ Google Sign-In Success');
        print('Email: ${account.email}');
        print('Name: ${account.displayName}');
        print('ID Token: ${auth.idToken}');
        print('Access Token: ${auth.accessToken}');

        Get.snackbar(
          'สำเร็จ',
          'เข้าสู่ระบบด้วย Google สำเร็จ',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          duration: Duration(seconds: 2),
        );

        widget.onLoginSuccess?.call();
      } else {
        widget.onLoginFailed?.call();
      }
    } catch (e) {
      print('❌ Login Error: $e');

      Get.snackbar(
        'เกิดข้อผิดพลาด',
        'ไม่สามารถเข้าสู่ระบบได้',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        duration: Duration(seconds: 3),
      );

      widget.onLoginFailed?.call();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

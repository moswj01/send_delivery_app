import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:send/app/config/api_config.dart';

/// Phone login by one-time code.
///
/// The server creates, sends and checks the code. The app never sees the SMS
/// provider's credentials and never decides by itself whether a code is right.
class OtpService {
  static const Map<String, String> _jsonHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  /// Message from the last failed call, already in Thai, or null.
  static String? lastError;

  /// Ask the server to text a code to [phoneNumber]. True when it was sent.
  static Future<bool> sendOtp({required String phoneNumber}) async {
    lastError = null;
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.api}/auth/otp/request'),
            headers: _jsonHeaders,
            body: jsonEncode({'phone': formatPhoneNumber(phoneNumber)}),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode >= 200 && response.statusCode < 300) return true;
      lastError = _thaiError(response);
      return false;
    } catch (_) {
      lastError = 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาลองใหม่';
      return false;
    }
  }

  /// Check the code with the server. On success the server signs the user in
  /// (creating the account on first use) and returns the session.
  /// Result: `{success: true, jwt, user, isNewUser}` or `{success: false, error}`.
  static Future<Map<String, dynamic>> verifyOtpAndAuthenticate({
    required String phoneNumber,
    required String otp,
  }) async {
    lastError = null;
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.api}/auth/otp/verify'),
            headers: _jsonHeaders,
            body: jsonEncode({
              'phone': formatPhoneNumber(phoneNumber),
              'code': otp.trim(),
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data['jwt'] is String) {
          return {
            'success': true,
            'jwt': data['jwt'],
            'refreshToken': data['refreshToken'],
            'user': data['user'],
            'isNewUser': data['isNewUser'] == true,
          };
        }
      }
      lastError = _thaiError(response);
      return {'success': false, 'error': lastError};
    } catch (_) {
      lastError = 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาลองใหม่';
      return {'success': false, 'error': lastError};
    }
  }

  /// Returns the JWT when the code is right, otherwise null.
  static Future<String?> verifyOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    final result = await verifyOtpAndAuthenticate(
      phoneNumber: phoneNumber,
      otp: otp,
    );
    return result['success'] == true ? result['jwt'] as String? : null;
  }

  /// Send a fresh code to the same number.
  static Future<bool> resendOtp({required String phoneNumber}) =>
      sendOtp(phoneNumber: phoneNumber);

  /// Thai mobile numbers: 0XXXXXXXXX or 66XXXXXXXXX (a leading + is fine).
  static bool isValidPhoneNumber(String phoneNumber) {
    final digitsOnly = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length == 10 && digitsOnly.startsWith('0')) return true;
    if (digitsOnly.length == 11 && digitsOnly.startsWith('66')) return true;
    return false;
  }

  /// Format a phone number as 0XXXXXXXXX.
  static String formatPhoneNumber(String phoneNumber) {
    final digitsOnly = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.startsWith('66') && digitsOnly.length == 11) {
      return '0${digitsOnly.substring(2)}';
    }
    return digitsOnly;
  }

  static String _thaiError(http.Response response) {
    String? code;
    try {
      final body = jsonDecode(response.body);
      if (body is Map && body['error'] is Map) {
        code = body['error']['name']?.toString();
      }
    } catch (_) {}

    if (response.statusCode == 429) {
      return 'ขอรหัสบ่อยเกินไป กรุณารอสักครู่แล้วลองใหม่';
    }
    if (response.statusCode == 503 || code == 'ProviderNotConfigured') {
      return 'ระบบส่ง SMS ยังไม่พร้อมใช้งาน กรุณาเข้าสู่ระบบด้วยวิธีอื่น';
    }
    if (response.statusCode == 400 || response.statusCode == 401) {
      return 'รหัส OTP ไม่ถูกต้องหรือหมดอายุ กรุณาลองใหม่';
    }
    return 'เกิดข้อผิดพลาด กรุณาลองใหม่ (${response.statusCode})';
  }
}

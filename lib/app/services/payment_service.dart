import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:send/app/config/api_config.dart';

/// บริการแจ้งชำระเงิน — อัปโหลดสลิปแล้วสร้าง transaction (payment/pending)
/// ผูกกับออเดอร์ ให้แอดมินกดยืนยันในระบบหลังบ้าน
class PaymentService {
  static const String _base = '${ApiConfig.api}';

  static Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? prefs.getString('strapi_jwt');
  }

  /// อัปโหลดไฟล์สลิปขึ้น Strapi upload คืน id ของไฟล์
  static Future<int?> uploadSlip(String filePath) async {
    final token = await _token();
    if (token == null) return null;

    final request = http.MultipartRequest('POST', Uri.parse('$_base/upload'));
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('files', filePath));

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      if (data is List && data.isNotEmpty) return data[0]['id'] as int?;
    }
    return null;
  }

  /// แจ้งชำระเงินสำหรับออเดอร์ — สร้าง transaction สถานะรอยืนยัน
  /// [method] = transfer | promptpay ; [slipId] = id ไฟล์จาก uploadSlip (ถ้ามี)
  static Future<bool> submitPayment({
    required int orderId,
    required double amount,
    required String method,
    int? slipId,
    String? note,
  }) async {
    final token = await _token();
    if (token == null) return false;

    final body = jsonEncode({
      'data': {
        'order': orderId,
        'amount': amount,
        'method': method,
        'slip': slipId,
        'note': note,
        // type/trx_status/ผู้ใช้ ถูกบังคับฝั่งเซิร์ฟเวอร์อยู่แล้ว
      },
    });

    final response = await http.post(
      Uri.parse('$_base/transactions'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: body,
    );

    return response.statusCode == 200 || response.statusCode == 201;
  }
}

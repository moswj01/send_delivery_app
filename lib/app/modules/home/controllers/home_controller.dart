import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:http/http.dart' as http;
import 'package:send/services/strapi_auth_service.dart';
import 'package:send/services/otp_service.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../../order/models/order_model.dart' as order_model;
import '../../store/models/store_model.dart';
import '../../../services/order_monitoring_service.dart';
import 'package:send/app/config/api_config.dart';

class HomeController extends GetxController {
  // ตรวจสอบเบอร์โทร หลัง social login — ถ้ายังไม่มีให้กรอกก่อน
  Future<void> _navigateAfterSocialLogin(Map<String, dynamic> userMap) async {
    final phone = userMap['phone'] ?? userMap['p_no'] ?? '';
    if (phone.toString().trim().isEmpty) {
      // ยังไม่มีเบอร์โทร → แสดง dialog ให้กรอกก่อน
      await _showPhoneRequiredDialog();
    } else {
      Get.offAllNamed('/main-nav');
    }
  }

  Future<void> _showPhoneRequiredDialog() async {
    final phoneCtrl = TextEditingController();
    final result = await Get.dialog<String>(
      PopScope(
        canPop: false, // ห้ามปิดโดยไม่กรอก
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'กรุณาเพิ่มเบอร์โทรศัพท์',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('เพื่อใช้งานระบบจัดส่ง กรุณากรอกเบอร์โทรศัพท์ของคุณ'),
              const SizedBox(height: 16),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: InputDecoration(
                  hintText: '0812345678',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  counterText: '',
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE53935),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  final phone = phoneCtrl.text.trim();
                  if (phone.length >= 9) {
                    Get.back(result: phone);
                  } else {
                    Get.snackbar(
                      'ผิดพลาด',
                      'กรุณากรอกเบอร์โทรศัพท์ที่ถูกต้อง',
                      backgroundColor: Colors.red.shade100,
                      colorText: Colors.red.shade900,
                    );
                  }
                },
                child: Text('ยืนยัน', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
      barrierDismissible: false,
    );

    if (result != null && result.isNotEmpty) {
      await _savePhoneAfterSocialLogin(result);
    }

    Get.offAllNamed('/main-nav');
  }

  Future<void> _savePhoneAfterSocialLogin(String phone) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final authToken = prefs.getString('token');
      final userId = _user.value?['id'];

      // Save locally
      await prefs.setString('phone', phone);
      await prefs.setString('p_no', phone);
      _user.value = {...?_user.value, 'phone': phone, 'p_no': phone};
      await prefs.setString('user', jsonEncode(_user.value));

      // Update on server
      if (authToken != null && userId != null) {
        await http.put(
          Uri.parse('${ApiConfig.api}/users/$userId'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $authToken',
          },
          body: jsonEncode({'p_no': phone}),
        );
        debugPrint('Phone updated on server: $phone');
      }
    } catch (e) {
      debugPrint('Error saving phone: $e');
    }
  }

  // ฟังก์ชันเปลี่ยนรหัสผ่าน (Strapi: PUT /api/users/me/password)
  Future<bool> resetPassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) {
        Get.snackbar(
          'ผิดพลาด',
          'กรุณาเข้าสู่ระบบใหม่',
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
        return false;
      }
      final response = await http.put(
        Uri.parse('${ApiConfig.api}/users/me/password'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'currentPassword': oldPassword,
          'password': newPassword,
          'passwordConfirmation': newPassword,
        }),
      );
      if (response.statusCode == 200) {
        return true;
      } else {
        final data = jsonDecode(response.body);
        final msg = data['error']?['message'] ?? 'เกิดข้อผิดพลาด';
        Get.snackbar(
          'ผิดพลาด',
          msg,
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
        return false;
      }
    } catch (e) {
      Get.snackbar(
        'ผิดพลาด',
        'เกิดข้อผิดพลาดในการเชื่อมต่อ',
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade900,
      );
      return false;
    }
  }

  // ฟังก์ชันเปลี่ยนเบอร์โทร (Strapi: PUT /api/users/me)
  Future<bool> updatePhoneNumber({required String newPhone}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final authToken = prefs.getString('token');
      final userId = prefs.getInt('userId') ?? _user.value?['id'];
      if (authToken == null || authToken.isEmpty) {
        Get.snackbar(
          'ผิดพลาด',
          'กรุณาเข้าสู่ระบบใหม่',
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
        return false;
      }

      if (userId == null) {
        Get.snackbar(
          'ผิดพลาด',
          'ไม่พบข้อมูลผู้ใช้ กรุณาเข้าสู่ระบบใหม่',
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
        return false;
      }

      final response = await http.put(
        Uri.parse('${ApiConfig.api}/users/$userId'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({'p_no': newPhone}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        Map<String, dynamic> updatedUser = {};
        if (data is Map<String, dynamic>) {
          if (data['data'] is Map<String, dynamic>) {
            final userData = data['data'];
            if (userData['attributes'] is Map<String, dynamic>) {
              updatedUser = {'id': userData['id'], ...userData['attributes']};
            }
          } else {
            updatedUser = data;
          }
        }

        final mergedUser = {
          ...?_user.value,
          ...updatedUser,
          'p_no': newPhone,
          'phone': newPhone,
        };

        _user.value = mergedUser;
        await prefs.setString('user', jsonEncode(mergedUser));
        await prefs.setString('phone', newPhone);
        await prefs.setString('p_no', newPhone);
        return true;
      } else {
        final data = jsonDecode(response.body);
        final msg = data['error']?['message'] ?? 'เกิดข้อผิดพลาด';
        // Show more detail if available
        final detail = data['error']?['details']?.toString();
        final fullMsg = detail != null ? '$msg: $detail' : msg;
        Get.snackbar(
          'ผิดพลาด',
          fullMsg,
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
        return false;
      }
    } catch (e) {
      Get.snackbar(
        'ผิดพลาด',
        'เกิดข้อผิดพลาดในการเปลี่ยนเบอร์',
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade900,
      );
      return false;
    }
  }

  // ฟังก์ชันอัปโหลดรูปโปรไฟล์ (Strapi: PUT /api/users/me + upload)
  Future<bool> pickAndUploadProfileImage() async {
    try {
      // ใช้ image_picker (ต้องเพิ่ม dependency ใน pubspec.yaml)
      // import 'package:image_picker/image_picker.dart';
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return false;

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) {
        Get.snackbar(
          'ผิดพลาด',
          'กรุณาเข้าสู่ระบบใหม่',
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
        return false;
      }

      final request = http.MultipartRequest(
        'PUT',
        Uri.parse('${ApiConfig.api}/users/me'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        await http.MultipartFile.fromPath('image', picked.path),
      );

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 200) {
        // อัปเดต user ใน controller
        final data = jsonDecode(response.body);
        _user.value = data;
        await prefs.setString('user', jsonEncode(data));
        return true;
      } else {
        final data = jsonDecode(response.body);
        final msg = data['error']?['message'] ?? 'เกิดข้อผิดพลาด';
        Get.snackbar(
          'ผิดพลาด',
          msg,
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
        return false;
      }
    } catch (e) {
      Get.snackbar(
        'ผิดพลาด',
        'เกิดข้อผิดพลาดในการอัปโหลดรูป',
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade900,
      );
      return false;
    }
  }

  /// ยกเลิกออร์เดอร์ (API จริง)
  /// Strapi v5 ใช้ documentId สำหรับ PUT/DELETE operations
  Future<void> cancelOrder(int orderId) async {
    if (isDemoMode.value) {
      // Demo mode: อัปเดตสถานะใน mock data
      final idx = orders.indexWhere((o) => o.id == orderId);
      if (idx != -1) {
        orders[idx].orderStatus = 'cancelled';
        orders.refresh();
      }
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('ไม่พบ token');

    // Find the order to get documentId (Strapi v5 requires documentId for PUT/DELETE)
    final order = orders.firstWhereOrNull((o) => o.id == orderId);
    if (order == null) {
      throw Exception('ไม่พบออเดอร์ ID: $orderId');
    }

    // Use documentId if available, otherwise fall back to numeric id
    final identifier = order.documentId ?? orderId.toString();
    final url = '${ApiConfig.api}/orders/$identifier';

    // Strapi v5 requires data wrapper
    // Valid values: pending, processing, cancelled, completed
    final body = jsonEncode({
      'data': {'order_status': 'cancelled'},
    });
    print('[CancelOrder] Order ID: $orderId, DocumentId: ${order.documentId}');
    print('[CancelOrder] URL: $url');
    print('[CancelOrder] Body: $body');
    final response = await http.put(
      Uri.parse(url),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: body,
    );
    print('[CancelOrder] Response status: ${response.statusCode}');
    print('[CancelOrder] Response body: ${response.body}');
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('API error: ${response.statusCode} ${response.body}');
    }
    // Refresh orders after cancel
    await fetchUserOrders();
  }

  // Guest mode flag
  final RxBool isGuest = false.obs;
  // Demo mode for screenshots
  final isDemoMode = false.obs; // Set to false to use real API data

  // ข้อมูล user
  final Rxn<Map<String, dynamic>> _user = Rxn<Map<String, dynamic>>();
  Map<String, dynamic>? get user => _user.value;

  // Token observable
  final RxString token = ''.obs;

  Future<void> _loadSavedToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('token') ?? '';
      final savedUser = prefs.getString('user');

      print('Loading saved session...');
      print('Token exists: ${savedToken.isNotEmpty}');
      print('User data exists: ${savedUser != null}');

      if (savedToken.isNotEmpty) {
        token.value = savedToken;

        if (savedUser != null) {
          try {
            _user.value = jsonDecode(savedUser);
            print(
              'Successfully restored session for user: ${_user.value?["username"]}',
            );

            // Start order monitoring for restored session
            _startOrderMonitoring();

            // Fetch user data in background
            fetchUserOrders();

            // Navigate to main page if currently on login/register page
            Future.delayed(Duration(milliseconds: 100), () {
              final currentRoute = Get.currentRoute;
              print('Current route: $currentRoute');
              if (currentRoute == '/home' ||
                  currentRoute == '/login' ||
                  currentRoute == '/register') {
                print('Auto-navigating to main page after session restore');
                Get.offAllNamed('/main-nav');
              }
            });
          } catch (e) {
            print('Error parsing saved user data: $e');
            // Clear invalid data
            await prefs.remove('user');
            await prefs.remove('token');
            token.value = '';
          }
        }
      } else {
        print('No saved session found');
      }
    } catch (e) {
      print('Error loading saved session: $e');
    }
  }

  // Guest access method
  void enterAsGuest() {
    _user.value = null;
    isGuest.value = true;
    orders.clear();
    // Optionally, navigate to the main/home page or show a snackbar
    Get.snackbar(
      'เข้าสู่ระบบแบบ Guest',
      'คุณกำลังใช้งานในโหมด Guest',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  // รายการ orders
  final RxList<order_model.Order> orders = RxList<order_model.Order>();

  // รายการแบรนด์ร้านสะดวกซัก
  final RxList<Brand> brands = RxList<Brand>();
  final isBrandsLoading = false.obs;

  // Location variables
  final Rxn<Position> currentLocation = Rxn<Position>();
  final isLocationLoading = false.obs;

  Future<bool> _handleLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      Get.snackbar(
        'แจ้งเตือน',
        'กรุณาเปิดการใช้งานตำแหน่งที่ตั้ง',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        Get.snackbar(
          'แจ้งเตือน',
          'กรุณาอนุญาตการเข้าถึงตำแหน่งที่ตั้ง',
          snackPosition: SnackPosition.BOTTOM,
        );
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      Get.snackbar(
        'แจ้งเตือน',
        'กรุณาอนุญาตการเข้าถึงตำแหน่งที่ตั้งในการตั้งค่า',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    return true;
  }

  Future<void> getCurrentLocation() async {
    if (isDemoMode.value) {
      // Use demo location for screenshots (Bangkok city center)
      currentLocation.value = Position(
        latitude: 13.7563,
        longitude: 100.5018,
        timestamp: DateTime.now(),
        accuracy: 5.0,
        altitude: 0.0,
        altitudeAccuracy: 0.0,
        heading: 0.0,
        headingAccuracy: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
      );
      print('Demo location set: Bangkok city center');
      return;
    }

    isLocationLoading.value = true;

    try {
      final hasPermission = await _handleLocationPermission();
      if (!hasPermission) return;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      currentLocation.value = position;
      print('ตำแหน่งปัจจุบัน: ${position.latitude}, ${position.longitude}');
    } catch (e) {
      print('เกิดข้อผิดพลาดในการรับตำแหน่ง: $e');
      Get.snackbar(
        'แจ้งเตือน',
        'ไม่สามารถรับตำแหน่งที่ตั้งได้',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLocationLoading.value = false;
    }
  }

  // สถานะการโหลด
  var isLoading = false.obs;
  // ข้อความ error
  var errorMessage = ''.obs;
  // Facebook registration data (when user doesn't exist and needs to register)
  var facebookData = Rxn<Map<String, dynamic>>();

  // ฟังก์ชันล็อกอิน
  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.api}/auth/local'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'identifier': identifier, 'password': password}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Strapi v5: { jwt, user: { id, ... } } or { jwt, user: { data: { id, attributes: {...} } } }
        String? jwt;
        Map<String, dynamic>? userMap;
        if (data['jwt'] != null && data['user'] != null) {
          jwt = data['jwt'];
          // Strapi v5: user may be { data: { id, attributes: {...} } }
          if (data['user'] is Map && data['user']['data'] is Map) {
            final userData = data['user']['data'];
            userMap = {'id': userData['id'], ...?userData['attributes']};
          } else if (data['user'] is Map) {
            // fallback: user is already a flat map
            userMap = Map<String, dynamic>.from(data['user']);
          }
        }
        if (jwt != null && userMap != null) {
          final prefs = await SharedPreferences.getInstance();
          final phone = userMap['phone'] ?? userMap['p_no'] ?? '';
          await prefs.setString('token', jwt);
          await prefs.setInt('userId', userMap['id'] ?? 0);
          await prefs.setString('user', jsonEncode(userMap));
          await prefs.setString('phone', phone);
          await prefs.setString('p_no', userMap['p_no'] ?? phone);
          await prefs.setString('email', userMap['email'] ?? '');
          await prefs.setString('username', userMap['username'] ?? '');
          print(userMap);
          _user.value = userMap;
          token.value = jwt; // Update token observable
          // Orders will be fetched separately using fetchUserOrders()
          orders.clear();

          // Start order monitoring after successful login
          _startOrderMonitoring();

          // Navigate to main page
          Get.offAllNamed('/main-nav');
        }
        isLoading.value = false;
        return true;
      } else {
        final data = jsonDecode(response.body);
        errorMessage.value = data['error']?['message'] ?? 'เกิดข้อผิดพลาด';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      errorMessage.value = 'เกิดข้อผิดพลาดในการเชื่อมต่อ';
      isLoading.value = false;
      return false;
    }
  }

  // ฟังก์ชัน Facebook Login (ใช้ Strapi v5 built-in callback)
  // ถูกเรียกจาก FacebookLoginButton widget
  Future<bool> facebookLogin() async {
    try {
      // Delegate to loginWithFacebook() which uses the correct Strapi v5 callback
      await loginWithFacebook();
      // Return true if login was successful (token was set)
      return token.value.isNotEmpty;
    } catch (e) {
      debugPrint('Error in facebookLogin: $e');
      errorMessage.value = 'เกิดข้อผิดพลาด: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  // ฟังก์ชันส่ง OTP ไปยังหมายเลขโทรศัพท์
  Future<bool> sendOtpToPhone({required String phoneNumber}) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      // Validate phone number
      if (!OtpService.isValidPhoneNumber(phoneNumber)) {
        errorMessage.value =
            'หมายเลขโทรศัพท์ไม่ถูกต้อง\nเช่น 0812345678 หรือ +66812345678';
        isLoading.value = false;
        return false;
      }

      // Send OTP
      final success = await OtpService.sendOtp(phoneNumber: phoneNumber);

      if (success) {
        print('✓ OTP sent to $phoneNumber');
        isLoading.value = false;
        return true;
      } else {
        errorMessage.value =
            OtpService.lastError ?? 'ไม่สามารถส่ง OTP ได้ กรุณาลองใหม่';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      print('Error sending OTP: $e');
      errorMessage.value = 'เกิดข้อผิดพลาด: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  // ฟังก์ชันยืนยัน OTP และ login
  Future<bool> verifyOtpAndLogin({
    required String phoneNumber,
    required String otp,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      // Validate OTP format (should be 6 digits)
      if (otp.isEmpty || otp.length != 6 || !otp.contains(RegExp(r'^\d+$'))) {
        errorMessage.value = 'OTP ต้องเป็นตัวเลข 6 หลัก';
        isLoading.value = false;
        return false;
      }

      // Verify OTP
      final jwt = await OtpService.verifyOtp(
        phoneNumber: phoneNumber,
        otp: otp,
      );

      if (jwt != null) {
        // Get user info from backend
        try {
          final userResponse = await http
              .get(
                Uri.parse('${ApiConfig.api}/users/me'),
                headers: {
                  'Accept': 'application/json',
                  'Authorization': 'Bearer $jwt',
                },
              )
              .timeout(const Duration(seconds: 10));

          if (userResponse.statusCode == 200) {
            final userData = jsonDecode(userResponse.body);
            Map<String, dynamic> userMap = {};

            // Handle Strapi response format
            if (userData is Map<String, dynamic>) {
              if (userData['data'] is Map<String, dynamic>) {
                final data = userData['data'];
                userMap = {'id': data['id'], ...?data['attributes']};
              } else {
                userMap = userData;
              }
            }

            if (userMap.isNotEmpty) {
              // Save user data and token
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('token', jwt);
              await prefs.setInt('userId', userMap['id'] ?? 0);
              await prefs.setString('user', jsonEncode(userMap));
              await prefs.setString('phone', phoneNumber);
              await prefs.setString('p_no', phoneNumber);
              await prefs.setString('email', userMap['email'] ?? '');
              await prefs.setString('username', userMap['username'] ?? '');

              // Update controller state
              _user.value = userMap;
              token.value = jwt;
              orders.clear();

              // Start order monitoring
              _startOrderMonitoring();

              Get.snackbar(
                'สำเร็จ',
                'เข้าสู่ระบบด้วย OTP สำเร็จ',
                snackPosition: SnackPosition.TOP,
                backgroundColor: Colors.green.shade100,
                colorText: Colors.green.shade900,
                duration: const Duration(seconds: 2),
              );

              // Navigate to main page
              Get.offAllNamed('/main-nav');

              isLoading.value = false;
              return true;
            }
          }
        } catch (e) {
          print('Error getting user info: $e');
        }
      }

      errorMessage.value =
          OtpService.lastError ?? 'OTP ไม่ถูกต้องหรือหมดอายุ กรุณาลองใหม่';
      isLoading.value = false;
      return false;
    } catch (e) {
      print('Error verifying OTP: $e');
      errorMessage.value = 'เกิดข้อผิดพลาด: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  // ฟังก์ชันส่ง OTP ใหม่
  Future<bool> resendOtp({required String phoneNumber}) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final success = await OtpService.resendOtp(phoneNumber: phoneNumber);

      if (success) {
        print('✓ OTP resent to $phoneNumber');
        Get.snackbar(
          'สำเร็จ',
          'ส่ง OTP ใหม่แล้ว',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          duration: const Duration(seconds: 2),
        );
        isLoading.value = false;
        return true;
      } else {
        errorMessage.value =
            OtpService.lastError ?? 'ไม่สามารถส่ง OTP ได้ กรุณาลองใหม่';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      print('Error resending OTP: $e');
      errorMessage.value = 'เกิดข้อผิดพลาด: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  // ฟังก์ชันลงทะเบียน (Strapi)
  // ใช้งานจริง: ตรวจสอบ URL ให้ตรงกับ backend และเชื่อมต่อ API ได้
  Future<bool> register({
    required String username,
    required String email,
    required String password,
    required String phone,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.api}/auth/local/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              "username": username,
              "email": email,
              "password": password,
              "p_no": phone.toString(),
            }),
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              throw Exception(
                'การเชื่อมต่อหมดเวลา กรุณาตรวจสอบการเชื่อมต่ออินเทอร์เน็ต',
              );
            },
          );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        String? jwt;
        Map<String, dynamic>? userMap;
        if (data['jwt'] != null && data['user'] != null) {
          jwt = data['jwt'];
          if (data['user'] is Map && data['user']['data'] is Map) {
            final userData = data['user']['data'];
            userMap = {'id': userData['id'], ...?userData['attributes']};
          } else if (data['user'] is Map) {
            userMap = Map<String, dynamic>.from(data['user']);
          }
        }
        if (jwt != null && userMap != null) {
          final prefs = await SharedPreferences.getInstance();
          final phoneValue = userMap['p_no'] ?? userMap['phone'] ?? '';
          await prefs.setString('token', jwt);
          await prefs.setInt('userId', userMap['id'] ?? 0);
          await prefs.setString('user', jsonEncode(userMap));
          await prefs.setString('p_no', phoneValue);
          await prefs.setString('phone', phoneValue);
          await prefs.setString('email', userMap['email'] ?? '');
          await prefs.setString('username', userMap['username'] ?? '');
          _user.value = userMap;
          // ไม่เก็บ token หลังสมัครสมาชิก ให้ผู้ใช้ login ใหม่
          await prefs.remove('token');
          await prefs.remove('userId');
          await prefs.remove('user');
        }
        isLoading.value = false;
        Get.snackbar(
          'สำเร็จ',
          'สมัครสมาชิกสำเร็จ กรุณาเข้าสู่ระบบ',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          duration: const Duration(seconds: 3),
        );
        Get.offAllNamed(
          '/home',
          arguments: {
            'showSuccess': true,
            'message': 'สมัครสมาชิกสำเร็จ กรุณาเข้าสู่ระบบ',
            'email': email,
          },
        );
        return true;
      } else {
        final data = jsonDecode(response.body);
        final message =
            data['error']?['message'] ?? 'เกิดข้อผิดพลาดในการลงทะเบียน';
        errorMessage.value = message;
        isLoading.value = false;
        Get.snackbar(
          'ผิดพลาด',
          message,
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          duration: const Duration(seconds: 3),
        );
        return false;
      }
    } catch (e) {
      String errorMsg;
      if (e.toString().contains('การเชื่อมต่อหมดเวลา')) {
        errorMsg = 'การเชื่อมต่อหมดเวลา กรุณาตรวจสอบการเชื่อมต่ออินเทอร์เน็ต';
      } else if (e.toString().contains('SocketException')) {
        errorMsg =
            'ไม่สามารถเชื่อมต่อกับเซิร์ฟเวอร์ได้ กรุณาตรวจสอบการเชื่อมต่ออินเทอร์เน็ต';
      } else {
        errorMsg = 'เกิดข้อผิดพลาดในการเชื่อมต่อ';
      }
      errorMessage.value = errorMsg;
      isLoading.value = false;
      Get.snackbar(
        'ผิดพลาด',
        errorMsg,
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        duration: const Duration(seconds: 4),
      );
      return false;
    }
  }

  // Facebook Login: the Facebook SDK signs the user in, then the server
  // verifies the token with Facebook and returns our own session.
  Future<void> loginWithFacebook() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // DO NOT call logOut() before login — on iOS Limited Login,
      // clearing ASWebAuthenticationSession state can break the flow.

      // Facebook login — request email + public_profile
      // iOS SDK v17+: Always uses Limited Login (limited.facebook.com)
      // On Android: use webOnly to bypass key hash validation issues
      final LoginResult fbResult = await FacebookAuth.instance.login(
        permissions: ['email', 'public_profile'],
        loginBehavior: LoginBehavior.webOnly,
      );

      debugPrint('FB status: ${fbResult.status}');
      debugPrint('FB message: ${fbResult.message}');
      debugPrint('FB accessToken null: ${fbResult.accessToken == null}');

      if (fbResult.status == LoginStatus.cancelled) {
        debugPrint('Facebook login cancelled');
        isLoading.value = false;
        return;
      }

      if (fbResult.status != LoginStatus.success) {
        errorMessage.value =
            'Facebook login ล้มเหลว: ${fbResult.message ?? "ไม่ทราบสาเหตุ"}';
        Get.snackbar(
          'Error',
          errorMessage.value,
          duration: const Duration(seconds: 4),
        );
        isLoading.value = false;
        return;
      }

      // Get token — might be null on some iOS versions with Limited Login
      String fbAccessToken = fbResult.accessToken?.tokenString ?? '';

      // Fallback: try fetching token from SDK instance
      if (fbAccessToken.isEmpty) {
        debugPrint('Token from LoginResult is empty, trying SDK instance...');
        try {
          final currentToken = await FacebookAuth.instance.accessToken;
          fbAccessToken = currentToken?.tokenString ?? '';
        } catch (e) {
          debugPrint('Fallback token fetch failed: $e');
        }
      }

      if (fbAccessToken.isEmpty) {
        errorMessage.value = 'Facebook login ล้มเหลว: ไม่ได้รับ token';
        Get.snackbar('Error', errorMessage.value);
        isLoading.value = false;
        return;
      }

      // iOS Limited Login gives a signed ID token (eyJ...); everywhere else we
      // get a Graph access token. The server verifies either with Facebook.
      final isJwt = fbAccessToken.startsWith('eyJ');
      await _loginWithProviderToken(
        'facebook',
        isJwt ? {'id_token': fbAccessToken} : {'access_token': fbAccessToken},
      );
    } on PlatformException catch (e) {
      debugPrint('Facebook PlatformException: ${e.code} - ${e.message}');
      errorMessage.value = 'Facebook SDK error: ${e.message ?? e.code}';
      Get.snackbar(
        'Error',
        'Facebook login ล้มเหลว: ${e.message ?? e.code}',
        duration: const Duration(seconds: 4),
      );
      isLoading.value = false;
    } catch (e) {
      debugPrint('Facebook login exception: $e');
      errorMessage.value = 'เกิดข้อผิดพลาด: ${e.toString()}';
      Get.snackbar('Error', 'เกิดข้อผิดพลาด: ${e.toString()}');
      isLoading.value = false;
    }
  }

  // Google Login via OAuth 2.0 browser flow (ไม่ใช้ Firebase)
  // Flow:
  // 1. เปิด Google OAuth ใน browser ผ่าน flutter_web_auth_2
  // 2. ผู้ใช้ล็อกอิน → ได้ authorization code
  // 3. แลก code เป็น access_token + id_token
  // 4. ดึงข้อมูลผู้ใช้จาก Google → ส่งต่อไป Strapi
  Future<void> loginWithGoogle() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // Google OAuth 2.0 — ใช้ iOS Client ID (ใช้ได้ทั้ง iOS และ Android ผ่าน browser)
      const googleClientId =
          '52318658395-n5fdr4k6n201a37g0l21ncl93ttetv73.apps.googleusercontent.com';
      const callbackUrlScheme =
          'com.googleusercontent.apps.52318658395-n5fdr4k6n201a37g0l21ncl93ttetv73';
      const redirectUri = '$callbackUrlScheme:/oauthredirect';

      // PKCE: สร้าง code_verifier + code_challenge
      final random = Random.secure();
      final codeVerifier = base64Url
          .encode(List.generate(32, (_) => random.nextInt(256)))
          .replaceAll('=', '');
      final codeChallenge = base64Url
          .encode(sha256.convert(utf8.encode(codeVerifier)).bytes)
          .replaceAll('=', '');

      // สร้าง Google OAuth authorization URL
      final authUrl = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': googleClientId,
        'redirect_uri': redirectUri,
        'response_type': 'code',
        'scope': 'email profile openid',
        'code_challenge': codeChallenge,
        'code_challenge_method': 'S256',
        'prompt': 'select_account',
      });

      debugPrint('Google OAuth URL: $authUrl');

      // เปิด browser ให้ผู้ใช้ล็อกอิน
      final result = await FlutterWebAuth2.authenticate(
        url: authUrl.toString(),
        callbackUrlScheme: callbackUrlScheme,
      );

      // ดึง authorization code จาก callback URL
      final code = Uri.parse(result).queryParameters['code'];
      final error = Uri.parse(result).queryParameters['error'];

      if (error != null) {
        debugPrint('Google OAuth error: $error');
        if (error == 'access_denied') {
          isLoading.value = false;
          return; // ผู้ใช้กด cancel
        }
        errorMessage.value = 'Google login ล้มเหลว: $error';
        Get.snackbar('Error', 'Google login ล้มเหลว');
        isLoading.value = false;
        return;
      }

      if (code == null || code.isEmpty) {
        errorMessage.value =
            'Google login ล้มเหลว: ไม่ได้รับ authorization code';
        Get.snackbar('Error', 'Google login ล้มเหลว');
        isLoading.value = false;
        return;
      }

      debugPrint('Google auth code received (length: ${code.length})');

      // แลก authorization code เป็น tokens
      final tokenResponse = await http
          .post(
            Uri.parse('https://oauth2.googleapis.com/token'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'client_id': googleClientId,
              'code': code,
              'code_verifier': codeVerifier,
              'grant_type': 'authorization_code',
              'redirect_uri': redirectUri,
            },
          )
          .timeout(const Duration(seconds: 20));

      if (tokenResponse.statusCode != 200) {
        debugPrint('Google token exchange failed: ${tokenResponse.body}');
        errorMessage.value = 'Google login ล้มเหลว: ไม่สามารถแลกเปลี่ยน token';
        Get.snackbar('Error', 'Google login ล้มเหลว');
        isLoading.value = false;
        return;
      }

      final tokenData = jsonDecode(tokenResponse.body);
      final googleAccessToken = tokenData['access_token'] as String?;
      final googleIdToken = tokenData['id_token'] as String?;

      debugPrint('Google accessToken available: ${googleAccessToken != null}');
      debugPrint('Google idToken available: ${googleIdToken != null}');

      if (googleIdToken == null || googleIdToken.isEmpty) {
        errorMessage.value = 'Google login ล้มเหลว: ไม่ได้รับ ID token';
        Get.snackbar('Error', 'Google login ล้มเหลว');
        isLoading.value = false;
        return;
      }

      // The server checks the ID token's signature and audience with Google.
      await _loginWithProviderToken('google', {'idToken': googleIdToken});
    } on PlatformException catch (e) {
      debugPrint('Google OAuth PlatformException: ${e.code} - ${e.message}');
      // CANCELED = ผู้ใช้ปิด browser / กด back
      if (e.code == 'CANCELED') {
        debugPrint('Google sign-in cancelled by user');
        isLoading.value = false;
        return;
      }
      errorMessage.value = 'Google login ล้มเหลว: ${e.message ?? e.code}';
      Get.snackbar(
        'Error',
        errorMessage.value,
        duration: const Duration(seconds: 5),
      );
      isLoading.value = false;
    } catch (e) {
      debugPrint('Google login exception: $e');
      String userMsg = 'Google login ล้มเหลว';
      if (e.toString().contains('TimeoutException')) {
        userMsg = 'Google login หมดเวลา: กรุณาลองใหม่';
      } else if (e.toString().contains('SocketException')) {
        userMsg = 'Google login ล้มเหลว: ไม่มีอินเทอร์เน็ต';
      } else {
        userMsg = 'เกิดข้อผิดพลาด: ${e.toString()}';
      }
      errorMessage.value = userMsg;
      Get.snackbar('Error', userMsg, duration: const Duration(seconds: 5));
      isLoading.value = false;
    }
  }

  // Apple Login via Sign in with Apple + Strapi local auth
  Future<void> loginWithApple() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      debugPrint('=== APPLE V3: Starting ===');

      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      // Let the Apple sheet fully dismiss before proceeding
      await Future.delayed(const Duration(milliseconds: 600));

      debugPrint('=== APPLE V3: Got credential ===');

      final appleUserId = credential.userIdentifier ?? '';
      debugPrint('Apple userIdentifier: $appleUserId');
      debugPrint('Apple email from credential: ${credential.email}');
      debugPrint(
        'Apple identityToken null: ${credential.identityToken == null}',
      );

      final identityToken = credential.identityToken;
      if (identityToken == null || identityToken.isEmpty) {
        isLoading.value = false;
        Get.snackbar(
          'Error',
          'Apple login ล้มเหลว: ไม่ได้รับ identity token',
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          duration: const Duration(seconds: 5),
        );
        return;
      }

      // Apple gives the name only on the first sign-in, and outside the signed
      // token, so send it along. The server verifies the token with Apple.
      await _loginWithProviderToken('apple', {
        'identityToken': identityToken,
        'givenName': credential.givenName,
        'familyName': credential.familyName,
      });
    } on SignInWithAppleAuthorizationException catch (e) {
      debugPrint('Apple auth exception: ${e.code} - ${e.message}');
      isLoading.value = false;
      if (e.code == AuthorizationErrorCode.canceled) return;
      Get.snackbar(
        'Apple Error',
        '${e.code}: ${e.message}',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        duration: const Duration(seconds: 5),
      );
    } catch (e, stackTrace) {
      debugPrint('Apple login exception: $e');
      debugPrint('Apple stackTrace: $stackTrace');
      isLoading.value = false;
      Get.snackbar(
        'Apple Error',
        'Exception: ${e.toString()}',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        duration: const Duration(seconds: 8),
      );
    }
  }

  /// Sign in with a token from Google, Apple or Facebook.
  ///
  /// The token goes to the server, which verifies it with the provider and
  /// returns our own session. The app never builds passwords for social users.
  Future<void> _loginWithProviderToken(
    String provider,
    Map<String, dynamic> body,
  ) async {
    final label = provider[0].toUpperCase() + provider.substring(1);
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.api}/auth/$provider'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));

      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}

      final jwt = data['jwt'];
      final user = data['user'];
      if (response.statusCode != 200 || jwt is! String || user is! Map) {
        String message;
        if (response.statusCode == 403) {
          message = 'บัญชีนี้ถูกระงับการใช้งาน กรุณาติดต่อผู้ดูแลระบบ';
        } else if (response.statusCode == 503) {
          message = 'การเข้าสู่ระบบด้วย $label ยังไม่เปิดใช้งาน';
        } else if (response.statusCode == 401) {
          message = 'ยืนยันตัวตนกับ $label ไม่สำเร็จ กรุณาลองใหม่';
        } else {
          message = 'เข้าสู่ระบบด้วย $label ไม่สำเร็จ (${response.statusCode})';
        }
        debugPrint('$provider login failed: ${response.statusCode}');
        errorMessage.value = message;
        Get.snackbar(
          'Error',
          message,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          duration: const Duration(seconds: 5),
        );
        isLoading.value = false;
        return;
      }

      final userMap = Map<String, dynamic>.from(user);
      final phone = (userMap['phone'] ?? userMap['p_no'] ?? '').toString();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', jwt);
      await prefs.setInt('userId', userMap['id'] ?? 0);
      await prefs.setString('user', jsonEncode(userMap));
      await prefs.setString('phone', phone);
      await prefs.setString('p_no', phone);
      await prefs.setString('email', (userMap['email'] ?? '').toString());
      await prefs.setString('username', (userMap['username'] ?? '').toString());

      _user.value = userMap;
      token.value = jwt;
      orders.clear();
      _startOrderMonitoring();

      isLoading.value = false;
      await _navigateAfterSocialLogin(userMap);
    } catch (e) {
      debugPrint('$provider login exception: $e');
      final message = e is TimeoutException
          ? 'เซิร์ฟเวอร์ตอบช้าเกินไป กรุณาลองใหม่'
          : 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาลองใหม่';
      errorMessage.value = message;
      Get.snackbar(
        'Error',
        message,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        duration: const Duration(seconds: 5),
      );
      isLoading.value = false;
    }
  }

  // ตรวจสอบ token ว่ายังอยู่หรือไม่ (return true = login อยู่)
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() async {
    try {
      // Logout from Strapi
      await StrapiAuthService.logout();

      // Clear SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      await prefs.remove('user');
      await prefs.remove('userId');
      await prefs.remove('username');
      await prefs.remove('email');
      await prefs.remove('phone');
      await prefs.remove('p_no');
      await prefs.remove('strapi_jwt');

      // Clear all reactive variables
      _user.value = null;
      token.value = '';
      orders.clear();
      isLoading.value = false;
      errorMessage.value = '';
      isGuest.value = false;

      // Stop order monitoring
      _stopOrderMonitoring();

      print('User logged out successfully');

      // Navigate to home screen and clear navigation stack
      Get.offAllNamed('/home');
    } catch (e) {
      print('Error during logout: $e');
    }
  }

  /// Delete user account and all associated data from the server
  Future<bool> deleteAccount() async {
    try {
      isLoading.value = true;
      final prefs = await SharedPreferences.getInstance();
      final jwt = prefs.getString('token');
      final userId = prefs.getInt('userId');

      if (jwt == null || userId == null) {
        isLoading.value = false;
        return false;
      }

      // Call Strapi API to delete user
      final response = await http
          .delete(
            Uri.parse('${ApiConfig.api}/users/$userId'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $jwt',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 204) {
        // Clear all local data
        await prefs.clear();

        _user.value = null;
        token.value = '';
        orders.clear();
        isLoading.value = false;
        errorMessage.value = '';
        isGuest.value = false;
        _stopOrderMonitoring();

        Get.offAllNamed('/home');
        Get.snackbar(
          'สำเร็จ',
          'ลบบัญชีเรียบร้อยแล้ว',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
        );
        return true;
      } else {
        isLoading.value = false;
        Get.snackbar(
          'ผิดพลาด',
          'ไม่สามารถลบบัญชีได้ กรุณาลองใหม่',
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
        );
        return false;
      }
    } catch (e) {
      debugPrint('Error deleting account: $e');
      isLoading.value = false;
      Get.snackbar(
        'ผิดพลาด',
        'เกิดข้อผิดพลาด: ${e.toString()}',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
      );
      return false;
    }
  }

  // Timer for periodic updates (not used currently)

  Future<void> fetchOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        print('No token found');
        return;
      }

      isLoading.value = true;
      final phone = prefs.getString('phone');
      final response = await http.get(
        Uri.parse(
          '${ApiConfig.api}/orders?filters[customer_phone][\$eq]=$phone',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['order'] != null) {
          // This section is deprecated - orders are now fetched via fetchUserOrders()
          orders.clear();
        }
      } else {
        print('Error fetching orders: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching orders: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Periodic updates can be re-enabled by calling fetchUserOrders() on a timer if needed.

  @override
  void onClose() {
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();

    if (isDemoMode.value) {
      // Load demo data for screenshots
      loadDemoData();
    } else {
      // Load saved session (token + user data) and wait for it to complete
      _loadSavedToken().then((_) {
        // Fetch brands after token is loaded
        fetchBrands();
      });
    }

    getCurrentLocation(); // Get initial location

    // Initialize order monitoring service
    _initializeOrderMonitoring();
  }

  void _initializeOrderMonitoring() {
    try {
      // Initialize and start order monitoring service
      final orderMonitoring = Get.put(OrderMonitoringService());

      // Start monitoring when user is logged in
      if (user != null) {
        orderMonitoring.startMonitoring();
      }

      print('Order monitoring service initialized');
    } catch (e) {
      print('Error initializing order monitoring: $e');
    }
  }

  void _startOrderMonitoring() {
    try {
      final orderMonitoring = Get.find<OrderMonitoringService>();
      orderMonitoring.startMonitoring();
      print('Order monitoring started after login');
    } catch (e) {
      print('Error starting order monitoring: $e');
      // If service doesn't exist, create it
      try {
        final orderMonitoring = Get.put(OrderMonitoringService());
        orderMonitoring.startMonitoring();
        print('Order monitoring created and started');
      } catch (e2) {
        print('Error creating order monitoring service: $e2');
      }
    }
  }

  void _stopOrderMonitoring() {
    try {
      final orderMonitoring = Get.find<OrderMonitoringService>();
      orderMonitoring.stopMonitoring();
      print('Order monitoring stopped after logout');
    } catch (e) {
      print('Error stopping order monitoring: $e');
    }
  }

  @override
  void onReady() {
    super.onReady();
    ever(_user, (_) => fetchUserOrders());
  }

  Future<void> fetchUserOrders() async {
    try {
      if (isDemoMode.value) {
        // Use demo orders in demo mode
        _loadDemoOrders();
        return;
      }

      if (user == null) {
        orders.clear();
        return;
      }

      isLoading.value = true;
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final userId = prefs.getInt('userId');
      final username = prefs.getString('username');
      if (token == null || userId == null) {
        orders.clear();
        return;
      }

      print('Fetching orders for userId: $userId');
      print('Username: $username');
      print('User data: $user');
      print('Token length: ${token.length}');

      // Use Strapi API endpoint with proper filtering by phone (unique identifier)
      final phone = prefs.getString('phone');
      final apiUrl =
          '${ApiConfig.api}/orders?filters[customer_phone][\$eq]=$phone';
      print('API URL: $apiUrl');

      final orderResponse = await http.get(
        Uri.parse(apiUrl),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (orderResponse.statusCode == 200) {
        final data = jsonDecode(orderResponse.body);
        print('API Response: $data');
        print('Response type: ${data.runtimeType}');

        // Strapi v5 format: { data: [ { id, attributes: {...} }, ... ] }
        List<dynamic> orderList = [];
        if (data is Map && data['data'] is List) {
          orderList = data['data'];
          print('Strapi v5 format detected');
        }

        print('Order list length: ${orderList.length}');

        if (orderList.isNotEmpty) {
          try {
            List<order_model.Order> parsedOrders = [];
            for (int i = 0; i < orderList.length; i++) {
              try {
                print('Processing order $i: ${orderList[i]}');
                final order = order_model.Order.fromJson(orderList[i]);
                parsedOrders.add(order);
                print('Successfully parsed order $i with ID: ${order.id}');
              } catch (e) {
                print('Error parsing order $i: $e');
                print('Order data: ${orderList[i]}');
              }
            }

            orders.value = parsedOrders;
            print('Successfully processed ${orders.length} orders');
          } catch (e) {
            print('Error processing order list: $e');
            orders.clear();
          }
        } else {
          print('No orders found in response');
          orders.clear();
        }

        print('Final Orders count: ${orders.length}');
      } else {
        print('Error fetching orders: ${orderResponse.statusCode}');
        print('Error response: ${orderResponse.body}');
        orders.clear();
      }
    } catch (e) {
      print('Error fetching orders: $e');
      orders.clear();
    } finally {
      isLoading.value = false;
    }
  }

  // ฟังก์ชันดึงข้อมูลแบรนด์ทั้งหมด
  Future<void> fetchBrands() async {
    isBrandsLoading.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      print('Fetching brands from API...');
      print('Token available: ${token.isNotEmpty}');

      final response = await http.get(
        Uri.parse('${ApiConfig.api}/brands'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      print('Brand API Response Status: ${response.statusCode}');
      print('Brand API Response Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final jsonBody = jsonDecode(response.body);
        print('Parsed JSON Body: $jsonBody');

        // Strapi v5 format: { data: [ { id, attributes: {...} }, ... ] }
        final List data = (jsonBody is Map && jsonBody['data'] is List)
            ? jsonBody['data'] as List
            : [];

        print('Data list length: ${data.length}');

        if (data.isNotEmpty) {
          brands.value = data
              .map((e) {
                try {
                  return Brand.fromJson(e);
                } catch (parseError) {
                  print('Error parsing brand: $parseError, data: $e');
                  return null;
                }
              })
              .whereType<Brand>()
              .toList();
          print('Successfully loaded ${brands.length} brands');
        } else {
          print('No brand data found in response');
          brands.clear();
        }
      } else {
        print('Error fetching brands: ${response.statusCode}');
        print('Error response: ${response.body}');
        brands.clear();
      }
    } catch (e) {
      print('Exception fetching brands: $e');
      print('Stack trace: ${StackTrace.current}');
      brands.clear();
    } finally {
      isBrandsLoading.value = false;
    }
  }

  // Demo data methods for screenshots
  void loadDemoData() {
    if (!isDemoMode.value) return;

    // Load demo user data
    _user.value = {
      'id': 1,
      'username': 'อนันตชัย',
      'email': 'anant@example.com',
      'phone': '081-234-5678',
      'image': null,
    };

    // Load demo orders
    _loadDemoOrders();

    // Load demo brands
    _loadDemoBrands();

    print('Demo data loaded for screenshots');
  }

  void _loadDemoOrders() {
    final now = DateTime.now();
    orders.value = [
      // Active order being picked up
      order_model.Order(
        id: 1001,
        customerName: 'อนันตชัย',
        customerPhone: '081-234-5678',
        customerLat: 13.7563,
        customerLng: 100.5018,
        storeLat: 13.7540,
        storeLng: 100.5000,
        orderDetails: 'ซักแห้ง 16 KG, ผงซักฟอก, น้ำยาปรับผ้านุ่ม',
        riderName: 'คนขับโมโต',
        orderStatus: 'pending',
        totalAmount: 180,
        publishedAt: now.subtract(Duration(hours: 2)),
        createdAt: now.subtract(Duration(hours: 2)),
        updatedAt: now.subtract(Duration(minutes: 15)),
      ),

      // Order in progress
      order_model.Order(
        id: 1002,
        customerName: 'อนันตชัย',
        customerPhone: '081-234-5678',
        customerLat: 13.7563,
        customerLng: 100.5018,
        storeLat: 13.7540,
        storeLng: 100.5000,
        orderDetails: 'ซักธรรมดา 12 KG, ผงซักฟอก',
        riderName: 'พนักงานร้าน',
        orderStatus: 'processing',
        totalAmount: 120,
        publishedAt: now.subtract(Duration(hours: 6)),
        createdAt: now.subtract(Duration(hours: 6)),
        updatedAt: now.subtract(Duration(hours: 1)),
      ),

      // Ready for pickup order
      order_model.Order(
        id: 1003,
        customerName: 'อนันตชัย',
        customerPhone: '081-234-5678',
        customerLat: 13.7563,
        customerLng: 100.5018,
        storeLat: 13.7540,
        storeLng: 100.5000,
        orderDetails: 'ซักแห้ง 14 KG, ผงซักฟอก, อบแห้ง',
        riderName: 'คนขับรถยนต์',
        orderStatus: 'confirmed',
        totalAmount: 220,
        publishedAt: now.subtract(Duration(hours: 8)),
        createdAt: now.subtract(Duration(hours: 8)),
        updatedAt: now.subtract(Duration(minutes: 30)),
      ),

      // Completed order
      order_model.Order(
        id: 1004,
        customerName: 'อนันตชัย',
        customerPhone: '081-234-5678',
        customerLat: 13.7563,
        customerLng: 100.5018,
        storeLat: 13.7540,
        storeLng: 100.5000,
        orderDetails: 'ซักแห้ง 20 KG, ผงซักฟอก, น้ำยาปรับผ้านุ่ม, อบแห้ง',
        riderName: 'คนขับรถยนต์',
        orderStatus: 'completed',
        totalAmount: 280,
        publishedAt: now.subtract(Duration(days: 2)),
        createdAt: now.subtract(Duration(days: 2)),
        updatedAt: now.subtract(Duration(days: 1)),
      ),

      // Another completed order
      order_model.Order(
        id: 1005,
        customerName: 'อนันตชัย',
        customerPhone: '081-234-5678',
        customerLat: 13.7563,
        customerLng: 100.5018,
        storeLat: 13.7540,
        storeLng: 100.5000,
        orderDetails: 'ซักธรรมดา 10 KG, ผงซักฟอก',
        riderName: 'พนักงานร้าน',
        orderStatus: 'completed',
        totalAmount: 100,
        publishedAt: now.subtract(Duration(days: 5)),
        createdAt: now.subtract(Duration(days: 5)),
        updatedAt: now.subtract(Duration(days: 4)),
      ),
    ];
  }

  void _loadDemoBrands() {
    brands.value = [
      Brand(
        id: 1,
        brandName: 'เซเว่น อีเลฟเว่น',
        publishedAt: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        store: 1,
        brandImg: [
          BrandImg(
            id: 1,
            name: '7eleven_logo.png',
            alternativeText: '7-Eleven Logo',
            caption: '',
            width: 200,
            height: 200,
            formats: null,
            hash: 'seven_logo_hash',
            ext: '.png',
            mime: 'image/png',
            size: 15.5,
            url: '/uploads/7eleven_logo.png',
            previewUrl: null,
            provider: 'local',
            providerMetadata: null,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ],
        stores: [
          BrandStore(
            id: 1,
            storeName: '7-Eleven สาขา 1',
            lat: 15.0873658,
            lng: 104.3428373,
            publishedAt: DateTime.now(),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            brand: 1,
            cupon: null,
          ),
        ],
      ),
      Brand(
        id: 2,
        brandName: 'แฟมิลี่มาร์ท',
        publishedAt: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        store: 2,
        brandImg: [
          BrandImg(
            id: 2,
            name: 'familymart_logo.png',
            alternativeText: 'FamilyMart Logo',
            caption: '',
            width: 200,
            height: 200,
            formats: null,
            hash: 'family_logo_hash',
            ext: '.png',
            mime: 'image/png',
            size: 12.3,
            url: '/uploads/familymart_logo.png',
            previewUrl: null,
            provider: 'local',
            providerMetadata: null,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ],
        stores: [
          BrandStore(
            id: 2,
            storeName: 'FamilyMart สาขา 1',
            lat: 15.1123701,
            lng: 104.3472759,
            publishedAt: DateTime.now(),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            brand: 2,
            cupon: null,
          ),
        ],
      ),
      Brand(
        id: 3,
        brandName: 'ร้านสะดวกซัก',
        publishedAt: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        store: 3,
        brandImg: [
          BrandImg(
            id: 3,
            name: 'laundry_logo.png',
            alternativeText: 'Laundry Logo',
            caption: '',
            width: 200,
            height: 200,
            formats: null,
            hash: 'laundry_logo_hash',
            ext: '.png',
            mime: 'image/png',
            size: 18.7,
            url: '/uploads/laundry_logo.png',
            previewUrl: null,
            provider: 'local',
            providerMetadata: null,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ],
        stores: [
          BrandStore(
            id: 3,
            storeName: 'Laundry Bar สาขา 1',
            lat: 15.1194873,
            lng: 104.3265846,
            publishedAt: DateTime.now(),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            brand: 3,
            cupon: null,
          ),
        ],
      ),
      Brand(
        id: 4,
        brandName: 'คลีนโปร',
        publishedAt: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        store: 4,
        brandImg: [
          BrandImg(
            id: 4,
            name: 'cleanpro_logo.png',
            alternativeText: 'Clean Pro Logo',
            caption: '',
            width: 200,
            height: 200,
            formats: null,
            hash: 'cleanpro_logo_hash',
            ext: '.png',
            mime: 'image/png',
            size: 14.2,
            url: '/uploads/cleanpro_logo.png',
            previewUrl: null,
            provider: 'local',
            providerMetadata: null,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ],
        stores: [
          BrandStore(
            id: 4,
            storeName: 'Clean Pro สาขา 1',
            lat: 15.1160475,
            lng: 104.336581,
            publishedAt: DateTime.now(),
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            brand: 4,
            cupon: null,
          ),
        ],
      ),
    ];
  }
}

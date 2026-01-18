import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:send/services/google_sign_in_service.dart';
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import '../../order/models/order_model.dart' as order_model;
import '../../store/models/store_model.dart';
import '../../../services/order_monitoring_service.dart';

class HomeController extends GetxController {
  // ฟังก์ชัน Google Login (OAuth 2.0 via flutter_web_auth_2)
  Future<bool> loginWithGoogle() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      const callbackUrlScheme = 'sendapp://auth/callback';
      const strapiUrl = 'http://72.60.107.67';
      const authUrl = '$strapiUrl/api/connect/google';

      // เปิด browser และดำเนินการ OAuth flow
      final result = await FlutterWebAuth2.authenticate(
        url: authUrl,
        callbackUrlScheme: callbackUrlScheme,
      );

      // ดึง access_token จากผลลัพธ์ (format: sendapp://auth/callback#access_token=JWT)
      final uri = Uri.parse(result);
      final fragmentParams = uri.fragment.isNotEmpty
          ? Uri.splitQueryString(uri.fragment)
          : <String, String>{};
      final accessToken =
          fragmentParams['access_token'] ??
          uri.queryParameters['access_token'] ??
          fragmentParams['jwt'] ??
          uri.queryParameters['jwt'];

      if (accessToken == null || accessToken.isEmpty) {
        errorMessage.value = 'ไม่สามารถรับ token จาก Google';
        isLoading.value = false;
        return false;
      }

      // ดึงข้อมูล user ปัจจุบันจาก Strapi
      final meResponse = await http.get(
        Uri.parse('$strapiUrl/api/users/me'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      if (meResponse.statusCode != 200) {
        errorMessage.value = 'ไม่สามารถดึงข้อมูลผู้ใช้';
        isLoading.value = false;
        Get.snackbar(
          'ผิดพลาด',
          errorMessage.value,
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
        return false;
      }

      final userData = jsonDecode(meResponse.body);
      Map<String, dynamic> userMap = {};

      // จัดการผลลัพธ์ที่เป็น Strapi v5 format หรือ flat map
      if (userData is Map<String, dynamic>) {
        if (userData['data'] is Map<String, dynamic>) {
          final data = userData['data'];
          userMap = {'id': data['id'], ...?data['attributes']};
        } else {
          userMap = userData;
        }
      }

      if (userMap.isEmpty) {
        errorMessage.value = 'ข้อมูลผู้ใช้ว่างเปล่า';
        isLoading.value = false;
        return false;
      }

      final prefs = await SharedPreferences.getInstance();
      final phone = userMap['phone'] ?? userMap['p_no'] ?? '';
      await prefs.setString('token', accessToken);
      await prefs.setInt('userId', userMap['id'] ?? 0);
      await prefs.setString('user', jsonEncode(userMap));
      await prefs.setString('phone', phone);
      await prefs.setString('p_no', userMap['p_no'] ?? phone);
      await prefs.setString('email', userMap['email'] ?? '');
      await prefs.setString('username', userMap['username'] ?? '');

      print('Google login successful: ${userMap['username']}');
      _user.value = userMap;
      token.value = accessToken;
      orders.clear();
      _startOrderMonitoring();
      Get.offAllNamed('/main-nav');

      isLoading.value = false;
      return true;
    } catch (e) {
      print('Google login error: $e');
      errorMessage.value = 'เกิดข้อผิดพลาด: ${e.toString()}';
      Get.snackbar(
        'ผิดพลาด',
        errorMessage.value,
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade900,
      );
      isLoading.value = false;
      return false;
    }
  }

  // ฟังก์ชัน Google Login โดยตรง (ไม่ใช้ Strapi)
  Future<bool> loginWithGoogleDirect() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final account = await GoogleSignInService.signIn();

      if (account != null) {
        final auth = await account.authentication;
        final idToken = auth.idToken ?? '';
        final accessToken = auth.accessToken ?? '';

        if (idToken.isEmpty) {
          errorMessage.value = 'ไม่สามารถรับ token จาก Google';
          isLoading.value = false;
          Get.snackbar(
            'ผิดพลาด',
            errorMessage.value,
            backgroundColor: Colors.red.shade50,
            colorText: Colors.red.shade900,
          );
          return false;
        }

        // สร้าง user map จาก Google Account
        final userMap = {
          'id': account.id,
          'email': account.email,
          'username': account.displayName ?? account.email.split('@')[0],
          'phone': '',
          'p_no': '',
          'provider': 'google',
        };

        // เก็บข้อมูลใน SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', idToken);
        await prefs.setString('user', jsonEncode(userMap));
        await prefs.setString('email', account.email);
        await prefs.setString('username', userMap['username'] ?? '');
        await prefs.setString('provider', 'google');

        // อัปเดต controller state
        _user.value = userMap;
        token.value = idToken;
        orders.clear();

        print('✓ Google Direct Login Success');
        print('User: ${account.email}');

        Get.snackbar(
          'สำเร็จ',
          'เข้าสู่ระบบด้วย Google สำเร็จ',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          duration: Duration(seconds: 2),
        );

        // เริ่ม order monitoring
        _startOrderMonitoring();

        // นำทางไปยังหน้าหลัก
        Get.offAllNamed('/main-nav');

        isLoading.value = false;
        return true;
      } else {
        errorMessage.value = 'ยกเลิกการเข้าสู่ระบบ';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      print('Google login error: $e');
      errorMessage.value = 'เกิดข้อผิดพลาด: ${e.toString()}';
      Get.snackbar(
        'ผิดพลาด',
        errorMessage.value,
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade900,
      );
      isLoading.value = false;
      return false;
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
        Uri.parse('http://72.60.107.67/api/users/me/password'),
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
        Uri.parse('http://72.60.107.67/api/users/$userId'),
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
        Uri.parse('http://72.60.107.67/api/users/me'),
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
  Future<void> cancelOrder(int orderId) async {
    if (isDemoMode.value) {
      // Demo mode: อัปเดตสถานะใน mock data
      final idx = orders.indexWhere((o) => o.id == orderId);
      if (idx != -1) {
        orders[idx].orderStatus = 'cancel';
        orders.refresh();
      }
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('ไม่พบ token');
    final url = 'http://72.60.107.67/api/orders/$orderId';
    final body = jsonEncode({'order_status': 'cancel'});
    final response = await http.put(
      Uri.parse(url),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: body,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('API error: ${response.statusCode} ${response.body}');
    }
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

  // ฟังก์ชันล็อกอิน
  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final response = await http.post(
        Uri.parse('http://72.60.107.67/api/auth/local'),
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

  // ฟังก์ชันลงทะเบียน
  Future<bool> register({
    required String username,
    required String email,
    required String password,
    required String phone,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      print(
        jsonEncode({
          "username": username,
          "email": email,
          "password": password,
          "p_no": phone,
        }),
      );
      final response = await http
          .post(
            Uri.parse('http://72.60.107.67/api/auth/local/register'),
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

      print('Registration response status: ${response.statusCode}');
      print('Registration response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        // Parse user data - handle Strapi v5 format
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
          final phoneValue = userMap['p_no'] ?? userMap['phone'] ?? '';
          await prefs.setString('token', jwt);
          await prefs.setInt('userId', userMap['id'] ?? 0);
          await prefs.setString('user', jsonEncode(userMap));
          await prefs.setString('p_no', phoneValue);
          await prefs.setString('phone', phoneValue);
          await prefs.setString('email', userMap['email'] ?? '');
          await prefs.setString('username', userMap['username'] ?? '');
          print(userMap);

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

        // ไปที่หน้า login พร้อมส่งข้อมูลสถานะ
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
        print('Registration error: $message');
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
      print('Registration error: $e');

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

  // ตรวจสอบ token ว่ายังอยู่หรือไม่ (return true = login อยู่)
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() async {
    try {
      // ถ้าเข้าสู่ระบบด้วย Google ให้ sign out จาก Google ด้วย
      final provider = (await SharedPreferences.getInstance()).getString(
        'provider',
      );
      if (provider == 'google') {
        await GoogleSignInService.signOut();
      }

      // Clear SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      await prefs.remove('user');
      await prefs.remove('userId');
      await prefs.remove('username');
      await prefs.remove('email');
      await prefs.remove('phone');
      await prefs.remove('p_no');
      await prefs.remove('provider');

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

  // Timer for periodic updates (not used currently)

  Future<void> fetchOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final username = prefs.getString('username');

      if (token == null) {
        print('No token found');
        return;
      }

      isLoading.value = true;
      final response = await http.get(
        Uri.parse(
          'http://72.60.107.67/api/orders?filters[customer_name][eq]=$username',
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

      // Use Strapi API endpoint with proper filtering
      final apiUrl =
          'http://72.60.107.67/api/orders?filters[customer_name][eq]=$username';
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
        Uri.parse('http://72.60.107.67/api/brands'),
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

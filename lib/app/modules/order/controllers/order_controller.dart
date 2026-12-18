import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:send/app/modules/store/models/store_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_model.dart' as order_model;
import 'package:send/app/config/api_config.dart';

class OrderController extends GetxController {
  final RxList<order_model.Order> orders = <order_model.Order>[].obs;
  final RxBool isLoading = false.obs;
  final Rxn<Store> selectedStore = Rxn<Store>();
  // เก็บออเดอร์ที่เพิ่งสร้างล่าสุด (id, documentId, total) ไว้ให้หน้าชำระเงินใช้
  final Rxn<Map<String, dynamic>> lastCreatedOrder = Rxn<Map<String, dynamic>>();
  final _baseUrl = '${ApiConfig.api}';

  String _maskToken(String? token, {int visible = 6}) {
    if (token == null) return '(null)';
    if (token.isEmpty) return '(empty)';
    if (token.length <= visible) return token;
    return token;
  }

  // Service area configuration
  static const double _serviceAreaCenterLat = 15.1198908;
  static const double _serviceAreaCenterLng = 104.3192641;
  static const double _serviceAreaRadiusKm = 15.0;

  /// Calculate distance between two coordinates using Haversine formula
  double _calculateDistance(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const double earthRadiusKm = 6371.0;

    double lat1Rad = lat1 * (pi / 180);
    double lat2Rad = lat2 * (pi / 180);
    double deltaLatRad = (lat2 - lat1) * (pi / 180);
    double deltaLngRad = (lng2 - lng1) * (pi / 180);

    double a =
        sin(deltaLatRad / 2) * sin(deltaLatRad / 2) +
        cos(lat1Rad) *
            cos(lat2Rad) *
            sin(deltaLngRad / 2) *
            sin(deltaLngRad / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadiusKm * c;
  }

  /// Check if customer location is within service area
  bool _isWithinServiceArea(double customerLat, double customerLng) {
    double distance = _calculateDistance(
      _serviceAreaCenterLat,
      _serviceAreaCenterLng,
      customerLat,
      customerLng,
    );

    print('Distance from service center: ${distance.toStringAsFixed(2)} km');
    return distance <= _serviceAreaRadiusKm;
  }

  /// Get service area information
  Map<String, dynamic> getServiceAreaInfo() {
    return {
      'centerLat': _serviceAreaCenterLat,
      'centerLng': _serviceAreaCenterLng,
      'radiusKm': _serviceAreaRadiusKm,
      'description': 'พื้นที่ให้บริการในรัศมี $_serviceAreaRadiusKm กิโลเมตร',
    };
  }

  /// Validate if a location is within service area and show appropriate message
  bool validateServiceArea(double lat, double lng, {bool showMessage = true}) {
    bool isWithin = _isWithinServiceArea(lat, lng);

    if (!isWithin && showMessage) {
      double distance = _calculateDistance(
        _serviceAreaCenterLat,
        _serviceAreaCenterLng,
        lat,
        lng,
      );

      Get.snackbar(
        'นอกพื้นที่บริการ',
        'ตำแหน่งนี้อยู่ห่างจากพื้นที่บริการ ${distance.toStringAsFixed(1)} กม.\nเราให้บริการเฉพาะในรัศมี $_serviceAreaRadiusKm กม. เท่านั้น',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.orange.shade100,
        colorText: Colors.orange.shade900,
        duration: const Duration(seconds: 4),
      );
    }

    return isWithin;
  }

  Future<Store?> fetchStore(int storeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) return null;

      if (kDebugMode) {
        print('[fetchStore] Using token: ${_maskToken(token)}');
      }

      final response = await http.get(
        Uri.parse(
          '$_baseUrl/stores/$storeId?populate[brand][populate]=brand_img&populate=machines',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final storeData = data['data'] ?? data;
        selectedStore.value = Store.fromJson(storeData);
        return selectedStore.value;
      }
      return null;
    } catch (e) {
      print('Error fetching store: $e');
      return null;
    }
  }

  Future<bool> createOrder({
    required int storeId,
    required double total,
    required String customerPhone,
    required double customerLat,
    required double customerLng,
    required String details,
    required String orderBy,
    required double storeLat,
    required double storeLng,
    String note = '',
  }) async {
    try {
      isLoading.value = true;

      // Check if customer location is within service area
      if (!_isWithinServiceArea(customerLat, customerLng)) {
        double distance = _calculateDistance(
          _serviceAreaCenterLat,
          _serviceAreaCenterLng,
          customerLat,
          customerLng,
        );

        Get.snackbar(
          'นอกพื้นที่บริการ',
          'ขออภัย ที่อยู่ของท่านอยู่ห่างจากพื้นที่บริการ ${distance.toStringAsFixed(1)} กม.\nเราให้บริการเฉพาะในรัศมี $_serviceAreaRadiusKm กม. เท่านั้น',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.orange.shade100,
          colorText: Colors.orange.shade900,
          duration: const Duration(seconds: 4),
        );
        return false;
      }

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final userId = prefs.getInt('userId');

      if (token == null || userId == null) {
        Get.snackbar(
          'แจ้งเตือน',
          'กรุณาเข้าสู่ระบบก่อนทำรายการ',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
        );
        return false;
      }

      // Strapi v3 JSON format for POST requests with correct field names
      final orderPayload = {
        'total_amount': total.toInt(),
        'order_status': 'pending',
        'rider_name': null,
        'customer_name': orderBy.isNotEmpty ? orderBy : 'Unknown User',
        'customer_phone': customerPhone.isNotEmpty ? customerPhone : 'N/A',
        'customer_lat': customerLat,
        'customer_lng': customerLng,
        'order_detail': details.isNotEmpty ? details : 'ไม่มีรายละเอียด',
        'store_lat': storeLat,
        'store_lng': storeLng,
        'store': storeId,
        'users_permissions_user': userId,
        'note': note,
      };

      print('Creating order with payload: ${jsonEncode(orderPayload)}');
      print('API URL: $_baseUrl/api/orders');
      if (kDebugMode) {
        print('User ID: $userId, Token: ${_maskToken(token)}');
      }

      // Validate required fields
      if (orderBy.isEmpty) {
        print('Warning: orderBy is empty');
      }
      if (customerPhone.isEmpty) {
        print('Warning: customerPhone is empty');
      }
      if (details.isEmpty) {
        print('Warning: details is empty');
      }

      // Additional validation
      print('Validation check:');
      print('- storeId: $storeId');
      print('- total: $total');
      print('- orderBy: "$orderBy"');
      print('- customerPhone: "$customerPhone"');
      print('- customerLat: $customerLat');
      print('- customerLng: $customerLng');
      print('- storeLat: $storeLat');
      print('- storeLng: $storeLng');
      print('- details length: ${details.length}');
      print('- userId: $userId');

      // Try different body formats for Strapi compatibility
      final requestBody = jsonEncode({
        'data': orderPayload,
      }); // Strapi v4/v5 expects {"data": {...}}
      print('Request body: $requestBody');

      final response = await http.post(
        Uri.parse('$_baseUrl/orders'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: requestBody,
      );

      print('Create order response status: ${response.statusCode}');
      print('Create order response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Parse successful response to verify data was saved correctly
        try {
          final responseData = jsonDecode(response.body);
          print('Order created successfully with ID: ${responseData['id']}');

          // Strapi v5 ห่อผลลัพธ์ไว้ใน data — เก็บ id/documentId ไว้ให้หน้าชำระเงิน
          final orderData = responseData['data'] ?? responseData;
          lastCreatedOrder.value = {
            'id': orderData['id'],
            'documentId': orderData['documentId'],
            'total': total,
          };

          // Verify that the data is not null
          final createdOrder = responseData;
          if (createdOrder['customer_name'] == null) {
            print('WARNING: customer_name is null in response');
          }
          if (createdOrder['customer_phone'] == null) {
            print('WARNING: customer_phone is null in response');
          }
          if (createdOrder['order_details'] == null) {
            print('WARNING: order_details is null in response');
          }
        } catch (e) {
          print('Error parsing success response: $e');
        }

        Get.snackbar(
          'สำเร็จ',
          'สร้างรายการซักผ้าเรียบร้อยแล้ว',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          duration: const Duration(seconds: 2),
        );
        return true;
      } else {
        String message = 'ไม่สามารถสร้างรายการซักผ้าได้';
        try {
          final data = jsonDecode(response.body);
          print('Error response data: $data');
          message = data['error']?['message'] ?? data['message'] ?? message;
        } catch (_) {
          print('Failed to parse error response');
        }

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
      print('Error creating order: $e');
      Get.snackbar(
        'ผิดพลาด',
        'เกิดข้อผิดพลาด: $e',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        duration: const Duration(seconds: 3),
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchUserOrders() async {
    try {
      isLoading.value = true;
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final userId = prefs.getInt('userId');
      final phone = prefs.getString('phone');

      if (token == null || userId == null || phone == null) return;

      final response = await http.get(
        Uri.parse(
          '$_baseUrl/orders?filters[customer_phone][\$eq]=$phone&sort=createdAt:desc',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> orderList = data['data'] ?? [];
        orders.value = orderList
            .map((order) => order_model.Order.fromJson(order))
            .toList();
      }
    } catch (e) {
      print('Error fetching orders: $e');
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments != null) {
      final storeId = int.tryParse(Get.arguments.toString());
      if (storeId != null) {
        fetchStore(storeId);
      }
    }
  }
}

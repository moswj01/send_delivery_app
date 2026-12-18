import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../modules/order/models/order_model.dart' as order_model;
import 'package:send/app/config/api_config.dart';

class OrderMonitoringService extends GetxController {
  static OrderMonitoringService? get instance {
    try {
      return Get.find<OrderMonitoringService>();
    } catch (e) {
      return null;
    }
  }

  // Local notifications plugin
  FlutterLocalNotificationsPlugin? _localNotifications;

  // Timer for polling
  Timer? _pollingTimer;

  // Store last known orders state
  final RxList<order_model.Order> _lastKnownOrders = <order_model.Order>[].obs;
  final RxBool isMonitoring = false.obs;
  final RxInt _notificationId = 1.obs;

  final String _baseUrl = '${ApiConfig.api}';

  @override
  void onInit() {
    super.onInit();
    // Initialize notifications asynchronously without blocking onInit
    Future.microtask(() async {
      try {
        await _initializeNotifications();
      } catch (e) {
        print('Error initializing notifications: $e');
      }
    });
  }

  @override
  void onClose() {
    stopMonitoring();
    super.onClose();
  }

  Future<void> _initializeNotifications() async {
    try {
      _localNotifications = FlutterLocalNotificationsPlugin();

      // Android settings
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS settings
      const DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          );

      const InitializationSettings initializationSettings =
          InitializationSettings(
            android: initializationSettingsAndroid,
            iOS: initializationSettingsIOS,
          );

      await _localNotifications?.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Create notification channel for Android only
      if (GetPlatform.isAndroid) {
        await _createNotificationChannel();
      }

      print('Local notifications initialized successfully');
    } catch (e) {
      print('Error initializing notifications: $e');
    }
  }

  Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'order_updates',
      'Order Updates',
      description: 'Notifications for order status updates',
      importance: Importance.high,
      playSound: true,
    );

    await _localNotifications
        ?.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  void _onNotificationTapped(NotificationResponse response) {
    try {
      if (response.payload != null) {
        final Map<String, dynamic> data = jsonDecode(response.payload!);
        final orderId = data['order_id'];

        // Navigate to orders page or specific order
        Get.toNamed('/main-nav', arguments: {'tab': 1}); // Tab 1 = Orders

        // Show snackbar with order info
        Get.snackbar(
          'Order #$orderId',
          'Status: ${data['status']}',
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 3),
        );
      }
    } catch (e) {
      print('Error handling notification tap: $e');
    }
  }

  void startMonitoring() {
    if (isMonitoring.value) return;

    isMonitoring.value = true;
    _fetchInitialOrders();

    // Poll every 30 seconds for order updates
    _pollingTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _checkForOrderUpdates();
    });

    print('Order monitoring started (polling every 30 seconds)');
  }

  void stopMonitoring() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    isMonitoring.value = false;
    print('Order monitoring stopped');
  }

  Future<void> _fetchInitialOrders() async {
    try {
      final orders = await _fetchUserOrders();
      if (orders != null) {
        _lastKnownOrders.assignAll(orders);
        print('Initial orders loaded: ${orders.length}');
      }
    } catch (e) {
      print('Error fetching initial orders: $e');
    }
  }

  Future<void> _checkForOrderUpdates() async {
    try {
      final currentOrders = await _fetchUserOrders();
      if (currentOrders == null) return;

      // Compare with last known orders
      for (final currentOrder in currentOrders) {
        final lastKnownOrder = _lastKnownOrders.firstWhereOrNull(
          (order) => order.id == currentOrder.id,
        );

        if (lastKnownOrder == null) {
          // New order created
          await _handleNewOrder(currentOrder);
        } else if (lastKnownOrder.orderStatus != currentOrder.orderStatus) {
          // Order status changed
          await _handleOrderStatusChange(lastKnownOrder, currentOrder);
        }
      }

      // Update last known orders
      _lastKnownOrders.assignAll(currentOrders);
    } catch (e) {
      print('Error checking for order updates: $e');
    }
  }

  Future<List<order_model.Order>?> _fetchUserOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final phone = prefs.getString('phone');

      if (token == null || phone == null) return null;

      final response = await http.get(
        Uri.parse('$_baseUrl/orders?filters[customer_phone][\$eq]=$phone'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Strapi v5 format: { data: [ { id, attributes: {...} }, ... ] }
        List<dynamic> orderList = [];
        if (data is Map && data['data'] is List) {
          orderList = data['data'];
        } else if (data is Map &&
            data.containsKey('orders') &&
            data['orders'] is List) {
          orderList = data['orders'];
        }

        return orderList
            .map((orderData) => order_model.Order.fromJson(orderData))
            .toList();
      }
      return null;
    } catch (e) {
      print('Error fetching user orders: $e');
      return null;
    }
  }

  Future<void> _handleNewOrder(order_model.Order order) async {
    print('New order detected: ${order.id}');

    await _showOrderNotification(
      orderId: order.id.toString(),
      status: order.orderStatus,
      title: '🆕 รายการใหม่',
      body: 'คุณมีรายการซักผ้าใหม่ #${order.id}',
      isNewOrder: true,
    );
  }

  Future<void> _handleOrderStatusChange(
    order_model.Order oldOrder,
    order_model.Order newOrder,
  ) async {
    print(
      'Order status changed: ${oldOrder.id} from ${oldOrder.orderStatus} to ${newOrder.orderStatus}',
    );

    final statusInfo = _getStatusInfo(newOrder.orderStatus);

    await _showOrderNotification(
      orderId: newOrder.id.toString(),
      status: newOrder.orderStatus,
      title: '${statusInfo['emoji']} ${statusInfo['title']}',
      body: 'รายการ #${newOrder.id}: ${statusInfo['message']}',
      isNewOrder: false,
    );

    // Show in-app notification as well
    Get.snackbar(
      '${statusInfo['emoji']} ${statusInfo['title']}',
      'รายการ #${newOrder.id}: ${statusInfo['message']}',
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 4),
      backgroundColor: statusInfo['color'],
      colorText: Colors.white,
      margin: const EdgeInsets.all(8),
    );
  }

  Map<String, dynamic> _getStatusInfo(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return {
          'emoji': '⏳',
          'title': 'รอดำเนินการ',
          'message': 'รายการของคุณรอดำเนินการ',
          'color': Colors.orange,
        };
      case 'confirm':
      case 'confirmed':
        return {
          'emoji': '✅',
          'title': 'ยืนยันแล้ว',
          'message': 'ร้านยืนยันรายการแล้ว',
          'color': Colors.green,
        };
      case 'processing':
        return {
          'emoji': '🧺',
          'title': 'กำลังซัก',
          'message': 'กำลังซักผ้าอยู่',
          'color': Colors.blue,
        };
      case 'ready_pickup':
        return {
          'emoji': '📦',
          'title': 'พร้อมรับ',
          'message': 'ผ้าซักเสร็จแล้ว รอไรเดอร์มารับ',
          'color': Colors.orange,
        };
      case 'in_delivery':
        return {
          'emoji': '🚚',
          'title': 'กำลังส่ง',
          'message': 'ไรเดอร์กำลังนำผ้าไปส่ง',
          'color': Colors.blue,
        };
      case 'delivered':
        return {
          'emoji': '🎉',
          'title': 'ส่งแล้ว',
          'message': 'ส่งผ้าเรียบร้อยแล้ว',
          'color': Colors.green,
        };
      case 'cancel':
      case 'cancelled':
        return {
          'emoji': '❌',
          'title': 'ยกเลิก',
          'message': 'รายการถูกยกเลิก',
          'color': Colors.red,
        };
      default:
        return {
          'emoji': '📋',
          'title': 'อัพเดทสถานะ',
          'message': 'สถานะรายการของคุณมีการเปลี่ยนแปลง',
          'color': Colors.grey,
        };
    }
  }

  Future<void> _showOrderNotification({
    required String orderId,
    required String status,
    required String title,
    required String body,
    required bool isNewOrder,
  }) async {
    try {
      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'order_updates',
            'Order Updates',
            channelDescription: 'Notifications for order status updates',
            importance: Importance.high,
            priority: Priority.high,
            showWhen: true,
            icon: '@mipmap/ic_launcher',
            color: Color(0xFF2196F3),
          );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        categoryIdentifier: 'orderUpdate',
      );

      const NotificationDetails details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications?.show(
        _notificationId.value++,
        title,
        body,
        details,
        payload: jsonEncode({
          'order_id': orderId,
          'status': status,
          'type': isNewOrder ? 'new_order' : 'status_update',
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );

      print('Notification shown: $title - $body');
    } catch (e) {
      print('Error showing notification: $e');
    }
  }

  // Method to manually trigger a check (useful for testing)
  Future<void> forceCheck() async {
    print('Force checking for order updates...');
    await _checkForOrderUpdates();
  }

  // Method to test notification
  Future<void> testNotification() async {
    await _showOrderNotification(
      orderId: 'TEST',
      status: 'test',
      title: '🧪 Test Notification',
      body: 'This is a test notification from Order Monitoring Service',
      isNewOrder: false,
    );
  }
}

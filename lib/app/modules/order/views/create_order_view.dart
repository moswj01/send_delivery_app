import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:send/app/modules/home/controllers/home_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../controllers/order_controller.dart';
import '../../store/controllers/store_list_controller.dart';
import '../../store/models/store_model.dart' show Store, Type;
import '../../../services/delivery_service.dart';
import 'package:send/app/config/api_config.dart';

class CreateOrderView extends StatefulWidget {
  const CreateOrderView({super.key});

  @override
  State<CreateOrderView> createState() => _CreateOrderViewState();
}

class _CreateOrderViewState extends State<CreateOrderView> {
  // Note input
  final TextEditingController noteController = TextEditingController();
  bool isLoadingDeliveryFee = false;
  OrderController? orderController;
  StoreListController? storeController;
  final homeController = Get.put(HomeController());
  Store? selectedStore;
  final prefs = SharedPreferences.getInstance();

  // Coupons
  bool isLoadingCoupons = false;
  List<Map<String, dynamic>> availableCoupons = [];
  Map<String, dynamic>? selectedCoupon;

  // Service options
  int selectedSize = -1; // จะถูกกำหนดค่าเมื่อ initialize
  bool addDetergent = false;
  bool addSoftener = false;
  bool useWarmWater = false;
  bool addDryer = false;
  int selectedDryerSize = -1; // ขนาดเครื่องอบที่เลือก

  // UI state
  bool isOrderDetailsExpanded = false; // For expandable order details section

  // Loading state
  String? errorMessage;
  bool isLoading = true;

  // Delivery rate cache
  DeliveryRate? currentDeliveryRate;

  List<Map<String, dynamic>> get serviceSizes {
    if (selectedStore == null || selectedStore!.machines.isEmpty) return [];

    // Get unique machine sizes from the store's washing machines only
    final sizes =
        selectedStore!.machines
            .where((m) => m.type == Type.WASH) // Only washing machines
            .map((m) => m.size)
            .toSet()
            .toList()
          ..sort();

    // Create service options based on machine sizes
    return sizes.map((size) {
      // Find machines with this size to get actual price
      final machinesWithSize = selectedStore!.machines
          .where((m) => m.type == Type.WASH && m.size == size)
          .toList();

      final price = machinesWithSize.isNotEmpty
          ? machinesWithSize.first.price
          : (size >= 22
                ? 60
                : size >= 18
                ? 50
                : 40); // fallback pricing

      return {
        'size': size,
        'price': price,
        'label': '$size KG',
        'icon': Icons.local_laundry_service,
        'machineCount': machinesWithSize.length,
      };
    }).toList();
  }

  List<Map<String, dynamic>> get dryerSizes {
    if (selectedStore == null || selectedStore!.machines.isEmpty) return [];

    // Get unique dryer sizes from the store's dryer machines only
    final sizes =
        selectedStore!.machines
            .where((m) => m.type == Type.DRY) // Only dryer machines
            .map((m) => m.size)
            .toSet()
            .toList()
          ..sort();

    // Create dryer options based on machine sizes
    return sizes.map((size) {
      // Find dryers with this size to get actual price
      final dryersWithSize = selectedStore!.machines
          .where((m) => m.type == Type.DRY && m.size == size)
          .toList();

      final price = dryersWithSize.isNotEmpty
          ? dryersWithSize.first.price
          : 50; // fallback pricing for dryers

      return {
        'size': size,
        'price': price,
        'label': '$size KG',
        'icon': Icons.local_fire_department,
        'machineCount': dryersWithSize.length,
      };
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    try {
      // Initialize OrderController
      try {
        orderController = Get.find<OrderController>();
      } catch (_) {
        orderController = Get.put(OrderController());
      }

      // Initialize StoreController and get selected store
      try {
        storeController = Get.find<StoreListController>();
        final storeId = Get.arguments is int
            ? Get.arguments
            : Get.arguments['storeId'];
        if (storeId != null && storeController != null) {
          selectedStore = storeController!.stores.firstWhere(
            (s) => s.id == storeId,
          );

          // Initialize selectedSize with first available size
          if (serviceSizes.isNotEmpty) {
            selectedSize = 0;
            // Try to select medium size if available
            final mediumIndex = serviceSizes.indexWhere((s) => s['size'] >= 18);
            if (mediumIndex != -1) {
              selectedSize = mediumIndex;
            }
            // Load delivery rate for selected size
            loadDeliveryRate();
            // Load coupons for this store
            _fetchCoupons();
          }
        }
      } catch (e) {
        errorMessage = 'ไม่พบข้อมูลร้านค้า';
      }
    } catch (e) {
      errorMessage = 'เกิดข้อผิดพลาดในการโหลดข้อมูล';
    }
    setState(() => isLoading = false);
  }

  // Calculate delivery fee based on API data (fallback to legacy per-vehicle)
  double getDeliveryFee() {
    if (selectedSize == -1 || serviceSizes.isEmpty) return -1;
    if (isLoadingDeliveryFee) return -1; // Loading
    if (currentDeliveryRate == null) return -2; // API error
    // Prefer computed fee from API if available
    if (currentDeliveryRate!.fee > 0) {
      return currentDeliveryRate!.fee;
    }
    // Fallback: use per-vehicle prices
    final machineSize = serviceSizes[selectedSize]['size'] as int;
    if (machineSize >= 28) {
      return currentDeliveryRate!.carPrice;
    }
    return currentDeliveryRate!.bikePrice;
  }

  // Load delivery rate from API
  Future<void> loadDeliveryRate() async {
    if (selectedSize == -1 || serviceSizes.isEmpty) return;
    setState(() {
      isLoadingDeliveryFee = true; // Set loading state
    });
    try {
      final deliveryRate = await DeliveryRateService.fetchDeliveryRate();
      setState(() {
        currentDeliveryRate = deliveryRate;
        isLoadingDeliveryFee = false;
      });
      if (deliveryRate == null) {
        Get.snackbar(
          'เกิดข้อผิดพลาด',
          'ไม่สามารถดึงข้อมูลค่าส่งจาก API ได้',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
        );
      }
    } catch (e) {
      print('Error loading delivery rate: $e');
      setState(() {
        currentDeliveryRate = null;
        isLoadingDeliveryFee = false;
      });
      Get.snackbar(
        'เกิดข้อผิดพลาด',
        'ไม่สามารถดึงข้อมูลค่าส่งจาก API ได้',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
      );
    }
  }

  // Get delivery type text

  double calculateTotal() {
    if (selectedSize == -1 || serviceSizes.isEmpty) return 0;

    double total = serviceSizes[selectedSize]['price'].toDouble();
    if (addDetergent) total += 10;
    if (addSoftener) total += 10;
    if (useWarmWater) total += 10;

    // If dryer is selected and a dryer size is chosen, use dryer's actual price
    if (addDryer) {
      if (selectedDryerSize != -1 && dryerSizes.isNotEmpty) {
        total += dryerSizes[selectedDryerSize]['price'].toDouble();
      } else {
        total += 50; // fallback price
      }
    }

    final deliveryFee = getDeliveryFee();
    if (deliveryFee >= 0) {
      total += deliveryFee;
    }

    // Apply coupon discount if selected
    final discount = _getCouponDiscount(total);
    total -= discount;
    if (total < 0) total = 0;
    return total;
  }

  double _getCouponDiscount(double baseTotal) {
    if (selectedCoupon == null) return 0;
    try {
      final type = selectedCoupon!['type']?.toString() ?? 'baht';
      final priceVal = selectedCoupon!['price'];
      final amount = (priceVal is num)
          ? priceVal.toDouble()
          : double.tryParse(priceVal?.toString() ?? '0') ?? 0;
      if (amount <= 0) return 0;
      if (type == 'percent') {
        final pct = amount.clamp(0, 100);
        return (baseTotal * (pct / 100)).toDouble();
      }
      return amount; // 'baht' fixed amount
    } catch (_) {
      return 0;
    }
  }

  Future<void> _fetchCoupons() async {
    if (selectedStore == null) return;
    setState(() => isLoadingCoupons = true);
    try {
      // Always fetch from API with populate to get stores relation
      const String baseUrl = '${ApiConfig.api}';
      final uri = Uri.parse('$baseUrl/cupons?populate=*');
      final headers = await _buildAuthHeaders();
      final res = await http.get(uri, headers: headers);
      print('[Coupon] API Response status: ${res.statusCode}');
      print('[Coupon] Selected store ID: ${selectedStore!.id}');

      if (res.statusCode == 200) {
        final body = json.decode(res.body);
        List<Map<String, dynamic>> parsedList = [];
        if (body is Map && body['data'] is List) {
          for (final item in body['data']) {
            if (item is Map<String, dynamic>) {
              // Strapi v5: flatten if needed
              Map<String, dynamic> couponData;
              if (item['attributes'] is Map<String, dynamic>) {
                couponData = {
                  'id': item['id'],
                  ...item['attributes'] as Map<String, dynamic>,
                };
              } else {
                couponData = Map<String, dynamic>.from(item);
              }

              // Check if this coupon is valid for the selected store
              if (_isCouponValidForStore(couponData, selectedStore!.id)) {
                parsedList.add(couponData);
                print(
                  '[Coupon] Coupon ${couponData['code']} is valid for store ${selectedStore!.id}',
                );
              } else {
                print(
                  '[Coupon] Coupon ${couponData['code']} is NOT valid for store ${selectedStore!.id}',
                );
              }
            }
          }
        }
        _filterAndSetCoupons(parsedList);
      } else {
        availableCoupons = [];
      }
      print('[Coupon] Available coupons: ${availableCoupons.length}');
    } catch (e) {
      print('[Coupon] Error: $e');
      availableCoupons = [];
    } finally {
      if (mounted) setState(() => isLoadingCoupons = false);
    }
  }

  /// Check if coupon is valid for the given store ID
  bool _isCouponValidForStore(Map<String, dynamic> coupon, int storeId) {
    // Check 'stores' relation in coupon data
    final stores = coupon['stores'];

    if (stores == null) {
      print('[Coupon] ${coupon['code']} has no stores relation - not valid');
      return false;
    }

    // Handle different Strapi formats
    List<dynamic> storeList = [];

    if (stores is List) {
      storeList = stores;
    } else if (stores is Map && stores['data'] is List) {
      // Strapi v5 format with data wrapper
      storeList = stores['data'] as List;
    }

    if (storeList.isEmpty) {
      print('[Coupon] ${coupon['code']} has empty stores list - not valid');
      return false;
    }

    // Check if the selected store is in the coupon's stores list
    for (final store in storeList) {
      int? couponStoreId;
      if (store is Map) {
        couponStoreId = store['id'] as int?;
      } else if (store is int) {
        couponStoreId = store;
      }

      if (couponStoreId == storeId) {
        return true;
      }
    }

    return false;
  }

  void _filterAndSetCoupons(List<Map<String, dynamic>> parsedList) {
    final now = DateTime.now().toUtc();
    availableCoupons = parsedList.where((c) {
      // Check status - Strapi uses 'cupon_status' field
      final status = c['cupon_status'] == true || c['status'] == true;
      if (!status) {
        print('[Coupon] Filtered out coupon ${c['code']} - status is false');
        return false;
      }
      // Date range
      DateTime? start;
      DateTime? end;
      try {
        if (c['start_date'] != null)
          start = DateTime.parse(c['start_date'].toString());
        if (c['end_date'] != null)
          end = DateTime.parse(c['end_date'].toString());
      } catch (_) {}
      if (start != null && now.isBefore(start.toUtc())) {
        print('[Coupon] Filtered out coupon ${c['code']} - not started yet');
        return false;
      }
      if (end != null && now.isAfter(end.toUtc())) {
        print('[Coupon] Filtered out coupon ${c['code']} - expired');
        return false;
      }
      print('[Coupon] Coupon ${c['code']} is available');
      return true;
    }).toList();
  }

  Future<Map<String, String>> _buildAuthHeaders() async {
    final headers = <String, String>{'Accept': 'application/json'};
    try {
      final sp = await SharedPreferences.getInstance();
      final token = sp.getString('token');
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    } catch (_) {}
    return headers;
  }

  Widget _buildCouponSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purple.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.purple.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'คูปองส่วนลด',
                style: GoogleFonts.notoSansThai(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple.shade800,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'รีเฟรชคูปอง',
                onPressed: isLoadingCoupons ? null : _fetchCoupons,
                icon: Icon(Icons.refresh, color: Colors.purple.shade700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isLoadingCoupons)
            const Center(child: LinearProgressIndicator(minHeight: 3))
          else if (availableCoupons.isEmpty)
            Text(
              'ไม่มีคูปองที่ใช้ได้สำหรับร้านนี้',
              style: GoogleFonts.notoSansThai(color: Colors.purple.shade700),
            )
          else
            DropdownButtonFormField<Map<String, dynamic>>(
              value: selectedCoupon,
              isExpanded: true,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.purple.shade200),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                suffixIcon: selectedCoupon != null
                    ? IconButton(
                        tooltip: 'เอาคูปองออก',
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          setState(() => selectedCoupon = null);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('ยกเลิกการใช้คูปองแล้ว'),
                            ),
                          );
                        },
                      )
                    : null,
              ),
              hint: Text('เลือกคูปอง', style: GoogleFonts.notoSansThai()),
              items: availableCoupons.map((c) {
                final name = c['cupon_name']?.toString() ?? '';
                final code = c['code']?.toString() ?? '';
                final type = c['type']?.toString() ?? 'baht';
                final price = c['price']?.toString() ?? '0';
                final suffix = type == 'percent' ? '%' : '฿';
                final label = '$code - $name (-$price$suffix)';
                return DropdownMenuItem<Map<String, dynamic>>(
                  value: c,
                  child: Text(
                    label,
                    style: GoogleFonts.notoSansThai(fontSize: 14),
                  ),
                );
              }).toList(),
              onChanged: (val) {
                setState(() => selectedCoupon = val);
              },
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
          if (selectedCoupon != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'ใช้คูปอง: ${selectedCoupon!['code']}',
                    style: GoogleFonts.notoSansThai(
                      color: Colors.purple.shade800,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() => selectedCoupon = null);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('ยกเลิกการใช้คูปองแล้ว')),
                    );
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: Text('เอาคูปองออก', style: GoogleFonts.notoSansThai()),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.purple.shade700,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  bool canConfirmOrder() {
    if (selectedStore == null || selectedSize == -1 || serviceSizes.isEmpty)
      return false;

    // Check if there are available machines for the selected size
    final availableMachines = selectedStore!.machines
        .where(
          (m) =>
              m.type == Type.WASH &&
              m.size == serviceSizes[selectedSize]['size'],
        )
        .length;

    return availableMachines > 0;
  }

  Widget _buildPriceRow(
    String label,
    double price, {
    bool isTotal = false,
    bool isDeliveryFee = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.notoSansThai(
              fontWeight: isTotal
                  ? FontWeight.bold
                  : (isDeliveryFee ? FontWeight.w600 : FontWeight.normal),
              fontSize: isTotal ? 16 : (isDeliveryFee ? 15 : 14),
              color: isTotal
                  ? Colors.blue.shade700
                  : (isDeliveryFee
                        ? Colors.orange.shade700
                        : Colors.grey.shade700),
            ),
          ),
          if (isDeliveryFee && price == -1)
            const SizedBox(
              width: 60,
              child: LinearProgressIndicator(minHeight: 8),
            )
          else if (isDeliveryFee && price == -2)
            const Text(
              'API Error',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            )
          else
            Text(
              '฿${price.toStringAsFixed(0)}',
              style: GoogleFonts.notoSansThai(
                fontWeight: isTotal
                    ? FontWeight.bold
                    : (isDeliveryFee ? FontWeight.w600 : FontWeight.normal),
                fontSize: isTotal ? 16 : (isDeliveryFee ? 15 : 14),
                color: isTotal
                    ? Colors.blue.shade700
                    : (isDeliveryFee
                          ? Colors.orange.shade700
                          : Colors.grey.shade700),
              ),
            ),
        ],
      ),
    );
  }

  int getAvailableMachineCount() {
    if (selectedStore == null || selectedSize == -1 || serviceSizes.isEmpty)
      return 0;
    return serviceSizes[selectedSize]['machineCount'] as int;
  }

  Future<void> _handleConfirmOrder() async {
    if (!canConfirmOrder()) return;

    try {
      // Validate user data
      final userPrefs = await SharedPreferences.getInstance();
      final userPhone = userPrefs.getString('phone') ?? '';
      final userName = userPrefs.getString('username') ?? '';

      if (userPhone.isEmpty) {
        Get.snackbar(
          'ข้อมูลไม่ครบ',
          'กรุณาเพิ่มเบอร์โทรศัพท์ในโปรไฟล์',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.orange.shade100,
          colorText: Colors.orange.shade900,
          duration: const Duration(seconds: 3),
        );
        return;
      }

      if (userName.isEmpty) {
        Get.snackbar(
          'ข้อมูลไม่ครบ',
          'กรุณาเข้าสู่ระบบใหม่อีกครั้ง',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.orange.shade100,
          colorText: Colors.orange.shade900,
          duration: const Duration(seconds: 3),
        );
        return;
      }

      // Get current location
      final homeController = Get.find<HomeController>();
      await homeController.getCurrentLocation();
      if (homeController.currentLocation.value == null) {
        Get.snackbar(
          'ผิดพลาด',
          'ไม่สามารถระบุตำแหน่งของคุณได้ กรุณาเปิด GPS และลองใหม่อีกครั้ง',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.red.shade100,
          colorText: Colors.red.shade900,
          duration: const Duration(seconds: 3),
        );
        return;
      }

      // Check if location is within service area
      if (!orderController!.validateServiceArea(
        homeController.currentLocation.value!.latitude,
        homeController.currentLocation.value!.longitude,
      )) {
        return; // Stop order creation if outside service area
      }

      // Call API to create order
      // Convert Store to OrderStore

      // Get user info from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final phone = prefs.getString('phone') ?? '';
      final username = prefs.getString('username') ?? '';
      final email = prefs.getString('email') ?? '';

      // Debug: Print retrieved values
      print('Retrieved user data:');
      print('Phone: $phone');
      print('Username: $username');
      print('Email: $email');
      print('Store ID: ${selectedStore!.id}');
      print('Total: ${calculateTotal()}');
      print('Customer Lat: ${homeController.currentLocation.value!.latitude}');
      print('Customer Lng: ${homeController.currentLocation.value!.longitude}');
      print('Store Lat: ${selectedStore!.lat}');
      print('Store Lng: ${selectedStore!.lng}');

      // Create detailed order description

      final orderDetails =
          '''รายละเอียดการสั่งซัก:
ร้าน: ${selectedStore!.storeName}
ขนาด: ${serviceSizes[selectedSize]['label']} (${serviceSizes[selectedSize]['price']} บาท)
${addDetergent ? '✓ ผงซักฟอก (+10 บาท)\n' : ''}${addSoftener ? '✓ ปรับผ้านุ่ม (+10 บาท)\n' : ''}${useWarmWater ? '✓ น้ำอุ่น (+10 บาท)\n' : ''}${addDryer ? '✓ อบผ้า ${selectedDryerSize != -1 && dryerSizes.isNotEmpty ? '${dryerSizes[selectedDryerSize]['label']} (+${dryerSizes[selectedDryerSize]['price']} บาท)' : '(+50 บาท)'}\n' : ''}✓ **ค่าส่ง (+${getDeliveryFee().toStringAsFixed(0)} บาท)**
ราคารวม: ${calculateTotal().toStringAsFixed(0)} บาท

ข้อมูลลูกค้า:
ชื่อผู้ใช้: ${username.isNotEmpty ? username : 'ไม่ระบุ'}
อีเมล: ${email.isNotEmpty ? email : 'ไม่ระบุ'}
เบอร์โทร: ${phone.isNotEmpty ? phone : 'ไม่ระบุ'}

ตำแหน่งลูกค้า: ${homeController.currentLocation.value!.latitude.toStringAsFixed(6)}, ${homeController.currentLocation.value!.longitude.toStringAsFixed(6)}
ตำแหน่งร้าน: ${selectedStore!.lat.toStringAsFixed(6)}, ${selectedStore!.lng.toStringAsFixed(6)}

Google Maps: https://www.google.com/maps/dir/${homeController.currentLocation.value!.latitude},${homeController.currentLocation.value!.longitude}/${selectedStore!.lat},${selectedStore!.lng}''';

      print('Order details: $orderDetails');

      final success = await orderController!.createOrder(
        storeId: selectedStore!.id,
        total: calculateTotal(),
        customerPhone: phone.isNotEmpty ? phone : 'N/A',
        customerLat: homeController.currentLocation.value!.latitude,
        customerLng: homeController.currentLocation.value!.longitude,
        details: orderDetails,
        orderBy: username.isNotEmpty ? username : 'Unknown User',
        storeLat: selectedStore!.lat,
        storeLng: selectedStore!.lng,
        note: noteController.text.trim(),
      );

      if (success) {
        // Refresh orders in home controller
        final homeController = Get.find<HomeController>();
        await homeController.fetchUserOrders();

        // Show success message
        Get.snackbar(
          'สำเร็จ',
          'สร้างคำสั่งซื้อเรียบร้อยแล้ว',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          duration: const Duration(seconds: 3),
        );

        // ไปหน้าชำระเงิน (แนบสลิป) ก่อนหน้าสรุปออเดอร์
        final created = orderController!.lastCreatedOrder.value;
        Get.offNamed(
          '/payment',
          arguments: {
            'orderId': created?['id'],
            'total': calculateTotal(),
          },
        );
      }
    } catch (e) {
      print('Error creating order: $e');
      Get.dialog(
        AlertDialog(
          title: Text('เกิดข้อผิดพลาด', style: GoogleFonts.notoSansThai()),
          content: Text(
            'ไม่สามารถสร้างคำสั่งซื้อได้ กรุณาลองใหม่อีกครั้ง\nError: $e',
            style: GoogleFonts.notoSansThai(),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: Text('ตกลง', style: GoogleFonts.notoSansThai()),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildServiceSizeCard(int index) {
    final service = serviceSizes[index];
    final isSelected = selectedSize == index;
    final machineCount = service['machineCount'] as int;
    final hasAvailableMachines = machineCount > 0;

    return GestureDetector(
      onTap: hasAvailableMachines
          ? () {
              setState(() {
                selectedSize = index;
                currentDeliveryRate = null; // Reset delivery rate
              });
              loadDeliveryRate(); // Load new delivery rate
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: !hasAvailableMachines
              ? Colors.grey.shade50
              : isSelected
              ? Colors.blue.shade50
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: !hasAvailableMachines
                ? Colors.grey.shade300
                : isSelected
                ? Colors.blue.shade400
                : Colors.grey.shade200,
            width: isSelected ? 2.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: !hasAvailableMachines
                  ? Colors.grey.shade300.withOpacity(0.3)
                  : isSelected
                  ? Colors.blue.shade200.withOpacity(0.4)
                  : Colors.grey.shade300.withOpacity(0.2),
              blurRadius: isSelected ? 12 : 6,
              offset: Offset(0, isSelected ? 4 : 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Top section: Size and availability
            Column(
              children: [
                // Machine size - compact display
                Text(
                  '${service['size']}',
                  style: GoogleFonts.notoSansThai(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: !hasAvailableMachines
                        ? Colors.grey.shade400
                        : isSelected
                        ? Colors.blue.shade700
                        : Colors.grey.shade700,
                  ),
                ),
                Text(
                  'KG',
                  style: GoogleFonts.notoSansThai(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: !hasAvailableMachines
                        ? Colors.grey.shade400
                        : isSelected
                        ? Colors.blue.shade600
                        : Colors.grey.shade600,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),

                // Availability badge - compact
              ],
            ),

            // Bottom section: Price and delivery
            Column(
              children: [
                // Price - compact
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: !hasAvailableMachines
                        ? Colors.grey.shade100
                        : isSelected
                        ? Colors.blue.shade600
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '฿${service['price']}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.notoSansThai(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: !hasAvailableMachines
                          ? Colors.grey.shade500
                          : isSelected
                          ? Colors.white
                          : Colors.grey.shade700,
                    ),
                  ),
                ),
                const SizedBox(height: 2),

                // Delivery info - compact
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ((service['size'] as int) >= 28)
                        ? Colors.orange.shade50
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: ((service['size'] as int) >= 28)
                          ? Colors.orange.shade200
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        ((service['size'] as int) >= 28)
                            ? Icons.directions_car
                            : Icons.motorcycle,
                        size: 14,
                        color: ((service['size'] as int) >= 28)
                            ? Colors.orange.shade700
                            : Colors.grey.shade700,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        ((service['size'] as int) >= 28)
                            ? 'รถยนต์'
                            : 'มอเตอร์ไซค์',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: ((service['size'] as int) >= 28)
                              ? Colors.orange.shade800
                              : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddonOption({
    required String title,
    required String price,
    required bool value,
    required Function(bool?)? onChanged,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: value ? Colors.blue.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: value ? Colors.blue.shade200 : Colors.grey.shade200,
          width: value ? 2 : 1,
        ),
        boxShadow: value
            ? [
                BoxShadow(
                  color: Colors.blue.shade100.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: value ? Colors.blue.shade100 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: value ? Colors.blue.shade200 : Colors.transparent,
                ),
              ),
              child: Icon(
                icon,
                color: value ? Colors.blue.shade700 : Colors.grey.shade600,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.notoSansThai(
                      fontSize: 16,
                      fontWeight: value ? FontWeight.bold : FontWeight.w500,
                      color: value ? Colors.blue.shade900 : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '+฿$price',
                    style: GoogleFonts.notoSansThai(
                      fontSize: 18,
                      fontWeight: value ? FontWeight.bold : FontWeight.w500,
                      color: value
                          ? Colors.blue.shade700
                          : Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.blue.shade600,
              activeTrackColor: Colors.blue.shade100,
              inactiveThumbColor: onChanged == null
                  ? Colors.grey.shade400
                  : null,
              inactiveTrackColor: onChanged == null
                  ? Colors.grey.shade300
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'เกิดข้อผิดพลาด',
                style: GoogleFonts.notoSansThai(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                style: GoogleFonts.notoSansThai(color: Colors.grey[600]),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.arrow_back),
                label: Text('ย้อนกลับ', style: GoogleFonts.notoSansThai()),
              ),
            ],
          ),
        ),
      );
    }

    if (selectedStore == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.store_mall_directory_outlined,
                size: 64,
                color: Colors.grey,
              ),
              const SizedBox(height: 16),
              Text(
                'ไม่พบข้อมูลร้านค้า',
                style: GoogleFonts.notoSansThai(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.arrow_back),
                label: Text('ย้อนกลับ', style: GoogleFonts.notoSansThai()),
              ),
            ],
          ),
        ),
      );
    }

    if (serviceSizes.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Get.back(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      selectedStore!.storeName,
                      style: GoogleFonts.notoSansThai(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 16,
                          color: Colors.green.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'เปิดให้บริการ',
                          style: GoogleFonts.notoSansThai(
                            fontSize: 12,
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                selectedStore!.brand.brandName,
                style: GoogleFonts.notoSansThai(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.local_laundry_service, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'ไม่พบขนาดเครื่องซักผ้า',
                style: GoogleFonts.notoSansThai(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ร้านค้านี้ยังไม่ได้ตั้งค่าขนาดเครื่องซักผ้า',
                style: GoogleFonts.notoSansThai(color: Colors.grey[600]),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Get.back(),
                icon: const Icon(Icons.arrow_back),
                label: Text('ย้อนกลับ', style: GoogleFonts.notoSansThai()),
              ),
            ],
          ),
        ),
      );
    }

    final availableMachines = getAvailableMachineCount();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
        title: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: 56),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  selectedStore!.storeName,
                  style: GoogleFonts.notoSansThai(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Flexible(
                child: Text(
                  selectedStore!.brand.brandName,
                  style: GoogleFonts.notoSansThai(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Service Area Info Card
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.blue.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.location_on,
                      color: Colors.blue.shade700,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'พื้นที่ให้บริการ',
                          style: GoogleFonts.notoSansThai(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade800,
                          ),
                        ),
                        Text(
                          'ให้บริการในรัศมี 15 กิโลเมตร',
                          style: GoogleFonts.notoSansThai(
                            fontSize: 12,
                            color: Colors.blue.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Store Info Card
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.local_laundry_service_rounded,
                              size: 16,
                              color: Colors.blue.shade700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'เลือกขนาดถัง',
                                style: GoogleFonts.notoSansThai(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                              Text(
                                'เลือกขนาดที่เหมาะสม',
                                style: GoogleFonts.notoSansThai(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '🚗28kg+',
                              style: GoogleFonts.notoSansThai(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              ' | ',
                              style: GoogleFonts.notoSansThai(
                                fontSize: 10,
                                color: Colors.grey.shade500,
                              ),
                            ),
                            Text(
                              '🏍️อื่นๆ',
                              style: GoogleFonts.notoSansThai(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (serviceSizes.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Icon(
                              Icons.local_laundry_service_outlined,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'ไม่มีเครื่องซักผ้าที่พร้อมใช้งาน',
                              style: GoogleFonts.notoSansThai(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.9,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemCount: serviceSizes.length,
                      itemBuilder: (context, index) =>
                          _buildServiceSizeCard(index),
                    ),
                ],
              ),
            ),

            // Note input
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.purple.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.sticky_note_2_outlined,
                          size: 16,
                          color: Colors.purple.shade700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'หมายเหตุเพิ่มเติม (ถ้ามี)',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'ระบุรายละเอียดเพิ่มเติม เช่น เวลานัดรับ ฯลฯ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Addons Card
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.green.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.add_circle_outline_rounded,
                          size: 16,
                          color: Colors.green.shade700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'บริการเสริม',
                            style: GoogleFonts.notoSansThai(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          Text(
                            'เพิ่มความสะอาด',
                            style: GoogleFonts.notoSansThai(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Builder(
                    builder: (context) {
                      // Count available dryers
                      final availableDryers =
                          selectedStore?.machines
                              .where((m) => m.type == Type.DRY)
                              .length ??
                          0;

                      return Column(
                        children: [
                          _buildAddonOption(
                            title:
                                'อบผ้า${availableDryers > 0 ? ' ($availableDryers เครื่อง)' : ''}',
                            price:
                                addDryer &&
                                    selectedDryerSize != -1 &&
                                    dryerSizes.isNotEmpty
                                ? dryerSizes[selectedDryerSize]['price']
                                      .toString()
                                : '50',
                            value: addDryer,
                            onChanged: availableDryers > 0
                                ? (value) {
                                    setState(() {
                                      addDryer = value ?? false;
                                      if (addDryer &&
                                          dryerSizes.isNotEmpty &&
                                          selectedDryerSize == -1) {
                                        // Auto-select first dryer size if available
                                        selectedDryerSize = 0;
                                      } else if (!addDryer) {
                                        selectedDryerSize = -1;
                                      }
                                    });
                                  }
                                : null,
                            icon: Icons.local_fire_department_outlined,
                          ),
                          // Show dryer size selection when dryer is selected
                          if (addDryer && dryerSizes.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(
                                top: 8,
                                left: 16,
                                right: 16,
                                bottom: 8,
                              ),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.orange.shade200,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'เลือกขนาดเครื่องอบ',
                                    style: GoogleFonts.notoSansThai(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: dryerSizes.asMap().entries.map((
                                      entry,
                                    ) {
                                      final index = entry.key;
                                      final dryer = entry.value;
                                      final isSelected =
                                          selectedDryerSize == index;

                                      return InkWell(
                                        onTap: () {
                                          setState(() {
                                            selectedDryerSize = index;
                                          });
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? Colors.orange.shade600
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? Colors.orange.shade600
                                                  : Colors.orange.shade300,
                                            ),
                                          ),
                                          child: Column(
                                            children: [
                                              Icon(
                                                dryer['icon'],
                                                color: isSelected
                                                    ? Colors.white
                                                    : Colors.orange.shade600,
                                                size: 20,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                dryer['label'],
                                                style: GoogleFonts.notoSansThai(
                                                  color: isSelected
                                                      ? Colors.white
                                                      : Colors.orange.shade700,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              Text(
                                                '฿${dryer['price']}',
                                                style: GoogleFonts.notoSansThai(
                                                  color: isSelected
                                                      ? Colors.white
                                                      : Colors.orange.shade600,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  _buildAddonOption(
                    title: 'น้ำยาซักผ้า',
                    price: '10',
                    value: addDetergent,
                    onChanged: (value) =>
                        setState(() => addDetergent = value ?? false),
                    icon: Icons.local_drink_outlined,
                  ),
                  _buildAddonOption(
                    title: 'ปรับผ้านุ่ม',
                    price: '10',
                    value: addSoftener,
                    onChanged: (value) =>
                        setState(() => addSoftener = value ?? false),
                    icon: Icons.dry_cleaning_outlined,
                  ),
                  _buildAddonOption(
                    title: 'ซักน้ำอุ่น',
                    price: '10',
                    value: useWarmWater,
                    onChanged: (value) =>
                        setState(() => useWarmWater = value ?? false),
                    icon: Icons.water_drop_outlined,
                  ),
                ],
              ),
            ),

            // Coupon Section
            _buildCouponSection(),

            // Machine Availability
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: canConfirmOrder()
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    canConfirmOrder()
                        ? Icons.check_circle
                        : Icons.error_outline,
                    color: canConfirmOrder() ? Colors.green : Colors.red,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          canConfirmOrder()
                              ? 'พร้อมให้บริการ'
                              : 'ไม่สามารถใช้บริการได้',
                          style: GoogleFonts.notoSansThai(
                            fontWeight: FontWeight.bold,
                            color: canConfirmOrder()
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                          ),
                        ),
                        Text(
                          canConfirmOrder()
                              ? 'เครื่องว่าง $availableMachines เครื่อง'
                              : 'ไม่มีเครื่องที่รองรับขนาดที่เลือก',
                          style: GoogleFonts.notoSansThai(
                            color: canConfirmOrder()
                                ? Colors.green.shade600
                                : Colors.red.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Expandable Price breakdown
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with expand/collapse button
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          isOrderDetailsExpanded = !isOrderDetailsExpanded;
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'รายละเอียดค่าใช้จ่าย',
                                    style: GoogleFonts.notoSansThai(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  if (selectedSize != -1 &&
                                      serviceSizes.isNotEmpty &&
                                      !isOrderDetailsExpanded)
                                    Text(
                                      'ยอดรวม ฿${calculateTotal().toStringAsFixed(0)}',
                                      style: GoogleFonts.notoSansThai(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade700,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            AnimatedRotation(
                              duration: const Duration(milliseconds: 200),
                              turns: isOrderDetailsExpanded ? 0.5 : 0,
                              child: Icon(
                                Icons.expand_more,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Expandable content
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 300),
                    crossFadeState: isOrderDetailsExpanded
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: const SizedBox.shrink(),
                    secondChild: selectedSize != -1 && serviceSizes.isNotEmpty
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Column(
                              children: [
                                const Divider(),
                                _buildPriceRow(
                                  'ซักผ้า ${serviceSizes[selectedSize]['label']}',
                                  serviceSizes[selectedSize]['price']
                                      .toDouble(),
                                ),
                                if (addDetergent)
                                  _buildPriceRow('น้ำยาซักผ้า', 10),
                                if (addSoftener)
                                  _buildPriceRow('ปรับผ้านุ่ม', 10),
                                if (useWarmWater)
                                  _buildPriceRow('ซักน้ำอุ่น', 10),
                                if (addDryer &&
                                    selectedDryerSize != -1 &&
                                    dryerSizes.isNotEmpty)
                                  _buildPriceRow(
                                    'อบแห้ง ${dryerSizes[selectedDryerSize]['label']}',
                                    dryerSizes[selectedDryerSize]['price']
                                        .toDouble(),
                                  ),
                                _buildPriceRow(
                                  'ค่าส่ง',
                                  getDeliveryFee(),
                                  isDeliveryFee: true,
                                ),
                                if (selectedCoupon != null)
                                  _buildPriceRow(
                                    'ส่วนลดคูปอง (${selectedCoupon!['code']})',
                                    -_getCouponDiscount(
                                      serviceSizes[selectedSize]['price']
                                              .toDouble() +
                                          (addDetergent ? 10 : 0) +
                                          (addSoftener ? 10 : 0) +
                                          (useWarmWater ? 10 : 0) +
                                          (addDryer &&
                                                  selectedDryerSize != -1 &&
                                                  dryerSizes.isNotEmpty
                                              ? dryerSizes[selectedDryerSize]['price']
                                                    .toDouble()
                                              : 0) +
                                          (getDeliveryFee() >= 0
                                              ? getDeliveryFee()
                                              : 0),
                                    ),
                                  ),
                                const Divider(thickness: 2),
                                _buildPriceRow(
                                  'ยอดรวม',
                                  calculateTotal(),
                                  isTotal: true,
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),

            // Confirm Button (always show, but adapt layout based on expansion state)
            Container(
              margin: const EdgeInsets.all(16),
              child: isOrderDetailsExpanded
                  ? // When expanded, show only the confirm button
                    SizedBox(
                      width: double.infinity,
                      child: Obx(
                        () => ElevatedButton(
                          onPressed:
                              orderController!.isLoading.value ||
                                  !canConfirmOrder()
                              ? null
                              : _handleConfirmOrder,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade600,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 8,
                            shadowColor: Colors.blue.shade300.withOpacity(0.4),
                          ),
                          child: orderController!.isLoading.value
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.check_circle_rounded, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      'ยืนยันการสั่งซื้อ • ฿${calculateTotal().toStringAsFixed(0)}',
                                      style: GoogleFonts.notoSansThai(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    )
                  : // When collapsed, show price + button
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ยอดรวม',
                              style: GoogleFonts.notoSansThai(
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '฿${calculateTotal().toStringAsFixed(0)}',
                              style: GoogleFonts.notoSansThai(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Obx(
                            () => ElevatedButton(
                              onPressed:
                                  orderController!.isLoading.value ||
                                      !canConfirmOrder()
                                  ? null
                                  : _handleConfirmOrder,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: orderController!.isLoading.value
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    )
                                  : Text(
                                      'ยืนยันการสั่งซื้อ',
                                      style: GoogleFonts.notoSansThai(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),

            // Add bottom padding for safe area
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

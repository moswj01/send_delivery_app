import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import '../controllers/home_controller.dart';
import '../../../services/order_monitoring_service.dart';

class MainTabOrders extends StatefulWidget {
  const MainTabOrders({Key? key}) : super(key: key);

  @override
  State<MainTabOrders> createState() => _MainTabOrdersState();
}

class _MainTabOrdersState extends State<MainTabOrders>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    // Hide status bar on this tab
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _tabController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    try {
      // กำหนดเขตเวลาเป็น Asia/Bangkok
      final bangkok = dt.toUtc().add(const Duration(hours: 7));
      return DateFormat('dd MMM yyyy HH:mm', 'th').format(bangkok);
    } catch (_) {
      try {
        final bangkok = dt.toUtc().add(const Duration(hours: 7));
        return DateFormat('dd MMM yyyy HH:mm').format(bangkok);
      } catch (_) {
        return dt.toIso8601String();
      }
    }
  }

  String _formatDateTime(DateTime dt) {
    try {
      // กำหนดเขตเวลาเป็น Asia/Bangkok
      final bangkok = dt.toUtc().add(const Duration(hours: 7));
      return DateFormat('dd/MM/yyyy HH:mm:ss', 'th').format(bangkok);
    } catch (_) {
      try {
        final bangkok = dt.toUtc().add(const Duration(hours: 7));
        return DateFormat('dd/MM/yyyy HH:mm:ss').format(bangkok);
      } catch (_) {
        return dt.toIso8601String();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(HomeController());

    // Guest mode: show login prompt
    if (controller.user == null) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.list_alt, size: 64, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(
                'กรุณาเข้าสู่ระบบเพื่อดูคำสั่งซื้อ',
                style: GoogleFonts.notoSansThai(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Get.offAllNamed('/home'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE53935),
                  foregroundColor: Colors.white,
                ),
                child: Text('เข้าสู่ระบบ', style: GoogleFonts.notoSansThai()),
              ),
            ],
          ),
        ),
      );
    }

    // Fetch orders when this tab is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchUserOrders();
    });

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'คำสั่งซื้อของฉัน',
                    style: GoogleFonts.notoSansThai(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          _testNotification();
                        },
                        icon: const Icon(Icons.notifications_outlined),
                        tooltip: 'ทดสอบการแจ้งเตือน',
                      ),
                      IconButton(
                        onPressed: () {
                          controller.fetchUserOrders();
                        },
                        icon: Obx(
                          () => controller.isLoading.value
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh),
                        ),
                        tooltip: 'รีเฟรช',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // TabBar
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(25),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  color: Colors.blue.shade600,
                ),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.grey.shade600,
                labelStyle: GoogleFonts.notoSansThai(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                unselectedLabelStyle: GoogleFonts.notoSansThai(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'กำลังดำเนินการ'),
                  Tab(text: 'ประวัติ'),
                  Tab(text: 'ยกเลิก'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // กำลังดำเนินการ
                  _buildOrdersList(controller, _getInProgressOrders),
                  // ประวัติ
                  _buildOrdersList(controller, _getCompletedOrders),
                  // ยกเลิก
                  _buildOrdersList(controller, _getCancelledOrders),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Filter orders based on status
  List<dynamic> _getInProgressOrders(List<dynamic> orders) {
    return orders.where((order) {
      final status = order.orderStatus.toLowerCase();
      return status == 'pending' ||
          status == 'confirm' ||
          status == 'processing';
    }).toList();
  }

  List<dynamic> _getCompletedOrders(List<dynamic> orders) {
    return orders.where((order) {
      final status = order.orderStatus.toLowerCase();
      return status == 'completed' || status == 'success';
    }).toList();
  }

  List<dynamic> _getCancelledOrders(List<dynamic> orders) {
    return orders.where((order) {
      final status = order.orderStatus.toLowerCase();
      return status == 'cancel' || status == 'cancelled';
    }).toList();
  }

  Widget _buildOrdersList(
    HomeController controller,
    List<dynamic> Function(List<dynamic>) filterFunction,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        await controller.fetchUserOrders();
      },
      child: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final filteredOrders = filterFunction(controller.orders);

        // Empty state
        if (filteredOrders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'ไม่มีรายการในแท็บนี้',
                  style: GoogleFonts.notoSansThai(
                    color: Colors.grey[600],
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'ลากลงเพื่อรีเฟรช',
                  style: GoogleFonts.notoSansThai(
                    color: Colors.grey[400],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: filteredOrders.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final order = filteredOrders[index];

            // Use the Order model properties directly
            final createdAt = order.createdAt;
            final status = order.orderStatus;
            final storeName = order.orderDetails.contains('ร้าน:')
                ? order.orderDetails.split('ร้าน:')[1].split('\n')[0].trim()
                : 'ร้านซักผ้า #${order.id}';
            final totalNum = order.totalAmount;

            // id display
            final idDisplay = order.id.toString();

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: InkWell(
                onTap: () {
                  // TODO: Navigate to order details
                },
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '#$idDisplay',
                            style: GoogleFonts.notoSansThai(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          _buildStatusChip(status),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.storefront_outlined, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              storeName,
                              style: GoogleFonts.notoSansThai(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            _formatDate(createdAt),
                            style: GoogleFonts.notoSansThai(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.person_outlined, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              order.customerName,
                              style: GoogleFonts.notoSansThai(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.phone_outlined, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            order.customerPhone,
                            style: GoogleFonts.notoSansThai(),
                          ),
                        ],
                      ),
                      if (order.orderDetails.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.description_outlined, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                order.orderDetails,
                                style: GoogleFonts.notoSansThai(
                                  color: Colors.grey[600],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (order.riderName != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.delivery_dining_outlined,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'ไรเดอร์: ${order.riderName}',
                              style: GoogleFonts.notoSansThai(
                                color: Colors.green[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'ตำแหน่งลูกค้า: ${order.customerLat.toStringAsFixed(6)}, ${order.customerLng.toStringAsFixed(6)}',
                              style: GoogleFonts.notoSansThai(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.store_outlined, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'ตำแหน่งร้าน: ${order.storeLat.toStringAsFixed(6)}, ${order.storeLng.toStringAsFixed(6)}',
                              style: GoogleFonts.notoSansThai(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.update_outlined,
                            size: 16,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'อัพเดทล่าสุด: ${_formatDateTime(order.updatedAt)}',
                            style: GoogleFonts.notoSansThai(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'ราคารวม:',
                              style: GoogleFonts.notoSansThai(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: Colors.blue.shade700,
                              ),
                            ),
                            Text(
                              '฿${totalNum.toString()}',
                              style: GoogleFonts.notoSansThai(
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // ปุ่มยกเลิกสำหรับสถานะรอดำเนินการ
                      if (status.toLowerCase() == 'pending' ||
                          status.toLowerCase() == 'confirm' ||
                          status.toLowerCase() == 'processing')
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.cancel, color: Colors.red),
                              label: Text(
                                'ยกเลิกออร์เดอร์',
                                style: GoogleFonts.notoSansThai(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade50,
                                foregroundColor: Colors.red,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 0,
                              ),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: Text(
                                      'ยืนยันการยกเลิกออร์เดอร์',
                                      style: GoogleFonts.notoSansThai(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    content: Text(
                                      'คุณต้องการยกเลิกออร์เดอร์นี้หรือไม่?',
                                      style: GoogleFonts.notoSansThai(),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(false),
                                        child: Text(
                                          'ไม่',
                                          style: GoogleFonts.notoSansThai(),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(true),
                                        child: Text(
                                          'ยืนยัน',
                                          style: GoogleFonts.notoSansThai(
                                            color: Colors.red,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  try {
                                    await controller.cancelOrder(order.id);
                                    Get.snackbar(
                                      'สำเร็จ',
                                      'ยกเลิกออร์เดอร์เรียบร้อย',
                                      snackPosition: SnackPosition.TOP,
                                      backgroundColor: Colors.green.shade50,
                                      colorText: Colors.green.shade900,
                                    );
                                    await controller.fetchUserOrders();
                                  } catch (e) {
                                    Get.snackbar(
                                      'เกิดข้อผิดพลาด',
                                      'ไม่สามารถยกเลิกออร์เดอร์ได้: $e',
                                      snackPosition: SnackPosition.TOP,
                                      backgroundColor: Colors.red.shade50,
                                      colorText: Colors.red.shade900,
                                    );
                                  }
                                }
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    Color backgroundColor;
    String text;

    switch (status.toLowerCase()) {
      case 'pending':
        color = Colors.orange.shade800;
        backgroundColor = Colors.orange.shade50;
        text = 'รอดำเนินการ';
        break;
      case 'confirm':
      case 'confirmed':
        color = Colors.green.shade800;
        backgroundColor = Colors.green.shade50;
        text = 'ยืนยันแล้ว';
        break;
      case 'processing':
        color = Colors.blue.shade800;
        backgroundColor = Colors.blue.shade50;
        text = 'กำลังดำเนินการ';
        break;
      case 'completed':
        color = Colors.teal.shade800;
        backgroundColor = Colors.teal.shade50;
        text = 'เสร็จสิ้น';
        break;
      case 'cancel':
      case 'cancelled':
        color = Colors.red.shade800;
        backgroundColor = Colors.red.shade50;
        text = 'ยกเลิก';
        break;
      default:
        color = Colors.grey.shade800;
        backgroundColor = Colors.grey.shade50;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Text(
        text,
        style: GoogleFonts.notoSansThai(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  void _testNotification() {
    try {
      final orderMonitoring = Get.find<OrderMonitoringService>();
      orderMonitoring.testNotification();

      Get.snackbar(
        '🧪 ทดสอบการแจ้งเตือน',
        'ส่งการแจ้งเตือนทดสอบแล้ว',
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.blue.shade100,
        colorText: Colors.blue.shade900,
      );
    } catch (e) {
      Get.snackbar(
        'ข้อผิดพลาด',
        'ไม่สามารถส่งการแจ้งเตือนได้: $e',
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 3),
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
      );
    }
  }
}

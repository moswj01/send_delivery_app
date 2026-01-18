import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
// This screen shows a success message after order creation

class OrderDetailView extends StatelessWidget {
  const OrderDetailView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Read minimal arguments: orderId, status, total
    final args = Get.arguments;
    int? orderId;
    String status = 'pending';
    double? total;

    if (args is int) {
      orderId = args;
    } else if (args is Map) {
      final data = args['data'] ?? args;
      final rawId = data['id'] ?? data['orderId'];
      if (rawId is int) {
        orderId = rawId;
      } else if (rawId != null) {
        orderId = int.tryParse(rawId.toString());
      }
      final rawTotal = data['total'];
      if (rawTotal is num) total = rawTotal.toDouble();
      status = data['status']?.toString() ?? status;
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'ออร์เดอร์สำเร็จ',
          style: GoogleFonts.notoSansThai(
            fontWeight: FontWeight.bold,
            color: Colors.green.shade700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black54),
          onPressed: () => Get.offAllNamed('/main-nav'),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.green.shade400, Colors.green.shade700],
                    ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: const Icon(Icons.check, color: Colors.white, size: 64),
                ),
                const SizedBox(height: 24),
                Text(
                  'สั่งซื้อสำเร็จ!',
                  style: GoogleFonts.notoSansThai(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  'ขอบคุณที่ใช้บริการ กรุณารอไรเดอร์รับออร์เดอร์ของคุณ',
                  style: GoogleFonts.notoSansThai(
                    fontSize: 16,
                    color: Colors.black54,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                Card(
                  elevation: 2,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (orderId != null) ...[
                          Row(
                            children: [
                              const Icon(
                                Icons.receipt_long,
                                color: Colors.blueGrey,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'หมายเลขออร์เดอร์',
                                style: GoogleFonts.notoSansThai(
                                  fontSize: 15,
                                  color: Colors.black54,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '#$orderId',
                                style: GoogleFonts.notoSansThai(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: Colors.orange,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'สถานะ',
                              style: GoogleFonts.notoSansThai(
                                fontSize: 15,
                                color: Colors.black54,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              status,
                              style: GoogleFonts.notoSansThai(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (total != null) ...[
                          Row(
                            children: [
                              const Icon(
                                Icons.payments,
                                color: Colors.teal,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'ยอดชำระ',
                                style: GoogleFonts.notoSansThai(
                                  fontSize: 15,
                                  color: Colors.black54,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '฿${total.toStringAsFixed(0)}',
                                style: GoogleFonts.notoSansThai(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.teal,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    icon: const Icon(Icons.home, color: Colors.white),
                    label: Text(
                      'กลับหน้าแรก',
                      style: GoogleFonts.notoSansThai(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () => Get.offAllNamed('/main-nav'),
                  ),
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

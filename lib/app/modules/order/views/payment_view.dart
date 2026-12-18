import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../services/payment_service.dart';

/// หน้าชำระเงิน — แสดงหลังสร้างออเดอร์
/// ตอนนี้รองรับเฉพาะเงินสด: ลูกค้าชำระกับไรเดอร์เมื่อรับผ้า
/// (ระบบบันทึกรายการเงินสดรอไว้ ให้แอดมิน/สาขายืนยันเมื่อได้รับเงิน)
class PaymentView extends StatefulWidget {
  const PaymentView({super.key});

  @override
  State<PaymentView> createState() => _PaymentViewState();
}

class _PaymentViewState extends State<PaymentView> {
  static const Color _primary = Color(0xFFE5484D);
  static const Color _navy = Color(0xFF142850);

  int? _orderId;
  double _amount = 0;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is Map) {
      final raw = args['orderId'];
      _orderId = raw is int ? raw : int.tryParse('${raw ?? ''}');
      final t = args['total'];
      if (t is num) _amount = t.toDouble();
    }
  }

  void _goSuccess() {
    Get.offNamed(
      '/order-detail',
      arguments: {'status': 'pending', 'total': _amount, 'id': _orderId},
    );
  }

  Future<void> _confirm() async {
    if (_orderId == null) {
      _goSuccess();
      return;
    }
    setState(() => _submitting = true);
    try {
      // บันทึกรายการชำระเงินสด (รอยืนยันเมื่อไรเดอร์เก็บเงิน)
      await PaymentService.submitPayment(
        orderId: _orderId!,
        amount: _amount,
        method: 'cash',
        note: 'ชำระเงินสดกับไรเดอร์',
      );
      Get.snackbar(
        'ยืนยันคำสั่งซื้อแล้ว',
        'กรุณาเตรียมเงินสดชำระกับไรเดอร์เมื่อรับผ้า',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.green.shade100,
        colorText: Colors.green.shade900,
        duration: const Duration(seconds: 3),
      );
      _goSuccess();
    } catch (e) {
      // แม้บันทึกรายการเงินไม่สำเร็จ ออเดอร์ก็ถูกสร้างแล้ว — ไปหน้าสรุปได้
      _goSuccess();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'ชำระเงิน',
          style: GoogleFonts.notoSansThai(
            fontWeight: FontWeight.bold,
            color: _navy,
          ),
        ),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ยอดที่ต้องชำระ
              Container(
                padding: const EdgeInsets.symmetric(vertical: 22),
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      'ยอดที่ต้องชำระ',
                      style: GoogleFonts.notoSansThai(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '฿${_amount.toStringAsFixed(0)}',
                      style: GoogleFonts.notoSansThai(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ช่องทางชำระเงิน — เงินสด
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _primary, width: 1.4),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: _primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.payments,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ชำระเงินสด',
                            style: GoogleFonts.notoSansThai(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: _navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'จ่ายกับไรเดอร์เมื่อรับผ้า',
                            style: GoogleFonts.notoSansThai(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.check_circle, color: _primary, size: 24),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // หมายเหตุ
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE4E7EC)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.orange.shade700, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'ช่องทางโอนเงิน/พร้อมเพย์จะเปิดให้บริการเร็ว ๆ นี้ '
                        'ขณะนี้รับชำระเป็นเงินสดกับไรเดอร์เท่านั้น',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 13,
                          color: Colors.black87,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ปุ่มยืนยัน
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  onPressed: _submitting ? null : _confirm,
                  child: _submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.4,
                          ),
                        )
                      : Text(
                          'ยืนยันคำสั่งซื้อ',
                          style: GoogleFonts.notoSansThai(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

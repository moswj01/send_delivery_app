import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:send/app/modules/home/controllers/home_controller.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:send/app/config/api_config.dart';

class MainTabProfile extends StatelessWidget {
  const MainTabProfile({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Use existing HomeController instance if available
    final controller = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController());

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Obx(() {
        final user = controller.user;

        // Not logged-in: show login call-to-action
        if (user == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'กรุณาเข้าสู่ระบบ',
                  style: GoogleFonts.notoSansThai(fontSize: 16),
                ),
                const SizedBox(height: 12),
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
          );
        }

        // Logged-in layout
        return LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.maxWidth > 600;
            final maxContentWidth = isTablet ? 500.0 : double.infinity;
            final horizontalPad = isTablet ? 32.0 : 0.0;
            final avatarRadius = isTablet ? 60.0 : 44.0;
            final nameFont = isTablet ? 28.0 : 22.0;
            final emailFont = isTablet ? 18.0 : 15.0;

            return Center(
              child: Container(
                constraints: BoxConstraints(maxWidth: maxContentWidth),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                    child: Column(
                      children: [
                        // Profile Header
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            vertical: isTablet ? 48 : 32,
                          ),
                          decoration: const BoxDecoration(color: Colors.white),
                          child: Column(
                            children: [
                              Builder(
                                builder: (_) {
                                  const base =
                                      '${ApiConfig.origin}';
                                  final imageMap =
                                      user['image'] as Map<String, dynamic>?;
                                  final imageUrl =
                                      (imageMap?['url'] as String?) ?? '';
                                  final username =
                                      (user['username'] as String?) ?? '';
                                  final initial = username.isNotEmpty
                                      ? username[0].toUpperCase()
                                      : '?';
                                  return CircleAvatar(
                                    radius: avatarRadius,
                                    backgroundColor: const Color(0xFFFF9090),
                                    backgroundImage: imageUrl.isNotEmpty
                                        ? NetworkImage(base + imageUrl)
                                        : null,
                                    child: imageUrl.isEmpty
                                        ? Text(
                                            initial,
                                            style: GoogleFonts.notoSansThai(
                                              fontSize: avatarRadius * 0.8,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          )
                                        : null,
                                  );
                                },
                              ),
                              SizedBox(height: isTablet ? 24 : 18),
                              Text(
                                (user['username'] as String?) ?? '-',
                                style: GoogleFonts.notoSansThai(
                                  fontSize: nameFont,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: isTablet ? 8 : 4),
                              Text(
                                (user['email'] as String?) ?? '-',
                                style: GoogleFonts.notoSansThai(
                                  fontSize: emailFont,
                                  color: Colors.grey[600],
                                ),
                              ),
                              SizedBox(height: isTablet ? 6 : 4),
                              Text(
                                "เบอร์โทร: ${((user['p_no'] as String?) ?? (user['phone'] as String?) ?? '-')}",
                                style: GoogleFonts.notoSansThai(
                                  fontSize: emailFont,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Support & Account Actions Section
                        Container(
                          padding: const EdgeInsets.all(16),
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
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
                          child: Column(
                            children: [
                              _buildProfileMenuItem(
                                icon: Icons.support_agent_outlined,
                                title: 'ติดต่อเรา',
                                onTap: () async {
                                  const url =
                                      'https://www.facebook.com/profile.php?id=61551896879435';
                                  final uri = Uri.parse(url);
                                  try {
                                    if (await canLaunchUrl(uri)) {
                                      final launched = await launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                      if (!launched) {
                                        await launchUrl(
                                          uri,
                                          mode: LaunchMode.inAppWebView,
                                        );
                                      }
                                    } else {
                                      await launchUrl(
                                        uri,
                                        mode: LaunchMode.inAppWebView,
                                      );
                                    }
                                  } catch (e) {
                                    Get.snackbar(
                                      'ไม่สามารถเปิดลิงก์',
                                      'กรุณาลองใหม่หรือตรวจสอบการเชื่อมต่ออินเทอร์เน็ต',
                                      snackPosition: SnackPosition.TOP,
                                      backgroundColor: Colors.red.shade50,
                                      colorText: Colors.red.shade900,
                                    );
                                  }
                                },
                              ),
                              const Divider(),
                              _buildProfileMenuItem(
                                icon: Icons.lock_reset,
                                title: 'เปลี่ยนรหัสผ่าน',
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      final oldPass = TextEditingController();
                                      final newPass = TextEditingController();
                                      final confirmPass =
                                          TextEditingController();
                                      return AlertDialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                        title: Row(
                                          children: [
                                            Icon(
                                              Icons.lock_reset,
                                              color: const Color(0xFFC11E10),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'เปลี่ยนรหัสผ่าน',
                                              style: GoogleFonts.notoSansThai(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            TextField(
                                              controller: oldPass,
                                              obscureText: true,
                                              decoration: InputDecoration(
                                                labelText: 'รหัสผ่านเดิม',
                                                prefixIcon: Icon(
                                                  Icons.lock_outline,
                                                ),
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            TextField(
                                              controller: newPass,
                                              obscureText: true,
                                              decoration: InputDecoration(
                                                labelText: 'รหัสผ่านใหม่',
                                                prefixIcon: Icon(Icons.vpn_key),
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            TextField(
                                              controller: confirmPass,
                                              obscureText: true,
                                              decoration: InputDecoration(
                                                labelText: 'ยืนยันรหัสผ่านใหม่',
                                                prefixIcon: Icon(
                                                  Icons.check_circle_outline,
                                                ),
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        actionsPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 10,
                                            ),
                                        actions: [
                                          OutlinedButton(
                                            onPressed: () => Get.back(),
                                            style: OutlinedButton.styleFrom(
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              side: BorderSide(
                                                color: Colors.grey.shade300,
                                              ),
                                            ),
                                            child: Text(
                                              'ยกเลิก',
                                              style: GoogleFonts.notoSansThai(),
                                            ),
                                          ),
                                          ElevatedButton(
                                            onPressed: () async {
                                              if (newPass.text !=
                                                  confirmPass.text) {
                                                Get.snackbar(
                                                  'ผิดพลาด',
                                                  'รหัสผ่านใหม่ไม่ตรงกัน',
                                                  backgroundColor:
                                                      Colors.red.shade50,
                                                  colorText:
                                                      Colors.red.shade900,
                                                );
                                                return;
                                              }
                                              final result = await controller
                                                  .resetPassword(
                                                    oldPassword: oldPass.text,
                                                    newPassword: newPass.text,
                                                  );
                                              if (result) {
                                                Get.back();
                                                Get.snackbar(
                                                  'สำเร็จ',
                                                  'เปลี่ยนรหัสผ่านเรียบร้อย',
                                                  backgroundColor:
                                                      Colors.green.shade50,
                                                  colorText:
                                                      Colors.green.shade900,
                                                );
                                              }
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  Colors.blueAccent,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            child: Text(
                                              'ยืนยัน',
                                              style: GoogleFonts.notoSansThai(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                              const Divider(),
                              _buildProfileMenuItem(
                                icon: Icons.phone_android_outlined,
                                title: 'เปลี่ยนเบอร์โทร',
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      final phoneController =
                                          TextEditingController(
                                            text:
                                                (user['p_no'] as String?) ??
                                                (user['phone'] as String?) ??
                                                '',
                                          );
                                      return AlertDialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                        title: Row(
                                          children: [
                                            Icon(
                                              Icons.phone_iphone,
                                              color: const Color(0xFFC11E10),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'เปลี่ยนเบอร์โทร',
                                              style: GoogleFonts.notoSansThai(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                        content: TextField(
                                          controller: phoneController,
                                          keyboardType: TextInputType.phone,
                                          decoration: InputDecoration(
                                            labelText: 'เบอร์โทรใหม่',
                                            prefixIcon: const Icon(
                                              Icons.phone_outlined,
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                        actionsPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 10,
                                            ),
                                        actions: [
                                          OutlinedButton(
                                            onPressed: () => Get.back(),
                                            style: OutlinedButton.styleFrom(
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              side: BorderSide(
                                                color: Colors.grey.shade300,
                                              ),
                                            ),
                                            child: Text(
                                              'ยกเลิก',
                                              style: GoogleFonts.notoSansThai(),
                                            ),
                                          ),
                                          ElevatedButton(
                                            onPressed: () async {
                                              final newPhone = phoneController
                                                  .text
                                                  .trim();
                                              if (newPhone.isEmpty) {
                                                Get.snackbar(
                                                  'ผิดพลาด',
                                                  'กรุณากรอกเบอร์โทรใหม่',
                                                  backgroundColor:
                                                      Colors.red.shade50,
                                                  colorText:
                                                      Colors.red.shade900,
                                                );
                                                return;
                                              }

                                              final updated = await controller
                                                  .updatePhoneNumber(
                                                    newPhone: newPhone,
                                                  );

                                              if (updated) {
                                                Get.back();
                                                Get.snackbar(
                                                  'สำเร็จ',
                                                  'อัปเดตเบอร์โทรเรียบร้อย',
                                                  backgroundColor:
                                                      Colors.green.shade50,
                                                  colorText:
                                                      Colors.green.shade900,
                                                );
                                              }
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  Colors.blueAccent,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            child: Text(
                                              'ยืนยัน',
                                              style: GoogleFonts.notoSansThai(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                              _buildProfileMenuItem(
                                icon: Icons.image_outlined,
                                title: 'อัปเดตรูปโปรไฟล์',
                                onTap: () async {
                                  final result = await controller
                                      .pickAndUploadProfileImage();
                                  if (result) {
                                    Get.snackbar(
                                      'สำเร็จ',
                                      'อัปเดตรูปโปรไฟล์เรียบร้อย',
                                      backgroundColor: Colors.green.shade50,
                                      colorText: Colors.green.shade900,
                                    );
                                  }
                                },
                              ),
                              _buildProfileMenuItem(
                                icon: Icons.privacy_tip_outlined,
                                title: 'นโยบายความเป็นส่วนตัว',
                                onTap: () => launchUrl(
                                  Uri.parse(
                                    'https://www.sendgooddelivery.com/privacy-policy',
                                  ),
                                  mode: LaunchMode.externalApplication,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Account Actions
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 0,
                          ),
                          child: Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  icon: const Icon(
                                    Icons.logout,
                                    color: Colors.red,
                                  ),
                                  label: Text(
                                    'ออกจากระบบ',
                                    style: GoogleFonts.notoSansThai(
                                      fontSize: isTablet ? 20 : 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red,
                                    ),
                                  ),
                                  onPressed: () {
                                    Get.dialog(
                                      AlertDialog(
                                        title: Text(
                                          'ยืนยันการออกจากระบบ',
                                          style: GoogleFonts.notoSansThai(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        content: Text(
                                          'คุณต้องการออกจากระบบใช่หรือไม่?',
                                          style: GoogleFonts.notoSansThai(),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Get.back(),
                                            child: Text(
                                              'ยกเลิก',
                                              style: GoogleFonts.notoSansThai(),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () {
                                              Get.back();
                                              controller.logout();
                                            },
                                            child: Text(
                                              'ออกจากระบบ',
                                              style: GoogleFonts.notoSansThai(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.shade50,
                                    foregroundColor: Colors.red,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  icon: const Icon(
                                    Icons.delete_forever,
                                    color: Colors.red,
                                  ),
                                  label: Text(
                                    'ลบบัญชี',
                                    style: GoogleFonts.notoSansThai(
                                      fontSize: isTablet ? 20 : 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red,
                                    ),
                                  ),
                                  onPressed: () {
                                    Get.dialog(
                                      AlertDialog(
                                        title: Text(
                                          'ยืนยันการลบบัญชี',
                                          style: GoogleFonts.notoSansThai(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.red,
                                          ),
                                        ),
                                        content: Text(
                                          'การลบบัญชีจะเป็นการลบข้อมูลผู้ใช้และไม่สามารถกู้คืนได้\n\nคุณต้องการลบบัญชีนี้หรือไม่?',
                                          style: GoogleFonts.notoSansThai(),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Get.back(),
                                            child: Text(
                                              'ยกเลิก',
                                              style: GoogleFonts.notoSansThai(),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () async {
                                              Get.back();
                                              await controller.deleteAccount();
                                            },
                                            child: Text(
                                              'ลบบัญชี',
                                              style: GoogleFonts.notoSansThai(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                      color: Colors.red.shade200,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }

  // Helper method for profile menu items
  Widget _buildProfileMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.blueGrey),
      title: Text(
        title,
        style: GoogleFonts.notoSansThai(fontWeight: FontWeight.w500),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    );
  }
}
// End of MainTabProfile class
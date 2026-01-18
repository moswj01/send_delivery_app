import 'package:flutter/material.dart';
import 'package:new_version_plus/new_version_plus.dart';

class AppUpdateService {
  AppUpdateService._();

  static Future<void> checkForStoreUpdate(BuildContext context) async {
    try {
      final newVersion = NewVersionPlus(
        androidId: 'com.sendcompany.send_delivery',
        // iOS uses bundle identifier lookup if iOSAppId is not provided.
        // If you prefer, set your App Store ID here.
        // iOSAppId: 'YOUR_APP_STORE_ID',
      );

      final status = await newVersion.getVersionStatus();
      if (status != null && status.canUpdate) {
        // Localized Thai dialog texts
        newVersion.showUpdateDialog(
          context: context,
          versionStatus: status,
          dialogTitle: 'พบเวอร์ชันใหม่',
          dialogText:
              'มีอัปเดตเวอร์ชัน ${status.storeVersion} พร้อมใช้งาน\nกรุณาอัปเดตเพื่อประสบการณ์ที่ดีขึ้น',
          updateButtonText: 'อัปเดต',
          dismissButtonText: 'ภายหลัง',
          allowDismissal: true,
        );
      }
    } catch (e) {
      // Silent fail to avoid disrupting UX
    }
  }
}

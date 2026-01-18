# แก้ไขปัญหา App Store Review 5.1.1 Legal: Privacy - Data Collection and Storage

## ❌ ปัญหาที่พบ

Apple App Store Review Guidelines 5.1.1 - แอปไม่มีการจัดการข้อมูลส่วนบุคคลตามมาตรฐาน

## ✅ การแก้ไขที่ทำ

### 1. 🛡️ เพิ่ม Privacy Usage Descriptions ใน Info.plist

```xml
<key>NSUserTrackingUsageDescription</key>
<string>SENd ขอติดตามกิจกรรมเพื่อปรับปรุงประสบการณ์การใช้งานและให้บริการที่ดีกว่า</string>

<key>NSCameraUsageDescription</key>
<string>SENd ขออนุญาตใช้กล้องเพื่อถ่ายรูปหลักฐานการรับ-ส่งผ้า</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>SENd ขออนุญาตเข้าถึงรูปภาพเพื่ออัปโหลดรูปหลักฐาน</string>

<key>NSContactsUsageDescription</key>
<string>SENd ขออนุญาตเข้าถึงรายชื่อเพื่อแชร์บริการกับเพื่อน</string>
```

### 2. 📄 สร้าง Privacy Policy (PRIVACY_POLICY.md)

- อธิบายการเก็บรวบรวมข้อมูล
- ระบุวัตถุประสงค์การใช้ข้อมูล
- แจ้งสิทธิของผู้ใช้
- ข้อมูลการติดต่อ

### 3. 🔒 สร้าง Privacy Manifest (PrivacyInfo.xcprivacy)

```xml
<key>NSPrivacyCollectedDataTypes</key>
- Location (ตำแหน่ง): สำหรับการจัดส่ง
- ContactInfo (ข้อมูลติดต่อ): สำหรับประสานงาน
- PurchaseHistory (ประวัติการซื้อ): สำหรับบริการ
```

### 4. 📱 กำหนด API Reasons

- **Location Access**: DDA9.1 (App functionality)
- **UserDefaults**: CA92.1 (App functionality)

## 📋 Dependencies ที่ตรวจสอบแล้ว

### ✅ ปลอดภัย - ไม่ส่งข้อมูลออกนอก

- `flutter` - Core framework
- `cupertino_icons` - ไอคอน iOS
- `get` - State management
- `google_fonts` - ฟอนต์
- `intl` - การแสดงวันที่
- `crypto` - การเข้ารหัส
- `hugeicons` - ไอคอน

### ⚠️ ต้องระวัง - อาจเก็บข้อมูล

- `shared_preferences` - เก็บข้อมูลในเครื่อง ✅ (มี Privacy Manifest)
- `google_maps_flutter` - Google Maps API ✅ (มี Usage Description)
- `geolocator` - ตำแหน่ง GPS ✅ (มี Usage Description)
- `flutter_local_notifications` - การแจ้งเตือน ✅ (มี Usage Description)
- `http` - การเชื่อมต่อ API ✅ (HTTPS only)

## 🎯 ขั้นตอนถัดไป - App Store Connect

1. **เข้า App Store Connect**
2. **ไป App Information > Privacy Policy URL**
3. **ใส่ URL**: `https://your-domain.com/privacy-policy`
4. **ไป App Privacy > Data Types**
5. **กำหนด Privacy Practices**:
   - Location → App Functionality
   - Contact Info → App Functionality
   - Purchase History → App Functionality

## ✅ สถานะการแก้ไข

- ✅ Info.plist Privacy Descriptions
- ✅ Privacy Policy เอกสาร
- ✅ Privacy Manifest ไฟล์
- ✅ ตรวจสอบ Dependencies
- ⚠️ ตั้งค่า App Store Connect (ต้องทำต่อ)

## 🚀 Build ใหม่

หลังจากแก้ไขแล้ว ให้:

```bash
flutter clean
flutter pub get
flutter build ios
```

## 📞 หากยังมีปัญหา

หาก Apple ยัง reject อาจต้อง:

1. เพิ่ม Privacy Policy URL จริงบนเว็บ
2. ระบุรายละเอียดใน App Store Connect ให้ครบ
3. อัปโหลดใหม่พร้อม build number ใหม่

---

**Updated**: 16 พฤศจิกายน 2025  
**Status**: ✅ Ready for resubmission

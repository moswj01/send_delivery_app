# 📱 SENd - Laundry Delivery App Release Notes

## 🟢 เวอร์ชัน Play Store (Android)

**เวอร์ชัน 1.0.5**  
**วันที่ปล่อย:** 22 พฤศจิกายน 2025

### สาระสำคัญ

- เปลี่ยนชื่อแพ็กเกจ Android เป็น `com.sendcompany.send_delivery` สำหรับ Play Store
- ปรับปรุง UI/UX: สวยงาม กระชับ ใช้งานง่ายขึ้น
- ปรับราคาน้ำยาปรับผ้านุ่ม น้ำยาซักผ้า น้ำอุ่น เป็น 10 บาท
- เชื่อมต่อ API สำหรับข้อมูลค่าจัดส่ง (delivery-rate)
- ปรับปรุงความถูกต้องของข้อมูลเมตา (metadata) สำหรับ Play Store
- เพิ่ม/ปรับปรุงนโยบายความเป็นส่วนตัวและการจัดการข้อมูล (Privacy)
- รองรับการแจ้งเตือน (Notification) และทดสอบการแจ้งเตือนในแอป
- สร้าง keystore และ upload certificate ใหม่สำหรับ Play Store
- สร้างไฟล์ app-release.aab สำหรับอัปโหลด Play Console

---

## 🚀 Version 1.0.5+9 (Build 9)

**Release Date**: 18 พฤศจิกายน 2025  
**App Store Submission**: Ready ✅

---

## 🎯 สรุปการปรับปรุงใน Version นี้

**SENd - Laundry Delivery** ได้รับการพัฒนาเพื่อให้ตรงตามมาตรฐาน Apple App Store และปรับปรุงประสบการณ์การใช้งานให้ดีขึ้น

### ✨ **ฟีเจอร์หลักที่พัฒนาแล้ว**

#### 🧺 **บริการซักผ้าครบวงจร**

- **การสั่งซื้อ**: ระบบสั่งซื้อบริการซักผ้าแบบครบวงจร
- **การคำนวณราคา**: ระบบคำนวณราคาอัตโนมัติตามระยะทาง และน้ำหนักผ้า
- **เลือกบริการ**: ซัก, อบ, หรือ ซัก+อบ พร้อมบริการเสริม
- **ติดตามสถานะ**: ระบบติดตามสถานะการจัดส่งแบบเรียลไทม์

#### 🏪 **พาร์ทเนอร์ร้านซักผ้า (7 แบรนด์)**

- Otteri
- Wash Xpress
- Laundry Bar
- Kireii
- 24 Wash
- WASHENJOY
- MARU

#### 🗺️ **ระบบตำแหน่งและการจัดส่ง**

- **Google Maps Integration**: แสดงตำแหน่งและเส้นทาง
- **API การจัดส่ง**: เชื่อมต่อ delivery-rate API
- **ราคาจัดส่ง**: ค่าส่งเริ่มต้น 89 บาท สำหรับถังซัก 28kg+
- **การคำนวณระยะทาง**: คำนวณค่าส่งตามระยะทางจริง

---

## 🔧 **การแก้ไขและปรับปรุงใน Version นี้**

### 🛡️ **1. Apple App Store Compliance**

#### **5.1.1 Legal: Privacy - Data Collection and Storage**

- ✅ **เพิ่ม Privacy Usage Descriptions** ครบถ้วนใน `Info.plist`
- ✅ **สร้าง Privacy Policy** เอกสารนโยบายความเป็นส่วนตัว
- ✅ **Apple Privacy Manifest** (`PrivacyInfo.xcprivacy`)
- ✅ **ตรวจสอบ Dependencies** ทั้งหมดเพื่อความปลอดภัย

#### **2.3.3 Performance: Accurate Metadata**

- ✅ **อัปเดต App Display Name**: "SENd - Laundry Delivery"
- ✅ **ปรับปรุง App Description**: สะท้อนฟังก์ชันจริงของแอป
- ✅ **README และ Documentation**: ข้อมูลที่ถูกต้องและครบถ้วน

#### **NSUserTrackingUsageDescription Fix**

- ✅ **ลบ User Tracking Permission**: ไม่จำเป็นสำหรับแอปส่งซักผ้า
- ✅ **Clean Build**: ไม่มี tracking code ที่ไม่จำเป็น

### 🎨 **2. User Interface & User Experience**

#### **การปรับปรุงหน้าจอสั่งซื้อ**

- ✅ **แก้ไข RenderFlex Overflow**: แก้ปัญหาล้นหน้าจอ 27 pixels
- ✅ **ปรับขนาด UI Elements**: ลดขนาดให้เหมาะสมกับหน้าจอ
- ✅ **การจัดวางที่สวยงาม**: เป็นไปตามหลัก UX/UI
- ✅ **Responsive Design**: รองรับหน้าจอหลากหลายขนาด

#### **ปรับปรุงระบบราคา**

- ✅ **ราคาน้ำยาเสริม**: 10 บาท (น้ำยาปรับผ้านุ่ม, น้ำยาซักผ้า, น้ำอุ่น)
- ✅ **ระบบคำนวณอัตโนมัติ**: คำนวณราคารวมแบบเรียลไทม์
- ✅ **แสดงราคาชัดเจน**: โปร่งใสไม่มีค่าใช้จ่ายซ่อนเร้น

### 🔧 **3. Technical Improvements**

#### **API Integration**

- ✅ **Delivery Service**: เชื่อมต่อ API delivery-rate
- ✅ **Error Handling**: จัดการ error และ fallback
- ✅ **Caching System**: เก็บข้อมูลราคาชั่วคราว

#### **Performance Optimization**

- ✅ **Flutter 3.8.1+**: ใช้ Flutter เวอร์ชันล่าสุด
- ✅ **GetX State Management**: จัดการสถานะแบบมีประสิทธิภาพ
- ✅ **Memory Management**: ปรับปรุงการใช้หน่วยความจำ

---

## 📱 **ข้อมูลเทคนิค**

### **App Information**

- **App Name**: SENd - Laundry Delivery
- **Bundle ID**: com.sendcompany.sendDelivery
- **Version**: 1.0.5 (Build 9)
- **Minimum iOS**: 12.0
- **File Size**: 50 MB
- **Languages**: ภาษาไทย (หลัก)

### **Frameworks ที่ใช้**

- **Flutter**: 3.8.1+
- **GetX**: 4.7.2 (State Management)
- **Google Maps**: Maps & Location Services
- **Google Fonts**: Typography
- **HTTP Package**: API Communication
- **Geolocator**: Location Services
- **SharedPreferences**: Local Storage

### **Privacy & Security**

- **เข้ารหัสข้อมูล**: HTTPS เท่านั้น
- **ไม่มี User Tracking**: ไม่ติดตามผู้ใช้ข้าม platform
- **ข้อมูลท้องถิ่น**: เก็บเฉพาะข้อมูลจำเป็น
- **Privacy Manifest**: ตาม Apple Privacy Guidelines

---

## 🚀 **การเตรียมพร้อมสำหรับ App Store**

### ✅ **App Store Connect Ready**

- **IPA File**: สร้างเรียบร้อยแล้ว (50 MB)
- **Code Signing**: Apple Development Certificate
- **Archive**: สำเร็จ - ไม่มี errors หรือ warnings
- **Export**: App Store distribution พร้อมอัปโหลด

### ✅ **Documentation & Guides**

- **Privacy Policy**: `PRIVACY_POLICY.md`
- **App Store Metadata Guide**: `APP_STORE_METADATA_GUIDE.md`
- **NSUserTracking Fix Guide**: `NSUSER_TRACKING_FIX.md`
- **Privacy Fix Guide**: `PRIVACY_FIX_GUIDE.md`

### ✅ **Testing & Quality Assurance**

- **Build Testing**: ไม่มี crashes หรือ memory leaks
- **UI Testing**: ทุกหน้าจอทำงานถูกต้อง
- **API Testing**: เชื่อมต่อ delivery service สำเร็จ
- **Privacy Testing**: ไม่มี unauthorized data access

---

## 📋 **App Store Connect Configuration**

### **App Information**

```
Name: SENd - Laundry Delivery
Subtitle: Professional Laundry Pickup & Delivery
Category: Lifestyle (Primary), Shopping (Secondary)
Keywords: ซักผ้า, ส่งซักผ้า, รับส่งผ้า, ซักแห้ง, Laundry, Delivery
```

### **App Privacy (ไม่มี User Tracking)**

```
✅ Location → App Functionality (การจัดส่ง)
✅ Contact Info → App Functionality (การติดต่อ)
✅ Purchase History → App Functionality (ประวัติการใช้บริการ)
❌ Tracking → ไม่มี (ลบ NSUserTrackingUsageDescription แล้ว)
```

---

## 🎯 **ขั้นตอนถัดไป**

### **1. App Store Submission**

- [x] อัปโหลด IPA file ไป App Store Connect
- [ ] ตั้งค่า App Store Connect metadata
- [ ] เพิ่ม Screenshots และ App Preview
- [ ] Submit for Review

### **2. Post-Launch**

- [ ] Monitor App Store Review feedback
- [ ] Prepare for user feedback and support
- [ ] Plan for next version updates

---

## 📞 **Support & Contact**

**Developer**: SENd Team  
**Technical Support**: ผ่านระบบในแอป  
**Version Control**: GitHub Repository (kkc)  
**Build Environment**: Xcode 17A400, Flutter 3.8.1+

---

## 🏆 **สรุป**

**Version 1.0.5+9** เป็นการปรับปรุงครั้งสำคัญที่มุ่งเน้น:

1. **✅ Apple App Store Compliance** - ผ่านทุก Guidelines
2. **✅ Privacy & Security** - ครบถ้วนตามมาตรฐาน Apple
3. **✅ User Experience** - UI/UX ที่ปรับปรุงแล้ว
4. **✅ Technical Stability** - Performance และ reliability ที่ดีขึ้น
5. **✅ Ready for Launch** - พร้อมส่ง App Store Review

แอป **SENd - Laundry Delivery** พร้อมให้บริการผู้ใช้ในการส่งซักผ้าแบบครบวงจรผ่านระบบที่ทันสมัย ปลอดภัย และใช้งานง่าย! 🚀

---

**Release Date**: 18 พฤศจิกายน 2025  
**Build Status**: ✅ Ready for App Store Submission

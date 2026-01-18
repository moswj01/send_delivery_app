# App Store Metadata Guide - 2.3.3 Performance: Accurate Metadata 📋

## 🎯 Apple Guideline 2.3.3 Requirements

Apple requires that **all app metadata accurately reflects the app's functionality**. This includes:

- App Name
- Description
- Screenshots
- Keywords
- Categories
- Privacy Information

## ✅ ข้อมูลที่แก้ไขแล้ว

### 1. 📱 App Display Name

```xml
<!-- ios/Runner/Info.plist -->
<key>CFBundleDisplayName</key>
<string>SENd - Laundry Delivery</string>
```

**เปลี่ยนจาก**: "SENd" (คลุมเครือ)  
**เป็น**: "SENd - Laundry Delivery" (ชัดเจนว่าเป็นแอปส่งซักผ้า)

### 2. 📄 Project Description

```yaml
# pubspec.yaml
description: "SENd - Professional laundry delivery service platform connecting customers with trusted laundry providers across Thailand. Schedule pickup and delivery with real-time tracking."
```

### 3. 📖 README Documentation

อัปเดตเป็นข้อมูลที่สะท้อนฟังก์ชันจริง:

- ฟีเจอร์หลัก: On-demand laundry, real-time tracking
- พาร์ทเนอร์: Otteri, Wash Xpress, Laundry Bar, etc.
- เทคโนโลยี: Flutter, Google Maps, GetX

## 📝 App Store Connect Metadata ที่ต้องตั้งค่า

### 1. 🏷️ App Information

```
App Name: SENd - Laundry Delivery
Subtitle: Professional Laundry Pickup & Delivery
```

### 2. 📱 App Description (ภาษาไทย)

```
SENd - แพลตฟอร์มส่งซักผ้าครบวงจร

🧺 บริการส่งซักผ้าถึงบ้าน
• จองรับ-ส่งผ้าผ่านแอป
• ติดตามสถานะแบบเรียลไทม์
• เลือกจากร้านซักผ้าชั้นนำ 7 แบรนด์

🏪 พาร์ทเนอร์คุณภาพ
• Otteri • Wash Xpress • Laundry Bar
• Kireii • 24 Wash • WASHENJOY • MARU

💰 ราคาโปร่งใส
• ค่าบริการชัดเจน
• คำนวณค่าส่งอัตโนมัติ
• เพิ่มน้ำยาพิเศษได้

📍 ครอบคลุมกรุงเทพและปริมณฑล
🔔 แจ้งเตือนทุกขั้นตอน
🗺️ แสดงแผนที่และตำแหน่ง
```

### 3. 🎯 Keywords (ภาษาไทย)

```
ซักผ้า, ส่งซักผ้า, รับส่งผ้า, ซักแห้ง, Laundry, Delivery, Otteri, Wash Xpress, บริการซักผ้า, ส่งของ, รับของ
```

### 4. 📂 Categories

```
Primary: Lifestyle
Secondary: Shopping
```

### 5. 📱 App Store Screenshots ที่ต้องมี

#### iPhone Screenshots

1. **หน้าแรก**: แสดงการเลือกบริการซักผ้า
2. **แผนที่**: แสดงตำแหน่งและร้านซักผ้า
3. **สั่งซื้อ**: แสดงการเลือกบริการและราคา
4. **ติดตาม**: แสดงสถานะการจัดส่ง
5. **พาร์ทเนอร์**: แสดงร้านซักผ้าต่าง ๆ

#### iPad Screenshots (ถ้ารองรับ)

- แสดงเลย์เอาต์ที่เหมาะสมกับ iPad

### 6. 🎬 App Preview Video (แนะนำ)

- แสดงการใช้งานจริง 15-30 วินาทีi
- เริ่มจากการเปิดแอป → เลือกบริการ → จองรับส่ง → ติดตาม

## 🚫 สิ่งที่ต้องหลีกเลี่ยงใน Metadata

### ❌ คำที่ไม่เกี่ยวข้อง

- "Game", "Social", "Photo"
- คีย์เวิร์ดแบรนด์คู่แข่ง
- คำสัญญาที่เกินจริง ("Best", "Greatest", "#1")

### ❌ ฟีเจอร์ที่ไม่มีในแอป

- ไม่ควรระบุฟีเจอร์ที่ยังไม่ได้พัฒนา
- ไม่ควรอ้างถึง platform อื่น (Android)

### ❌ ข้อมูลทั่วไป

- หลีกเลี่ยงคำอธิบายแบบ template
- ไม่ใช้คำว่า "New app" หรือ "Flutter project"

## ✅ Checklist ก่อนส่ง Review

### 📱 App Information

- [ ] App Name สะท้อนฟังก์ชันจริง ✅
- [ ] Description อธิบายฟีเจอร์ครบถ้วน
- [ ] Keywords ตรงกับการใช้งาน
- [ ] Categories เหมาะสม

### 🖼️ Visual Assets

- [ ] Screenshots แสดงฟีเจอร์หลัก
- [ ] App Icon สื่อถึงบริการซักผ้า
- [ ] ไม่มีข้อความหรือ UI ผิดพลาด

### 🔒 Privacy & Legal

- [ ] Privacy Policy URL ✅
- [ ] App Privacy settings ✅
- [ ] Usage descriptions ครบถ้วน ✅

### ⚡ Performance

- [ ] Build สำเร็จไม่มี error ✅
- [ ] App เปิดและใช้งานได้ปกติ
- [ ] ไม่มี crash หรือ bug

## 🎯 Expected Outcome

หลังจากแก้ไข metadata ให้ตรงตามข้อกำหนด 2.3.3:

- ✅ ผู้ใช้เข้าใจฟังก์ชันแอปก่อนดาวน์โหลด
- ✅ App Store search แสดงผลที่เกี่ยวข้อง
- ✅ ลดโอกาสถูก reject เรื่อง misleading metadata
- ✅ เพิ่มโอกาส organic discovery

## 🆕 การแก้ไขปัญหา NSUserTrackingUsageDescription

### ❌ ปัญหาที่พบ:

```
Your app contains NSUserTrackingUsageDescription, indicating that it may request permission to track users.
```

### ✅ การแก้ไข:

- **ลบ NSUserTrackingUsageDescription** จาก `ios/Runner/Info.plist`
- **เหตุผล**: SENd เป็นแอปส่งซักผ้า ไม่ต้องการติดตามผู้ใช้ข้ามแอปหรือเว็บไซต์
- **ผลลัพธ์**: ไม่ต้องตั้งค่า "Tracking" ใน App Store Connect

### 🎯 สิ่งที่ต้องทำใน App Store Connect:

- ✅ **ไม่ต้อง** เพิ่ม "Tracking" ใน Data Types
- ✅ **เก็บเฉพาะ**: Location, Contact Info, Purchase History สำหรับ App Functionality
- ✅ **Build ใหม่**: Version 1.0.5+7 พร้อมอัปโหลดแล้ว

---

**Updated**: 16 พฤศจิกายน 2025  
**Status**: ✅ Ready for App Store Connect setup

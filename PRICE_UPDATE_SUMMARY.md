# การปรับราคาบริการเสริม

## สรุปการเปลี่ยนแปลง

ปรับราคาบริการเสริมทั้งสามรายการเป็น 10 บาท:

### ราคาเดิม ➜ ราคาใหม่

- **น้ำยาซักผ้า**: 20 บาท ➜ **10 บาท**
- **น้ำยาปรับผ้านุ่ม**: 40 บาท ➜ **10 บาท**
- **น้ำอุ่น**: 30 บาท ➜ **10 บาท**

## ไฟล์ที่แก้ไข

`lib/app/modules/order/views/create_order_view.dart`

## ส่วนที่แก้ไข

### 1. ฟังก์ชัน calculateTotal()

```dart
// เดิม
if (addDetergent) total += 20;
if (addSoftener) total += 40;
if (useWarmWater) total += 30;

// ใหม่
if (addDetergent) total += 10;
if (addSoftener) total += 10;
if (useWarmWater) total += 10;
```

### 2. ข้อความแสดงใน Confirmation Dialog

```dart
// เดิม
'✓ ผงซักฟอก (+20 บาท)'
'✓ ปรับผ้านุ่ม (+40 บาท)'
'✓ น้ำอุ่น (+30 บาท)'

// ใหม่
'✓ ผงซักฟอก (+10 บาท)'
'✓ ปรับผ้านุ่ม (+10 บาท)'
'✓ น้ำอุ่น (+10 บาท)'
```

### 3. แสดงราคาใน Price Breakdown

```dart
// เดิม
_buildPriceRow('น้ำยาซักผ้า', 20)
_buildPriceRow('ปรับผ้านุ่ม', 40)
_buildPriceRow('ซักน้ำอุ่น', 30)

// ใหม่
_buildPriceRow('น้ำยาซักผ้า', 10)
_buildPriceRow('ปรับผ้านุ่ม', 10)
_buildPriceRow('ซักน้ำอุ่น', 10)
```

### 4. แสดงราคาใน Addon Options UI

```dart
// เดิม
_buildAddonOption(title: 'น้ำยาซักผ้า', price: '20', ...)
_buildAddonOption(title: 'ปรับผ้านุ่ม', price: '40', ...)
_buildAddonOption(title: 'ซักน้ำอุ่น', price: '30', ...)

// ใหม่
_buildAddonOption(title: 'น้ำยาซักผ้า', price: '10', ...)
_buildAddonOption(title: 'ปรับผ้านุ่ม', price: '10', ...)
_buildAddonOption(title: 'ซักน้ำอุ่น', price: '10', ...)
```

## ผลกระทบ

- ราคารวมของคำสั่งซื้อจะลดลงอย่างมีนัยสำคัญ
- ผู้ใช้จะเห็นราคาใหม่ในทุกส่วนของ UI
- การคำนวณราคาจะสอดคล้องกันทั่วทั้งแอปพลิเคชัน

✅ **การปรับราคาสำเร็จแล้ว** - ทุกส่วนที่เกี่ยวข้องได้รับการอัปเดตแล้ว

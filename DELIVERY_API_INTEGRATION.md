# Delivery Rate API Integration

## Overview

การดึงข้อมูลค่าจัดส่งจาก API delivery-rate และการกำหนดกฎการส่งสำหรับถังซัก 28kg+

## API Endpoint

```
GET https://send-strapi.uujiqq.easypanel.host/delivery-rate?machineSize={size}
```

## Expected Response Format

```json
{
  "machineSize": 28,
  "deliveryType": "car",
  "fee": 89,
  "description": "รถยนต์ (ถังซัก 28kg+)"
}
```

## Business Logic

1. **ถังซัก 28kg ขึ้นไป**: ใช้รถยนต์ ค่าส่งเริ่มต้น 89 บาท
2. **ถังซัก 16-27kg**: ใช้รถยนต์ ค่าส่ง 120 บาท
3. **ถังซัก ต่ำกว่า 16kg**: ใช้มอเตอร์ไซค์ ค่าส่ง 49 บาท

## Implementation Features

- ✅ เรียก API delivery-rate เมื่อเปลี่ยนขนาดถัง
- ✅ Cache การตอบกลับเพื่อประสิทธิภาพ
- ✅ Fallback logic หาก API ล้มเหลว
- ✅ แสดงประเภทการส่งและราคาในบัตรเลือกขนาด
- ✅ อัปเดต UI แบบ real-time

## Files Modified

- `lib/app/services/delivery_service.dart` - New service for API calls
- `lib/app/modules/order/views/create_order_view.dart` - Updated UI logic

## Usage in Code

```dart
// Load delivery rate from API
final deliveryRate = await DeliveryService.getDeliveryRate(machineSize);

// Get current delivery fee
final fee = getDeliveryFee(); // Uses API data or fallback

// Get delivery type text
final type = getDeliveryTypeText(); // Returns "รถยนต์" or "มอเตอร์ไซค์"
```

## Error Handling

หาก API delivery-rate ไม่สามารถเข้าถึงได้ ระบบจะใช้กฎเริ่มต้น:

- 28kg+ = 89 บาท (รถยนต์)
- 16-27kg = 120 บาท (รถยนต์)
- <16kg = 49 บาท (มอเตอร์ไซค์)

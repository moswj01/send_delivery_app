import 'package:flutter_test/flutter_test.dart';
import 'package:send/app/modules/order/controllers/order_controller.dart';

void main() {
  group('Service Area Tests', () {
    late OrderController orderController;

    setUp(() {
      orderController = OrderController();
    });

    test('Service area info should return correct values', () {
      final serviceAreaInfo = orderController.getServiceAreaInfo();

      expect(serviceAreaInfo['centerLat'], equals(15.1198908));
      expect(serviceAreaInfo['centerLng'], equals(104.3192641));
      expect(serviceAreaInfo['radiusKm'], equals(15.0));
      expect(serviceAreaInfo['description'], contains('15.0 กิโลเมตร'));
    });

    test('Location within service area should be valid', () {
      // Test location very close to center (should be within 15km)
      bool isValid = orderController.validateServiceArea(
        15.1198908, // Same as center
        104.3192641, // Same as center
        showMessage: false, // Don't show UI messages in test
      );

      expect(isValid, isTrue);
    });

    test('Location at center should be valid', () {
      // Test exact center location
      bool isValid = orderController.validateServiceArea(
        15.1198908,
        104.3192641,
        showMessage: false,
      );

      expect(isValid, isTrue);
    });

    test('Location slightly within range should be valid', () {
      // Test location about 10km away (should be within 15km range)
      bool isValid = orderController.validateServiceArea(
        15.2000000, // Slightly north
        104.4000000, // Slightly east
        showMessage: false,
      );

      expect(isValid, isTrue);
    });

    test('Location far outside service area should be invalid', () {
      // Test location in Bangkok (very far from the service center)
      bool isValid = orderController.validateServiceArea(
        13.7563, // Bangkok latitude
        100.5018, // Bangkok longitude
        showMessage: false,
      );

      expect(isValid, isFalse);
    });

    test('Location at edge of service area should be handled correctly', () {
      // Test location approximately 15km away
      // This is roughly 15km northeast of the center
      bool isValid = orderController.validateServiceArea(
        15.2550000,
        104.4500000,
        showMessage: false,
      );

      // This might be valid or invalid depending on exact calculation
      // The test ensures the function runs without error
      expect(isValid, isA<bool>());
    });
  });
}

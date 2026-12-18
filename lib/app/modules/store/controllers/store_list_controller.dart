import 'package:get/get.dart';
import 'package:send/app/modules/store/models/store_model.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../home/controllers/home_controller.dart';
import 'package:send/app/config/api_config.dart';

class StoreListController extends GetxController {
  var isLoading = false.obs;
  var stores = <Store>[].obs;
  var error = ''.obs;

  fetchStores(int brandId) async {
    isLoading.value = true;
    error.value = '';

    try {
      // Get token from HomeController
      final homeController = Get.find<HomeController>();
      final token = homeController.token.value;

      print('Token available: ${token.isNotEmpty}');
      // Removed print statement for brand as it is no longer used

      // Fetch all stores with explicit brand populate
      final url = Uri.parse('${ApiConfig.api}/stores?populate=*');

      print('Fetching all stores from: $url');

      final res = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      print('Stores response status: ${res.statusCode}');
      print('Stores response body: ${res.body}');

      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body);

        // Handle Strapi v5 response format
        final List data;
        if (jsonBody is Map && jsonBody.containsKey('data')) {
          data = jsonBody['data'] as List? ?? [];
        } else if (jsonBody is List) {
          data = jsonBody;
        } else {
          data = [];
        }

        print('Total stores from API: ${data.length}');

        // Parse all stores
        final allStores = data.map((e) => Store.fromJson(e)).toList();

        // Filter by brand id in app
        if (brandId == 0) {
          stores.value = allStores;
        } else {
          stores.value = allStores
              .where((store) => store.brand.id == brandId)
              .toList();
        }
        print('Filtered ${stores.length} stores for brandId $brandId');
      } else if (res.statusCode == 403) {
        error.value = 'ต้องเข้าสู่ระบบเพื่อดูร้านค้า';
        print('Error: ${error.value}');
      } else {
        error.value =
            'Failed to fetch stores: ${res.statusCode} - ${res.reasonPhrase}';
        print('Error: ${error.value}');
      }
    } catch (e) {
      error.value = 'Network error: $e';
      print('Exception: $e');
    } finally {
      isLoading.value = false;
      update();
    }
  }
}

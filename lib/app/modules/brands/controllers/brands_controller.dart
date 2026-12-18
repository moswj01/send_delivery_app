import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/brand_model.dart';
import '../../home/controllers/home_controller.dart';
import 'package:send/app/config/api_config.dart';

class BrandsController extends GetxController {
  var isLoading = false.obs;
  var brands = <Brand>[].obs;
  var error = ''.obs;

  Future<void> fetchBrands() async {
    isLoading.value = true;
    error.value = '';
    try {
      final url = Uri.parse('${ApiConfig.api}/brands?populate=*');
      final homeController = Get.find<HomeController>();
      final token = homeController.token.value;

      print('Fetching brands from: $url');
      print('Token available: ${token.isNotEmpty}');

      final res = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      print('Brands response status: ${res.statusCode}');
      print('Brands response body: ${res.body}');

      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body);
        final List data = jsonBody is Map && jsonBody.containsKey('data')
            ? (jsonBody['data'] as List? ?? [])
            : [];
        brands.value = data.map((e) => Brand.fromJson(e)).toList();
        print('Loaded ${brands.length} brands');
      } else if (res.statusCode == 403) {
        error.value = 'ต้องเข้าสู่ระบบเพื่อดูแบรนด์';
      } else {
        error.value = 'Failed: ${res.statusCode}';
      }
    } catch (e) {
      error.value = 'Network error: $e';
    } finally {
      isLoading.value = false;
      update();
    }
  }
}

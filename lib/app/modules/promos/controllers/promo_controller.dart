import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/promo_model.dart';
import '../../home/controllers/home_controller.dart';
import 'package:send/app/config/api_config.dart';

class PromoController extends GetxController {
  var promos = <PromoModel>[].obs;
  var isLoading = false.obs;
  var error = ''.obs;

  Future<void> fetchPromos() async {
    isLoading.value = true;
    error.value = '';
    try {
      final url = Uri.parse('${ApiConfig.api}/promotions?populate=*');
      final homeController = Get.find<HomeController>();
      final token = homeController.token.value;

      print('Fetching promos from: $url');
      print('Token available: ${token.isNotEmpty}');

      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      print('Promos response status: ${response.statusCode}');
      print('Promos response body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonBody = json.decode(response.body);
        final List data = jsonBody is Map && jsonBody.containsKey('data')
            ? (jsonBody['data'] as List? ?? [])
            : [];
        promos.value = data.map((e) => PromoModel.fromJson(e)).toList();
        print('Loaded ${promos.length} promos');
      } else if (response.statusCode == 403) {
        error.value = 'ต้องเข้าสู่ระบบเพื่อดูโปรโมชั่น';
      } else {
        error.value = 'เกิดข้อผิดพลาด: ${response.statusCode}';
      }
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }
}

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/banner_model.dart';
import '../../home/controllers/home_controller.dart';
import 'package:send/app/config/api_config.dart';

class BannersController extends GetxController {
  var isLoading = false.obs;
  var banners = <BannerModel>[].obs;
  var error = ''.obs;

  Future<void> fetchBanners() async {
    isLoading.value = true;
    error.value = '';
    try {
      final url = Uri.parse('${ApiConfig.api}/banners?populate=*');
      final homeController = Get.find<HomeController>();
      final token = homeController.token.value;

      print('Fetching banners from: $url');
      print('Token available: ${token.isNotEmpty}');

      final res = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );

      print('Banners response status: ${res.statusCode}');
      print('Banners response body: ${res.body}');

      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body);
        final List data = jsonBody is Map && jsonBody.containsKey('data')
            ? (jsonBody['data'] as List? ?? [])
            : [];
        banners.value = data.map((e) => BannerModel.fromJson(e)).toList();
        print('Loaded ${banners.length} banners');
      } else if (res.statusCode == 403) {
        error.value = 'ต้องเข้าสู่ระบบเพื่อดูแบนเนอร์';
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

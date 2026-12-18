import 'package:get/get.dart';

import '../modules/home/bindings/home_binding.dart';
import '../modules/home/views/home_view.dart';
import '../modules/home/views/main_nav_view.dart';
import '../modules/service/views/service_select_view.dart';
import '../modules/store/bindings/store_list_binding.dart';
import '../modules/store/views/store_list_view.dart';
import '../modules/order/bindings/order_binding.dart';
import '../modules/order/views/create_order_view.dart';
import '../modules/order/views/order_detail_view.dart';
import '../modules/order/views/payment_view.dart';
import '../modules/home/register_view.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const INITIAL = _Paths.HOME;

  static final routes = [
    GetPage(name: _Paths.HOME, page: () => HomeView(), binding: HomeBinding()),
    GetPage(
      name: '/main-nav',
      page: () => const MainNavView(),
      binding: HomeBinding(),
    ),
    GetPage(name: '/service-select', page: () => const ServiceSelectView()),
    GetPage(
      name: '/store-list',
      page: () => StoreListView(
        brandId: Get.arguments['brandId'],
        brandName: Get.arguments['brandName'],
      ),
      binding: StoreListBinding(),
    ),
    GetPage(
      name: '/orders',
      page: () => const CreateOrderView(),
      binding: OrderBinding(),
    ),
    GetPage(
      name: '/order-detail',
      page: () => const OrderDetailView(),
      binding: OrderBinding(),
    ),
    GetPage(
      name: '/payment',
      page: () => const PaymentView(),
      binding: OrderBinding(),
    ),
  ];
}

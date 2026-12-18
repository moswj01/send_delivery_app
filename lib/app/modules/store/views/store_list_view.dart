import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/store_list_controller.dart';
import 'package:send/app/modules/order/views/create_order_view.dart';
import 'package:send/app/modules/store/models/store_model.dart';

enum _ViewMode { list, grid }

class StoreListView extends StatefulWidget {
  final int brandId;
  final String brandName;
  const StoreListView({
    Key? key,
    required this.brandId,
    required this.brandName,
  }) : super(key: key);

  @override
  State<StoreListView> createState() => _StoreListViewState();
}

class _StoreListViewState extends State<StoreListView> {
  late final StoreListController controller;
  Position? _currentPosition;
  String _query = '';
  _ViewMode _mode = _ViewMode.list;

  @override
  void initState() {
    super.initState();
    controller = Get.put(StoreListController());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchStores(widget.brandId);
      _determinePosition();
    });
  }

  Future<void> _determinePosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      if (permission == LocationPermission.deniedForever) return;

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );
      setState(() => _currentPosition = pos);
    } catch (e) {
      // ignore; keep _currentPosition null to show fallback
    }
  }

  void _toggleMode() => setState(
    () => _mode = _mode == _ViewMode.list ? _ViewMode.grid : _ViewMode.list,
  );

  List filteredStores() {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return controller.stores;
    return controller.stores.where((s) {
      final name = s.storeName.toLowerCase();
      final brandName = s.brand.brandName.toLowerCase();

      return name.contains(q) || brandName.contains(q);
    }).toList();
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, color: Colors.black54),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'ค้นหาร้านหรือบริการ',
                        hintStyle: GoogleFonts.notoSansThai(
                          color: Colors.black45,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                      style: GoogleFonts.notoSansThai(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: _toggleMode,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              child: Icon(
                _mode == _ViewMode.list ? Icons.grid_view : Icons.view_list,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _storeCard(BuildContext context, int index, bool isGrid) {
    final s = filteredStores()[index];
    final brandName = s.brand.brandName;
    String? distanceLabel;
    if (_currentPosition != null) {
      final meters = Geolocator.distanceBetween(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        s.lat,
        s.lng,
      );
      if (meters < 1000) {
        distanceLabel = '${meters.toStringAsFixed(0)} ม.'; // meters
      } else {
        distanceLabel = '${(meters / 1000).toStringAsFixed(1)} กม.'; // km
      }
    }

    // compute machine availability

    final hasCoupon = s.cupons.isNotEmpty;

    if (isGrid) {
      return GestureDetector(
        onTap: () async {
          try {
            await Get.to(() => const CreateOrderView(), arguments: s.id);
          } catch (e, st) {
            Get.snackbar(
              'เกิดข้อผิดพลาด',
              e.toString(),
              backgroundColor: Colors.white,
              colorText: Colors.red,
            );
            // ignore: avoid_print
            print('nav error /orders (direct): $e');
            // ignore: avoid_print
            print(st);
          }
        },
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
              ),
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/mcs.png',
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.storeName,
                    style: GoogleFonts.notoSansThai(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    brandName,
                    style: GoogleFonts.notoSansThai(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const SizedBox(height: 0),
                ],
              ),
            ),
            if (hasCoupon)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B6B), Color(0xFFEE5A24)],
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_offer,
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'โปรโมชัน',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: () async {
        try {
          await Get.to(() => const CreateOrderView(), arguments: s.id);
        } catch (e, st) {
          Get.snackbar(
            'เกิดข้อผิดพลาด',
            e.toString(),
            backgroundColor: Colors.white,
            colorText: Colors.red,
          );
          // ignore: avoid_print
          print('nav error /orders (direct): $e');
          // ignore: avoid_print
          print(st);
        }
      },
      child: Stack(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/mcs.png',
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.storeName,
                        style: GoogleFonts.notoSansThai(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.lightBlueAccent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              brandName,
                              style: GoogleFonts.notoSansThai(
                                fontSize: 12,
                                color: Colors.lightBlueAccent,
                              ),
                            ),
                          ),
                          if (hasCoupon) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFF6B6B),
                                    Color(0xFFEE5A24),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.local_offer,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'โปรโมชัน',
                                    style: GoogleFonts.notoSansThai(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            distanceLabel ?? 'ไม่ทราบระยะทาง',
                            style: GoogleFonts.notoSansThai(
                              color: Colors.grey,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (s.machines.isNotEmpty) ...[
                        Text(
                          'เครื่องซัก: ${s.machines.where((m) => m.type == Type.WASH).length} เครื่อง',
                          style: GoogleFonts.notoSansThai(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'ร้านซัก - ${widget.brandName}',
          style: GoogleFonts.notoSansThai(color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value)
                return const Center(child: CircularProgressIndicator());
              if (controller.error.value.isNotEmpty)
                return Center(
                  child: Text(
                    'เกิดข้อผิดพลาด: ${controller.error.value}',
                    style: GoogleFonts.notoSansThai(),
                  ),
                );

              final list = filteredStores();
              if (list.isEmpty)
                return Center(
                  child: Text(
                    'ไม่พบร้านสำหรับคำค้นนี้',
                    style: GoogleFonts.notoSansThai(),
                  ),
                );

              return RefreshIndicator(
                onRefresh: () async => controller.fetchStores(widget.brandId),
                child: _mode == _ViewMode.list
                    ? ListView.separated(
                        key: const ValueKey('list'),
                        padding: const EdgeInsets.only(top: 8, bottom: 16),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (c, i) => _storeCard(c, i, false),
                      )
                    : GridView.builder(
                        key: const ValueKey('grid'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.85,
                            ),
                        itemCount: list.length,
                        itemBuilder: (c, i) => _storeCard(c, i, true),
                      ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

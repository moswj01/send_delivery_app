import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/services.dart';
import './_ad_discount_partner_widgets.dart';
import '../controllers/home_controller.dart';
// import 'package:send/app/modules/store/models/store_model.dart';
import 'package:send/app/modules/store/controllers/store_list_controller.dart';
import 'package:send/app/modules/brands/controllers/brands_controller.dart';
// import 'package:send/app/modules/brands/models/brand_model.dart';
import 'package:send/app/modules/banners/controllers/banners_controller.dart';
import 'package:send/app/modules/promos/controllers/promo_controller.dart';
// import 'package:send/app/modules/banners/models/banner_model.dart';

class MainTabHome extends StatefulWidget {
  const MainTabHome({Key? key}) : super(key: key);

  @override
  State<MainTabHome> createState() => _MainTabHomeState();
}

class _MainTabHomeState extends State<MainTabHome> {
  final homeController = Get.find<HomeController>();
  final storeListController = Get.put(StoreListController());
  final brandsController = Get.put(BrandsController());
  final bannersController = Get.put(BannersController());
  final promoController = Get.put(PromoController(), tag: 'promo');
  bool get isLoggedIn => homeController.user != null;

  bool _showMap = false;
  LatLng? _currentLatLng;
  LatLng? _editingLatLng; // For editing mode
  String _placeName = '';
  // LatLng? _originalLatLng; // For distance check

  @override
  void initState() {
    super.initState();
    // Hide status bar on iOS
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
    _determinePosition();

    // Wait for HomeController token to be loaded before fetching data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Wait a bit for token to be loaded
      Future.delayed(Duration(milliseconds: 500), () {
        // ดึงข้อมูลร้านทั้งหมด (หรือจะ filter ตาม location/เงื่อนไขอื่นก็ได้)
        storeListController.fetchStores(0); // ส่ง 0 เพื่อดึงทั้งหมด
        brandsController.fetchBrands();
        bannersController.fetchBanners();
        promoController.fetchPromos();
      });
    });
  }

  @override
  void dispose() {
    // Restore status bar when leaving this screen
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    if (permission == LocationPermission.deniedForever) return;

    final position = await Geolocator.getCurrentPosition();
    setState(() {
      _currentLatLng = LatLng(position.latitude, position.longitude);

      _editingLatLng = null;
      _placeName =
          '(${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)})';
    });
  }

  // void _onMapTap(LatLng latLng) {
  //   setState(() {
  //     _editingLatLng = latLng;
  //   });
  // }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth > 700;
        final maxContentWidth = isTablet ? 600.0 : double.infinity;
        final horizontalPad = isTablet ? 40.0 : 16.0;
        final bannerHeight = isTablet ? 300.0 : 200.0;
        final cardHeight = isTablet ? 140.0 : 100.0;
        final orderCardWidth = isTablet ? 400.0 : 300.0;
        final promoHeight = isTablet ? 140.0 : 100.0;
        final partnerHeight = isTablet ? 110.0 : 80.0;

        return MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: maxContentWidth),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Banner
                    Obx(() {
                      if (bannersController.isLoading.value) {
                        return Container(
                          width: double.infinity,
                          height: bannerHeight,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (bannersController.error.isNotEmpty) {
                        return Container(
                          width: double.infinity,
                          height: bannerHeight,
                          child: Center(
                            child: Text(
                              'เกิดข้อผิดพลาด: ${bannersController.error}',
                            ),
                          ),
                        );
                      }
                      if (bannersController.banners.isEmpty) {
                        return Container(
                          width: double.infinity,
                          height: bannerHeight,
                          child: Center(child: Text('ไม่มีข้อมูล Banner')),
                        );
                      }
                      return SizedBox(
                        width: double.infinity,
                        height: bannerHeight,
                        child: PageView.builder(
                          itemCount: bannersController.banners.length,
                          itemBuilder: (context, index) {
                            final banner = bannersController.banners[index];
                            final fullImageUrl = banner.imageUrl.startsWith('/')
                                ? 'http://72.60.107.67${banner.imageUrl}'
                                : banner.imageUrl;
                            return Container(
                              decoration: BoxDecoration(
                                image: DecorationImage(
                                  image: NetworkImage(fullImageUrl),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              child:
                                  banner.title != null &&
                                      banner.title!.isNotEmpty
                                  ? Align(
                                      alignment: Alignment.bottomLeft,
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.5),
                                          borderRadius: const BorderRadius.only(
                                            bottomLeft: Radius.circular(16),
                                            bottomRight: Radius.circular(16),
                                          ),
                                        ),
                                        child: Text(
                                          banner.title!,
                                          style: GoogleFonts.notoSansThai(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    )
                                  : null,
                            );
                          },
                        ),
                      );
                    }),

                    // Pin location section
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                      child: Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            isTablet ? 28 : 18,
                          ),
                        ),
                        color: Colors.white,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 28 : 16,
                            vertical: isTablet ? 22 : 12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.redAccent.withOpacity(0.18),
                                          Colors.red.withOpacity(0.10),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.redAccent.withOpacity(
                                            0.12,
                                          ),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    padding: const EdgeInsets.all(12),
                                    child: const Icon(
                                      Icons.place,
                                      color: Colors.redAccent,
                                      size: 32,
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'ตำแหน่งของคุณ',
                                          style: GoogleFonts.notoSansThai(
                                            fontWeight: FontWeight.bold,
                                            fontSize: isTablet ? 18 : 14,
                                            color: Colors.redAccent,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _placeName.isNotEmpty
                                              ? _placeName
                                              : 'กำลังค้นหาตำแหน่ง...',
                                          style: GoogleFonts.notoSansThai(
                                            fontWeight: FontWeight.w600,
                                            fontSize: isTablet ? 15 : 12,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: Colors.redAccent,
                                        width: 1.2,
                                      ),
                                      backgroundColor: Colors.redAccent
                                          .withOpacity(0.07),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isTablet ? 18 : 10,
                                        vertical: isTablet ? 12 : 8,
                                      ),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _showMap = true;
                                        _editingLatLng = _currentLatLng;
                                      });
                                    },
                                    icon: const Icon(
                                      Icons.edit_location_alt,
                                      color: Colors.redAccent,
                                      size: 22,
                                    ),
                                    label: Text(
                                      'แก้ไขที่อยู่',
                                      style: GoogleFonts.notoSansThai(
                                        fontWeight: FontWeight.bold,
                                        fontSize: isTablet ? 15 : 13,
                                        color: Colors.redAccent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_showMap && _editingLatLng != null)
                                Column(
                                  children: [
                                    const SizedBox(height: 18),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        isTablet ? 28 : 18,
                                      ),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: Colors.redAccent.withOpacity(
                                              0.22,
                                            ),
                                            width: 2.2,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            isTablet ? 28 : 18,
                                          ),
                                        ),
                                        height: isTablet ? 320 : 210,
                                        child: GoogleMap(
                                          key: UniqueKey(),
                                          initialCameraPosition: CameraPosition(
                                            target: _editingLatLng!,
                                            zoom: 16,
                                          ),
                                          myLocationEnabled: true,
                                          myLocationButtonEnabled: false,
                                          markers: {
                                            Marker(
                                              markerId: const MarkerId('edit'),
                                              position: _editingLatLng!,
                                              draggable: true,
                                              icon:
                                                  BitmapDescriptor.defaultMarkerWithHue(
                                                    BitmapDescriptor.hueRed,
                                                  ),
                                              onDragEnd: (latLng) {
                                                setState(() {
                                                  _editingLatLng = latLng;
                                                });
                                              },
                                            ),
                                          },
                                          onTap: (latLng) {
                                            setState(() {
                                              _editingLatLng = latLng;
                                            });
                                          },
                                          zoomControlsEnabled: false,
                                          liteModeEnabled: false,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        OutlinedButton(
                                          onPressed: () {
                                            setState(() {
                                              _showMap = false;
                                              _editingLatLng = null;
                                            });
                                          },
                                          style: OutlinedButton.styleFrom(
                                            side: BorderSide(
                                              color: Colors.grey.shade400,
                                              width: 1.1,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: isTablet ? 16 : 10,
                                              vertical: isTablet ? 10 : 7,
                                            ),
                                          ),
                                          child: Text(
                                            'ยกเลิก',
                                            style: GoogleFonts.notoSansThai(
                                              fontSize: isTablet ? 15 : 13,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        ElevatedButton.icon(
                                          icon: const Icon(
                                            Icons.check_circle,
                                            color: Colors.white,
                                            size: 22,
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.redAccent,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: isTablet ? 22 : 14,
                                              vertical: isTablet ? 12 : 8,
                                            ),
                                          ),
                                          onPressed: () async {
                                            if (_editingLatLng == null ||
                                                _currentLatLng == null)
                                              return;
                                            final double distance =
                                                Geolocator.distanceBetween(
                                                  _currentLatLng!.latitude,
                                                  _currentLatLng!.longitude,
                                                  _editingLatLng!.latitude,
                                                  _editingLatLng!.longitude,
                                                );
                                            if (distance > 500) {
                                              final confirm = await showDialog<bool>(
                                                context: context,
                                                builder: (context) => AlertDialog(
                                                  title: Row(
                                                    children: [
                                                      const Icon(
                                                        Icons
                                                            .warning_amber_rounded,
                                                        color: Colors.orange,
                                                        size: 30,
                                                      ),
                                                      const SizedBox(width: 10),
                                                      Text(
                                                        'ยืนยันตำแหน่งใหม่',
                                                        style:
                                                            GoogleFonts.notoSansThai(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              fontSize: isTablet
                                                                  ? 18
                                                                  : 15,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                  content: Text(
                                                    'ตำแหน่งที่เลือกห่างจากตำแหน่งปัจจุบันมากกว่า 500 เมตร\nคุณต้องการใช้ตำแหน่งนี้หรือไม่?',
                                                    style:
                                                        GoogleFonts.notoSansThai(
                                                          fontSize: isTablet
                                                              ? 16
                                                              : 13,
                                                        ),
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            context,
                                                          ).pop(false),
                                                      child: Text(
                                                        'ไม่ใช้',
                                                        style:
                                                            GoogleFonts.notoSansThai(
                                                              fontSize: isTablet
                                                                  ? 15
                                                                  : 13,
                                                            ),
                                                      ),
                                                    ),
                                                    ElevatedButton(
                                                      style:
                                                          ElevatedButton.styleFrom(
                                                            backgroundColor:
                                                                Colors
                                                                    .redAccent,
                                                          ),
                                                      onPressed: () =>
                                                          Navigator.of(
                                                            context,
                                                          ).pop(true),
                                                      child: Text(
                                                        'ใช้ตำแหน่งนี้',
                                                        style:
                                                            GoogleFonts.notoSansThai(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color:
                                                                  Colors.white,
                                                              fontSize: isTablet
                                                                  ? 15
                                                                  : 13,
                                                            ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                              if (confirm != true) return;
                                            }
                                            setState(() {
                                              _currentLatLng = _editingLatLng;
                                              _placeName =
                                                  '(${_editingLatLng!.latitude.toStringAsFixed(5)}, ${_editingLatLng!.longitude.toStringAsFixed(5)})';
                                              _showMap = false;
                                              _editingLatLng = null;
                                            });
                                          },
                                          label: Text(
                                            'ตกลง',
                                            style: GoogleFonts.notoSansThai(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                              fontSize: isTablet ? 15 : 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Card Service
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                      child: Material(
                        borderRadius: BorderRadius.circular(isTablet ? 24 : 16),
                        child: InkWell(
                          onTap: () {
                            if (isLoggedIn) {
                              Get.toNamed('/service-select');
                            } else {
                              Get.dialog(
                                AlertDialog(
                                  title: Text(
                                    'กรุณาเข้าสู่ระบบ',
                                    style: GoogleFonts.notoSansThai(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  content: Text(
                                    'โปรดเข้าสู่ระบบเพื่อใช้บริการสั่งซักผ้า',
                                    style: GoogleFonts.notoSansThai(),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Get.toNamed('/home'),
                                      child: Text(
                                        'ยกเลิก',
                                        style: GoogleFonts.notoSansThai(),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Get.back();
                                        Get.offAllNamed('/home');
                                      },
                                      child: Text(
                                        'เข้าสู่ระบบ',
                                        style: GoogleFonts.notoSansThai(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                          },
                          child: Container(
                            width: double.infinity,
                            height: cardHeight,
                            decoration: BoxDecoration(
                              image: DecorationImage(
                                image: AssetImage('assets/sevice1.png'),
                                fit: BoxFit.fill,
                              ),
                              borderRadius: BorderRadius.circular(
                                isTablet ? 24 : 16,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: isTablet ? 36 : 24),
                    // Order Progress Section
                    Obx(() {
                      final inProgressOrders = homeController.orders.where((
                        order,
                      ) {
                        final status = order.orderStatus.toLowerCase();
                        return status == 'pending' ||
                            status == 'confirmed' ||
                            status == 'processing';
                      }).toList();

                      if (inProgressOrders.isEmpty) {
                        return const SizedBox.shrink();
                      }

                      return Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPad,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ออเดอร์ของคุณ',
                              style: GoogleFonts.notoSansThai(
                                fontSize: isTablet ? 22 : 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: isTablet ? 18 : 12),
                            SizedBox(
                              height: isTablet ? 240 : 180,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: inProgressOrders.length,
                                separatorBuilder: (context, index) =>
                                    SizedBox(width: isTablet ? 20 : 12),
                                itemBuilder: (context, index) {
                                  final order = inProgressOrders[index];
                                  return Container(
                                    width: orderCardWidth,
                                    padding: EdgeInsets.all(isTablet ? 24 : 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(
                                        isTablet ? 20 : 12,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.08),
                                          blurRadius: 14,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'คำสั่งซื้อ #${order.id}',
                                                style: GoogleFonts.notoSansThai(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: isTablet ? 20 : 16,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            SizedBox(width: isTablet ? 14 : 8),
                                            _buildStatusChip(order.orderStatus),
                                          ],
                                        ),
                                        SizedBox(height: isTablet ? 24 : 16),
                                        Expanded(
                                          child: _buildOrderProgressSteps(
                                            order.orderStatus,
                                          ),
                                        ),
                                        SizedBox(height: isTablet ? 18 : 12),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.attach_money,
                                              size: isTablet ? 24 : 18,
                                              color: Colors.green[600],
                                            ),
                                            SizedBox(width: isTablet ? 14 : 8),
                                            Expanded(
                                              child: Text(
                                                'ราคารวม: ฿${order.totalAmount}',
                                                style: GoogleFonts.notoSansThai(
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.green[600],
                                                  fontSize: isTablet ? 16 : 13,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    SizedBox(height: isTablet ? 36 : 24),
                    // โปรโมชันจาก API
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'โปรโมชัน',
                            style: GoogleFonts.notoSansThai(
                              fontSize: isTablet ? 22 : 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: isTablet ? 14 : 8),
                          Obx(() {
                            if (promoController.isLoading.value) {
                              return SizedBox(
                                height: promoHeight,
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            if (promoController.error.isNotEmpty) {
                              return SizedBox(
                                height: promoHeight,
                                child: Center(
                                  child: Text(
                                    'เกิดข้อผิดพลาด: ${promoController.error}',
                                  ),
                                ),
                              );
                            }
                            if (promoController.promos.isEmpty) {
                              return SizedBox(
                                height: promoHeight,
                                child: Center(child: Text('ไม่มีโปรโมชัน')),
                              );
                            }
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: SizedBox(
                                height: promoHeight,
                                child: PageView.builder(
                                  controller: PageController(
                                    viewportFraction: isTablet ? 0.6 : 0.8,
                                  ),
                                  itemCount: promoController.promos.length,
                                  itemBuilder: (context, index) {
                                    final promo = promoController.promos[index];
                                    final imgUrl = promo.images.isNotEmpty
                                        ? (promo.images[0].url.startsWith('/')
                                              ? 'http://72.60.107.67${promo.images[0].url}'
                                              : promo.images[0].url)
                                        : null;
                                    return Container(
                                      margin: EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          isTablet ? 20 : 14,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.08,
                                            ),
                                            blurRadius: 10,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                        color: Colors.white,
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          isTablet ? 20 : 14,
                                        ),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            if (imgUrl != null)
                                              Image.network(
                                                imgUrl,
                                                fit: BoxFit.cover,
                                                width: double.infinity,
                                                height: double.infinity,
                                                errorBuilder: (c, e, s) =>
                                                    Container(
                                                      color:
                                                          Colors.grey.shade200,
                                                      child: Icon(
                                                        Icons.image,
                                                        color: Colors.grey,
                                                        size: 40,
                                                      ),
                                                    ),
                                              ),
                                            Align(
                                              alignment: Alignment.bottomLeft,
                                              child: Container(
                                                width: double.infinity,
                                                padding: const EdgeInsets.all(
                                                  10,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withOpacity(0.55),
                                                  borderRadius:
                                                      BorderRadius.only(
                                                        bottomLeft:
                                                            Radius.circular(
                                                              isTablet
                                                                  ? 20
                                                                  : 14,
                                                            ),
                                                        bottomRight:
                                                            Radius.circular(
                                                              isTablet
                                                                  ? 20
                                                                  : 14,
                                                            ),
                                                      ),
                                                ),
                                                child: Text(
                                                  promo.description,
                                                  style:
                                                      GoogleFonts.notoSansThai(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: isTablet
                                                            ? 15
                                                            : 12,
                                                      ),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    SizedBox(height: isTablet ? 36 : 24),
                    // พาร์ทเนอร์
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ร้านสะดวกซัก',
                            style: GoogleFonts.notoSansThai(
                              fontSize: isTablet ? 22 : 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: isTablet ? 14 : 8),
                          Obx(() {
                            if (brandsController.isLoading.value) {
                              return Center(child: CircularProgressIndicator());
                            }
                            if (brandsController.error.isNotEmpty) {
                              return Center(
                                child: Text(
                                  'เกิดข้อผิดพลาด: ${brandsController.error}',
                                ),
                              );
                            }
                            return SizedBox(
                              height: partnerHeight,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: brandsController.brands
                                    .map(
                                      (brand) => PartnerCard(
                                        image: brand.brandImg.isNotEmpty
                                            ? brand.brandImg[0].url
                                            : '',
                                        name: brand.brandName,
                                      ),
                                    )
                                    .toList(),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    SizedBox(height: isTablet ? 36 : 24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    // End of build method
  }

  Widget _buildStatusChip(String status) {
    Color color;
    Color backgroundColor;
    String text;

    switch (status.toLowerCase()) {
      case 'pending':
        color = Colors.orange.shade800;
        backgroundColor = Colors.orange.shade50;
        text = 'รอดำเนินการ';
        break;
      case 'confirmed':
        color = Colors.green.shade800;
        backgroundColor = Colors.green.shade50;
        text = 'ยืนยันแล้ว';
        break;
      case 'processing':
        color = Colors.blue.shade800;
        backgroundColor = Colors.blue.shade50;
        text = 'กำลังดำเนินการ';
        break;
      case 'completed':
        color = Colors.teal.shade800;
        backgroundColor = Colors.teal.shade50;
        text = 'เสร็จสิ้น';
        break;
      case 'cancel':
        color = Colors.red.shade800;
        backgroundColor = Colors.red.shade50;
        text = 'ยกเลิก';
        break;
      default:
        color = Colors.grey.shade800;
        backgroundColor = Colors.grey.shade50;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Text(
        text,
        style: GoogleFonts.notoSansThai(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildOrderProgressSteps(String status) {
    final steps = [
      {'title': 'รอดำเนินการ', 'status': 'pending', 'icon': Icons.pending},
      {
        'title': 'ยืนยันแล้ว',
        'status': 'confirmed',
        'icon': Icons.check_circle,
      },
      {
        'title': 'กำลังดำเนินการ',
        'status': 'processing',
        'icon': Icons.autorenew,
      },
      {'title': 'เสร็จสิ้น', 'status': 'completed', 'icon': Icons.done_all},
    ];

    int currentStepIndex = 0;
    switch (status.toLowerCase()) {
      case 'pending':
        currentStepIndex = 0;
        break;
      case 'confirmed':
        currentStepIndex = 1;
        break;
      case 'processing':
        currentStepIndex = 2;
        break;
      case 'completed':
        currentStepIndex = 3;
        break;
      default:
        currentStepIndex = 0;
    }

    return Column(
      children: [
        Row(
          children: List.generate(steps.length, (index) {
            final isActive = index <= currentStepIndex;
            final isCurrentStep = index == currentStepIndex;

            return Expanded(
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isActive
                          ? Colors.blue.shade600
                          : Colors.grey.shade300,
                      boxShadow: isCurrentStep
                          ? [
                              BoxShadow(
                                color: Colors.blue.shade200,
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: Icon(
                        isActive
                            ? steps[index]['icon'] as IconData
                            : steps[index]['icon'] as IconData,
                        color: isActive ? Colors.white : Colors.grey.shade600,
                        size: 18,
                      ),
                    ),
                  ),
                  if (index < steps.length - 1)
                    Expanded(
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.blue.shade600
                              : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        Row(
          children: List.generate(steps.length, (index) {
            final isActive = index <= currentStepIndex;
            final isCurrentStep = index == currentStepIndex;

            return Expanded(
              child: Text(
                steps[index]['title'] as String,
                style: GoogleFonts.notoSansThai(
                  fontSize: 9,
                  color: isCurrentStep
                      ? Colors.blue.shade700
                      : isActive
                      ? Colors.blue.shade600
                      : Colors.grey.shade500,
                  fontWeight: isCurrentStep
                      ? FontWeight.bold
                      : isActive
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }),
        ),
      ],
    );
  }
}

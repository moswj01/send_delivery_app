import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:send/app/modules/store/views/store_list_view.dart';
import 'package:send/app/config/api_config.dart';

class ServiceSelectView extends StatefulWidget {
  const ServiceSelectView({Key? key}) : super(key: key);

  @override
  State<ServiceSelectView> createState() => _ServiceSelectViewState();
}

class _ServiceSelectViewState extends State<ServiceSelectView> {
  Position? _currentPosition;
  bool _locationDenied = false;
  late Future<List<_Brand>> _brandsFuture;

  @override
  void initState() {
    super.initState();
    _requestLocationPermission();
    _brandsFuture = _fetchBrands();
  }

  Future<void> _requestLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _locationDenied = true);
      return;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _locationDenied = true);
        return;
      }
    }
    Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high)
        .then((pos) {
          setState(() {
            _currentPosition = pos;
            _locationDenied = false;
          });
        })
        .catchError((e) {
          setState(() => _locationDenied = true);
        });
  }

  /// ดึง brand IDs ที่มี store ซึ่งมี cupons (ผ่าน stores API ที่ populate ทุก relation)
  Future<Set<int>> _fetchBrandIdsWithCoupons() async {
    final brandIds = <int>{};
    try {
      const String baseUrl = '${ApiConfig.origin}';
      // populate=* จะ populate ทุก first-level relation รวมถึง cupons และ brand
      final uri = Uri.parse(
        '$baseUrl/api/stores?populate=*&pagination[pageSize]=100',
      );
      final headers = await _buildHeaders();
      final res = await http.get(uri, headers: headers);
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final storeList = (data is Map && data['data'] is List)
            ? (data['data'] as List)
            : [];
        for (final store in storeList) {
          final attrs =
              (store is Map ? (store['attributes'] ?? store) : {}) as Map;

          // Check if this store has cupons
          final cupons = attrs['cupons'];
          bool hasCupons = false;
          if (cupons is List && cupons.isNotEmpty) {
            hasCupons = true;
          } else if (cupons is Map &&
              cupons['data'] is List &&
              (cupons['data'] as List).isNotEmpty) {
            hasCupons = true;
          }

          if (!hasCupons) continue;

          // Extract brand id from this store
          final brand = attrs['brand'];
          int? bId;
          if (brand is Map) {
            // Strapi v5: { data: { id, attributes: {...} } } or direct { id, ... }
            final bData = brand['data'];
            if (bData is Map) {
              bId = bData['id'] is int
                  ? bData['id']
                  : int.tryParse(bData['id']?.toString() ?? '');
            } else {
              bId = brand['id'] is int
                  ? brand['id']
                  : int.tryParse(brand['id']?.toString() ?? '');
            }
          } else if (brand is int) {
            bId = brand;
          }
          if (bId != null && bId > 0) brandIds.add(bId);
        }
      }
      print('Brand IDs with coupons: $brandIds');
    } catch (e) {
      print('Error fetching coupon brand IDs: $e');
    }
    return brandIds;
  }

  Future<List<_Brand>> _fetchBrands() async {
    try {
      const String baseUrl = '${ApiConfig.origin}';
      final headers = await _buildHeaders();

      // Fetch brands and coupon data in parallel
      final brandUri = Uri.parse('$baseUrl/api/brands?populate=*');
      final results = await Future.wait([
        http.get(brandUri, headers: headers),
        _fetchBrandIdsWithCoupons(),
      ]);
      final res = results[0] as http.Response;
      final couponBrandIds = results[1] as Set<int>;

      print('Brands response status: ${res.statusCode}');

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        // Strapi v5: {data: [{id, attributes: {...}}, ...]}
        final list = (data is Map && data['data'] is List)
            ? (data['data'] as List)
            : [];

        print('Found ${list.length} brands');

        return list.map<_Brand>((e) {
          final map = (e as Map? ?? {});
          final attributes = map['attributes'] ?? map;

          // Id and Name from API
          final id = map['id'] is int
              ? map['id']
              : int.tryParse(map['id']?.toString() ?? '') ?? 0;
          final name = attributes['brand_name']?.toString() ?? 'Unnamed';

          // Image from logo array (Strapi v5 uses 'logo' not 'brand_img')
          String? image;
          final logos = attributes['logo'];
          if (logos is List && logos.isNotEmpty) {
            final first = logos.first;
            if (first is Map) {
              // Try to get thumbnail first, then small, then full
              final formats = first['formats'];
              if (formats is Map) {
                final thumb = formats['thumbnail'];
                if (thumb is Map && thumb['url'] != null) {
                  image = thumb['url']?.toString();
                } else {
                  final small = formats['small'];
                  if (small is Map && small['url'] != null) {
                    image = small['url']?.toString();
                  }
                }
              }
              // Fallback to direct url
              image ??= first['url']?.toString();
            }
          }

          // Prepend base URL if relative path
          if (image != null && image.isNotEmpty && image.startsWith('/')) {
            image = '$baseUrl$image';
          }

          // Check coupon from pre-fetched data
          final hasCoupon = couponBrandIds.contains(id);

          print('Brand: $name, Image: $image, HasCoupon: $hasCoupon');

          return _Brand(
            id: id,
            name: name,
            imageUrl: image,
            hasCoupon: hasCoupon,
          );
        }).toList();
      } else if (res.statusCode == 403) {
        print('Access denied (403) - authentication required');
      }
    } catch (e) {
      print('Error fetching brands: $e');
    }
    return [];
  }

  Future<Map<String, String>> _buildHeaders() async {
    // Basic headers; add Authorization if token is available
    final headers = <String, String>{'Accept': 'application/json'};
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
        // Safe debug: show token presence and first 10 chars
      }
    } catch (_) {}
    return headers;
  }

  String? _extractStrapiImageUrl(Map attrs) {
    // Common Strapi media patterns: logo.url, logo.data.attributes.url, image.url
    dynamic logo = attrs['logo'] ?? attrs['image'] ?? attrs['thumbnail'];
    if (logo == null) return attrs['image_url']?.toString();
    if (logo is Map) {
      // Direct url
      final direct = logo['url']?.toString();
      if (direct != null && direct.isNotEmpty) return direct;
      // data.attributes.url
      final data = logo['data'];
      if (data is Map) {
        final attributes = data['attributes'];
        if (attributes is Map) {
          final u = attributes['url']?.toString();
          if (u != null && u.isNotEmpty) return u;
        }
      }
    }
    return null;
  }

  Widget _buildBrandGrid(List<_Brand> brands) {
    if (brands.isEmpty) {
      return Center(
        child: Text(
          'ไม่พบแบรนด์จากระบบ',
          style: GoogleFonts.notoSansThai(fontSize: 16, color: Colors.black54),
        ),
      );
    }
    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 20,
      crossAxisSpacing: 20,
      childAspectRatio: 0.95,
      children: brands.map((brand) {
        return Stack(
          children: [
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              elevation: 5,
              shadowColor: Colors.black.withOpacity(0.10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                splashColor: Colors.blue.withOpacity(0.15),
                highlightColor: Colors.blue.withOpacity(0.08),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StoreListView(
                        brandId: brand.id,
                        brandName: brand.name,
                      ),
                    ),
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: double.infinity,
                              color: Colors.grey[100],
                              child:
                                  brand.imageUrl == null ||
                                      brand.imageUrl!.isEmpty
                                  ? Center(
                                      child: Text(
                                        brand.name,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.notoSansThai(
                                          fontSize: 13,
                                          color: Colors.black87,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    )
                                  : Image.network(
                                      brand.imageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Center(
                                        child: Text(
                                          brand.name,
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.notoSansThai(
                                            fontSize: 13,
                                            color: Colors.black87,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Promotion badge
            if (brand.hasCoupon)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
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
                        color: Colors.white,
                        size: 10,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        'โปร',
                        style: GoogleFonts.notoSansThai(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'เลือกร้านค้า',
          style: GoogleFonts.notoSansThai(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          Container(
            height: 200,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
              child: _locationDenied
                  ? Center(
                      child: Text(
                        'กรุณาอนุญาตเข้าถึงตำแหน่ง',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 16,
                          color: Colors.redAccent,
                        ),
                      ),
                    )
                  : (_currentPosition == null)
                  ? Center(child: CircularProgressIndicator())
                  : GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: LatLng(
                          _currentPosition!.latitude,
                          _currentPosition!.longitude,
                        ),
                        zoom: 14,
                      ),
                      myLocationEnabled: true,
                      myLocationButtonEnabled: true,
                      zoomControlsEnabled: false,
                      onMapCreated: (controller) {},
                    ),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FutureBuilder<List<_Brand>>(
                future: _brandsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'เกิดข้อผิดพลาดในการโหลดแบรนด์',
                        style: GoogleFonts.notoSansThai(
                          fontSize: 16,
                          color: Colors.redAccent,
                        ),
                      ),
                    );
                  }
                  final brands = snapshot.data ?? [];
                  return _buildBrandGrid(brands);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Brand {
  final int id;
  final String name;
  final String? imageUrl;
  final bool hasCoupon;
  _Brand({
    required this.id,
    required this.name,
    this.imageUrl,
    this.hasCoupon = false,
  });
}

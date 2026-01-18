import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:send/app/modules/store/views/store_list_view.dart';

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

  Future<List<_Brand>> _fetchBrands() async {
    try {
      const String baseUrl = 'http://72.60.107.67';
      final uri = Uri.parse('$baseUrl/api/brands?populate=*');
      final headers = await _buildHeaders();

      print('Fetching brands from: $uri');

      final res = await http.get(uri, headers: headers);

      print('Brands response status: ${res.statusCode}');
      print('Brands response body: ${res.body}');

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

          print('Brand: $name, Image: $image');

          return _Brand(id: id, name: name, imageUrl: image);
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
        return Material(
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
                  builder: (_) =>
                      StoreListView(brandId: brand.id, brandName: brand.name),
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
                              brand.imageUrl == null || brand.imageUrl!.isEmpty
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
  _Brand({required this.id, required this.name, this.imageUrl});
}

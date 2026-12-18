/// Returns a list of stores filtered by the given brandId
import 'dart:convert';

/// Returns a list of stores filtered by the given brandId
List<Store> filterStoresByBrand(List<Store> stores, int brandId) {
  return stores.where((store) => store.brand.id == brandId).toList();
}
// To parse this JSON data, do
//
//     final store = storeFromJson(jsonString);

List<Store> storeFromJson(String str) =>
    List<Store>.from(json.decode(str).map((x) => Store.fromJson(x)));

String storeToJson(List<Store> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

int parseInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

double parseDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

class Store {
  int id;
  String storeName;
  double lat;
  double lng;
  DateTime publishedAt;
  DateTime createdAt;
  DateTime updatedAt;
  Brand brand;
  List<Machine> machines;
  List<Map<String, dynamic>> cupons;

  Store({
    required this.id,
    required this.storeName,
    required this.lat,
    required this.lng,
    required this.publishedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.brand,
    required this.machines,
    this.cupons = const [],
  });

  factory Store.fromJson(Map<String, dynamic> json) {
    // Strapi v5 format: { id, attributes: {...} }
    final Map<String, dynamic> attributes;
    final int storeId;

    if (json.containsKey('attributes')) {
      // Strapi v5 format
      attributes = json['attributes'] as Map<String, dynamic>;
      storeId = parseInt(json['id']);
    } else {
      // Legacy format or flat structure
      attributes = json;
      storeId = parseInt(json['id']);
    }

    // Debug: Check brand field
    print('Store attributes["brand"]: ${attributes["brand"]}');

    // Parse brand with proper Strapi v5 handling
    Brand parsedBrand;
    if (attributes["brand"] != null) {
      final brandData = attributes["brand"];

      if (brandData is Map) {
        // Check for Strapi v5 nested format: { data: { id, attributes: {...} } }
        if (brandData.containsKey('data') && brandData['data'] != null) {
          if (brandData['data'] is Map) {
            parsedBrand = Brand.fromJson(brandData['data']);
          } else {
            print('WARNING: brand.data is not a Map');
            parsedBrand = Brand.empty();
          }
        } else {
          // Direct brand object without 'data' wrapper
          parsedBrand = Brand.fromJson(Map<String, dynamic>.from(brandData));
        }
      } else if (brandData is int) {
        // Just an ID reference (not populated)
        print('WARNING: brand is just ID: $brandData - not populated');
        parsedBrand = Brand.empty();
      } else {
        print('WARNING: brand is unexpected type: ${brandData.runtimeType}');
        parsedBrand = Brand.empty();
      }
    } else {
      parsedBrand = Brand.empty();
    }

    print('Parsed brand name: ${parsedBrand.brandName}');

    return Store(
      id: storeId,
      storeName: attributes["store_name"] ?? '',
      lat: parseDouble(attributes["lat"]),
      lng: parseDouble(attributes["lng"]),
      publishedAt:
          attributes["published_at"] != null ||
              attributes["publishedAt"] != null
          ? DateTime.parse(
              attributes["published_at"] ?? attributes["publishedAt"],
            )
          : DateTime.now(),
      createdAt:
          attributes["created_at"] != null || attributes["createdAt"] != null
          ? DateTime.parse(attributes["created_at"] ?? attributes["createdAt"])
          : DateTime.now(),
      updatedAt:
          attributes["updated_at"] != null || attributes["updatedAt"] != null
          ? DateTime.parse(attributes["updated_at"] ?? attributes["updatedAt"])
          : DateTime.now(),
      brand: parsedBrand,
      machines: attributes["machines"] != null
          ? (attributes["machines"] is List &&
                    attributes["machines"].isNotEmpty &&
                    attributes["machines"][0] is Map &&
                    attributes["machines"][0].containsKey('data')
                ? List<Machine>.from(
                    attributes["machines"].map(
                      (x) => Machine.fromJson(x['data']),
                    ),
                  )
                : List<Machine>.from(
                    attributes["machines"].map((x) => Machine.fromJson(x)),
                  ))
          : [],
      cupons: attributes["cupons"] != null && attributes["cupons"] is List
          ? List<Map<String, dynamic>>.from(
              (attributes["cupons"] as List).map(
                (c) => c is Map<String, dynamic> ? c : <String, dynamic>{},
              ),
            )
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "store_name": storeName,
    "lat": lat,
    "lng": lng,
    "published_at": publishedAt.toIso8601String(),
    "created_at": createdAt.toIso8601String(),
    "updated_at": updatedAt.toIso8601String(),
    "brand": brand.toJson(),
    "machines": List<dynamic>.from(machines.map((x) => x.toJson())),
    "cupons": cupons,
  };
}

class Brand {
  int id;
  String brandName;
  DateTime publishedAt;
  DateTime createdAt;
  DateTime updatedAt;
  int? store;
  List<BrandImg> brandImg;
  List<BrandStore> stores;

  Brand({
    required this.id,
    required this.brandName,
    required this.publishedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.store,
    required this.brandImg,
    required this.stores,
  });

  factory Brand.fromJson(Map<String, dynamic> json) {
    // Strapi v5 format: { id, attributes: {...} }
    final Map<String, dynamic> attributes;
    final int brandId;

    if (json.containsKey('attributes')) {
      // Strapi v5 format
      attributes = json['attributes'] as Map<String, dynamic>;
      brandId = parseInt(json['id']);
    } else {
      // Legacy format or flat structure
      attributes = json;
      brandId = parseInt(json['id']);
    }

    final brandName = attributes["brand_name"] ?? '';
    print('Brand.fromJson - ID: $brandId, Name: $brandName');

    return Brand(
      id: brandId,
      brandName: brandName,
      publishedAt:
          attributes["published_at"] != null ||
              attributes["publishedAt"] != null
          ? DateTime.parse(
              attributes["published_at"] ?? attributes["publishedAt"],
            )
          : DateTime.now(),
      createdAt:
          attributes["created_at"] != null || attributes["createdAt"] != null
          ? DateTime.parse(attributes["created_at"] ?? attributes["createdAt"])
          : DateTime.now(),
      updatedAt:
          attributes["updated_at"] != null || attributes["updatedAt"] != null
          ? DateTime.parse(attributes["updated_at"] ?? attributes["updatedAt"])
          : DateTime.now(),
      store: attributes["store"] != null ? parseInt(attributes["store"]) : null,
      brandImg: attributes["logo"] != null || attributes["brand_img"] != null
          ? ((attributes["logo"] ?? attributes["brand_img"]) is List &&
                    (attributes["logo"] ?? attributes["brand_img"])
                        .isNotEmpty &&
                    (attributes["logo"] ?? attributes["brand_img"])[0] is Map &&
                    (attributes["logo"] ?? attributes["brand_img"])[0]
                        .containsKey('data')
                ? List<BrandImg>.from(
                    (attributes["logo"] ?? attributes["brand_img"]).map(
                      (x) => BrandImg.fromJson(x['data']),
                    ),
                  )
                : List<BrandImg>.from(
                    (attributes["logo"] ?? attributes["brand_img"]).map(
                      (x) => BrandImg.fromJson(x),
                    ),
                  ))
          : [],
      stores: attributes["stores"] != null
          ? (attributes["stores"] is List &&
                    attributes["stores"].isNotEmpty &&
                    attributes["stores"][0] is Map &&
                    attributes["stores"][0].containsKey('data')
                ? List<BrandStore>.from(
                    attributes["stores"].map(
                      (x) => BrandStore.fromJson(x['data']),
                    ),
                  )
                : List<BrandStore>.from(
                    attributes["stores"].map((x) => BrandStore.fromJson(x)),
                  ))
          : [],
    );
  }

  factory Brand.empty() => Brand(
    id: 0,
    brandName: '',
    publishedAt: DateTime.now(),
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
    store: null,
    brandImg: [],
    stores: [],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "brand_name": brandName,
    "published_at": publishedAt.toIso8601String(),
    "created_at": createdAt.toIso8601String(),
    "updated_at": updatedAt.toIso8601String(),
    "store": store,
    "brand_img": List<dynamic>.from(brandImg.map((x) => x.toJson())),
    "stores": List<dynamic>.from(stores.map((x) => x.toJson())),
  };
}

class BrandStore {
  int id;
  String storeName;
  double lat;
  double lng;
  DateTime publishedAt;
  DateTime createdAt;
  DateTime updatedAt;
  int brand;
  int? cupon;

  BrandStore({
    required this.id,
    required this.storeName,
    required this.lat,
    required this.lng,
    required this.publishedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.brand,
    required this.cupon,
  });

  factory BrandStore.fromJson(Map<String, dynamic> json) {
    // Strapi v5 format: { id, attributes: {...} }
    final Map<String, dynamic> attributes;
    final int storeId;

    if (json.containsKey('attributes')) {
      // Strapi v5 format
      attributes = json['attributes'] as Map<String, dynamic>;
      storeId = parseInt(json['id']);
    } else {
      // Legacy format or flat structure
      attributes = json;
      storeId = parseInt(json['id']);
    }

    return BrandStore(
      id: storeId,
      storeName: attributes["store_name"] ?? '',
      lat: parseDouble(attributes["lat"]),
      lng: parseDouble(attributes["lng"]),
      publishedAt:
          attributes["published_at"] != null ||
              attributes["publishedAt"] != null
          ? DateTime.parse(
              attributes["published_at"] ?? attributes["publishedAt"],
            )
          : DateTime.now(),
      createdAt:
          attributes["created_at"] != null || attributes["createdAt"] != null
          ? DateTime.parse(attributes["created_at"] ?? attributes["createdAt"])
          : DateTime.now(),
      updatedAt:
          attributes["updated_at"] != null || attributes["updatedAt"] != null
          ? DateTime.parse(attributes["updated_at"] ?? attributes["updatedAt"])
          : DateTime.now(),
      brand: parseInt(attributes["brand"]),
      cupon: attributes["cupon"] != null ? parseInt(attributes["cupon"]) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "store_name": storeName,
    "lat": lat,
    "lng": lng,
    "published_at": publishedAt.toIso8601String(),
    "created_at": createdAt.toIso8601String(),
    "updated_at": updatedAt.toIso8601String(),
    "brand": brand,
    "cupon": cupon,
  };
}

class BrandImg {
  int id;
  String name;
  String alternativeText;
  String caption;
  int width;
  int height;
  dynamic formats;
  String hash;
  String ext;
  String mime;
  double size;
  String url;
  dynamic previewUrl;
  String provider;
  dynamic providerMetadata;
  DateTime createdAt;
  DateTime updatedAt;

  BrandImg({
    required this.id,
    required this.name,
    required this.alternativeText,
    required this.caption,
    required this.width,
    required this.height,
    required this.formats,
    required this.hash,
    required this.ext,
    required this.mime,
    required this.size,
    required this.url,
    required this.previewUrl,
    required this.provider,
    required this.providerMetadata,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BrandImg.fromJson(Map<String, dynamic> json) {
    // Strapi v5 format: { id, attributes: {...} }
    final Map<String, dynamic> attributes;
    final int imgId;

    if (json.containsKey('attributes')) {
      // Strapi v5 format
      attributes = json['attributes'] as Map<String, dynamic>;
      imgId = parseInt(json['id']);
    } else {
      // Legacy format or flat structure
      attributes = json;
      imgId = parseInt(json['id']);
    }

    return BrandImg(
      id: imgId,
      name: attributes["name"] ?? '',
      alternativeText: attributes["alternativeText"] ?? '',
      caption: attributes["caption"] ?? '',
      width: parseInt(attributes["width"]),
      height: parseInt(attributes["height"]),
      formats: attributes["formats"],
      hash: attributes["hash"] ?? '',
      ext: attributes["ext"] ?? '',
      mime: attributes["mime"] ?? '',
      size: parseDouble(attributes["size"]),
      url: attributes["url"] ?? '',
      previewUrl: attributes["previewUrl"],
      provider: attributes["provider"] ?? '',
      providerMetadata: attributes["provider_metadata"],
      createdAt:
          attributes["created_at"] != null || attributes["createdAt"] != null
          ? DateTime.parse(attributes["created_at"] ?? attributes["createdAt"])
          : DateTime.now(),
      updatedAt:
          attributes["updated_at"] != null || attributes["updatedAt"] != null
          ? DateTime.parse(attributes["updated_at"] ?? attributes["updatedAt"])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "name": name,
    "alternativeText": alternativeText,
    "caption": caption,
    "width": width,
    "height": height,
    "formats": formats,
    "hash": hash,
    "ext": ext,
    "mime": mime,
    "size": size,
    "url": url,
    "previewUrl": previewUrl,
    "provider": provider,
    "provider_metadata": providerMetadata,
    "created_at": createdAt.toIso8601String(),
    "updated_at": updatedAt.toIso8601String(),
  };
}

class Machine {
  int id;
  int size;
  int price;
  Type type;
  DateTime publishedAt;
  DateTime createdAt;
  DateTime updatedAt;

  Machine({
    required this.id,
    required this.size,
    required this.price,
    required this.type,
    required this.publishedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Machine.fromJson(Map<String, dynamic> json) {
    // Strapi v5 format: { id, attributes: {...} }
    final Map<String, dynamic> attributes;
    final int machineId;

    if (json.containsKey('attributes')) {
      // Strapi v5 format
      attributes = json['attributes'] as Map<String, dynamic>;
      machineId = parseInt(json['id']);
    } else {
      // Legacy format or flat structure
      attributes = json;
      machineId = parseInt(json['id']);
    }

    return Machine(
      id: machineId,
      size: parseInt(attributes["size"]),
      price: parseInt(attributes["price"]),
      type:
          typeValues.map[attributes["type"]?.toString().toLowerCase() ?? ""] ??
          Type.WASH,
      publishedAt:
          attributes["published_at"] != null ||
              attributes["publishedAt"] != null
          ? DateTime.parse(
              attributes["published_at"] ?? attributes["publishedAt"],
            )
          : DateTime.now(),
      createdAt:
          attributes["created_at"] != null || attributes["createdAt"] != null
          ? DateTime.parse(attributes["created_at"] ?? attributes["createdAt"])
          : DateTime.now(),
      updatedAt:
          attributes["updated_at"] != null || attributes["updatedAt"] != null
          ? DateTime.parse(attributes["updated_at"] ?? attributes["updatedAt"])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "size": size,
    "price": price,
    "type": typeValues.reverse[type],
    "published_at": publishedAt.toIso8601String(),
    "created_at": createdAt.toIso8601String(),
    "updated_at": updatedAt.toIso8601String(),
  };
}

enum Type { DRY, WASH }

final typeValues = EnumValues({"dry": Type.DRY, "wash": Type.WASH});

class EnumValues<T> {
  Map<String, T> map;
  late Map<T, String> reverseMap;

  EnumValues(this.map);

  Map<T, String> get reverse {
    reverseMap = map.map((k, v) => MapEntry(v, k));
    return reverseMap;
  }
}

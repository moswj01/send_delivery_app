class Brand {
  final int id;
  final String brandName;
  final List<BrandImg> brandImg;

  Brand({required this.id, required this.brandName, required this.brandImg});

  factory Brand.fromJson(Map<String, dynamic> json) {
    // Strapi v5: direct attributes
    final attributes = json['attributes'] ?? json;

    // Handle logo array (Strapi v5 uses 'logo' not 'brand_img')
    List<BrandImg> imageList = [];

    if (attributes['logo'] is List) {
      imageList = (attributes['logo'] as List)
          .map((x) => BrandImg.fromJson(x))
          .toList();
    } else if (attributes['brand_img'] is List) {
      // Fallback to old field name
      imageList = (attributes['brand_img'] as List)
          .map((x) => BrandImg.fromJson(x))
          .toList();
    }

    return Brand(
      id: json['id'] ?? 0,
      brandName: attributes['brand_name'] ?? '',
      brandImg: imageList,
    );
  }
}

class BrandImg {
  final String url;
  BrandImg({required this.url});
  factory BrandImg.fromJson(Map<String, dynamic> json) {
    // Strapi v5: direct attributes
    final data = json['attributes'] ?? json;
    return BrandImg(url: data['url'] ?? '');
  }
}

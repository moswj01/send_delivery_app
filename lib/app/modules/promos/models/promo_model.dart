class PromoModel {
  final int id;
  final String description;
  final List<PromoImage> images;

  PromoModel({
    required this.id,
    required this.description,
    required this.images,
  });

  factory PromoModel.fromJson(Map<String, dynamic> json) {
    // Strapi v5: direct attributes, no nested 'data'
    final attributes = json['attributes'] ?? json;

    // Handle img_cover (single object) or image (could be array)
    List<PromoImage> imageList = [];

    if (attributes['img_cover'] != null) {
      // Single image object
      imageList = [PromoImage.fromJson(attributes['img_cover'])];
    } else if (attributes['image'] is Map) {
      // Single image in 'image' field
      imageList = [PromoImage.fromJson(attributes['image'])];
    } else if (attributes['image'] is List) {
      // Multiple images
      imageList = (attributes['image'] as List)
          .map((img) => PromoImage.fromJson(img))
          .toList();
    }

    return PromoModel(
      id: json['id'] ?? 0,
      description: attributes['description'] ?? '',
      images: imageList,
    );
  }
}

class PromoImage {
  final String url;
  final String? thumbnailUrl;

  PromoImage({required this.url, this.thumbnailUrl});

  factory PromoImage.fromJson(Map<String, dynamic> json) {
    // Strapi v5: direct attributes, no nested structure
    final data = json['attributes'] ?? json;
    return PromoImage(
      url: data['url'] ?? '',
      thumbnailUrl: data['formats']?['thumbnail']?['url'],
    );
  }
}

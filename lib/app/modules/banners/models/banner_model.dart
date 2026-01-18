class BannerModel {
  final int id;
  final String imageUrl;
  final String? title;

  BannerModel({required this.id, required this.imageUrl, this.title});

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    // Strapi v5: direct attributes, no nested 'data'
    final attributes = json['attributes'] ?? json;

    // Try img_cover first (Strapi v5), then fallback to image
    String imageUrl = '';
    if (attributes['img_cover'] != null && attributes['img_cover'] is Map) {
      imageUrl = attributes['img_cover']['url'] ?? '';
    } else if (attributes['image'] != null && attributes['image'] is Map) {
      imageUrl = attributes['image']['url'] ?? '';
    } else if (attributes['image']?['data']?['attributes']?['url'] != null) {
      // Old nested structure fallback
      imageUrl = attributes['image']['data']['attributes']['url'];
    }

    return BannerModel(
      id: json['id'] ?? 0,
      imageUrl: imageUrl,
      title: attributes['title'],
    );
  }
}

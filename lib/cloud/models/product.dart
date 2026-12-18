/// LW10: product as it comes from https://fakestoreapi.com/products
/// (separate from the local store model in lib/models/product.dart).
class Product {
  final int id;
  final String title;
  final double price;
  final String description;
  final String category;
  final String imageUrl;
  final double rating;
  final int reviewCount;

  const Product({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.category,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
  });

  /// The API gives one photo per product, so the carousel shows
  /// three views of it: front, close-up and detail.
  List<String> get galleryImages => [imageUrl, imageUrl, imageUrl];

  String get deepLink => 'narxoz://store/product/$id';
  String get webLink => 'https://store.narxoz.kz/products/$id';

  /// Type-safe JSON -> object.
  /// `as num` + `.toDouble()` works for both `109` (int) and `109.95` (double);
  /// a plain `as double` would crash on `109`.
  factory Product.fromJson(Map<String, dynamic> json) {
    final rating = json['rating'];
    final ratingMap = rating is Map<String, dynamic> ? rating : const {};
    return Product(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String? ?? 'No title',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] as String? ?? 'No description provided.',
      category: json['category'] as String? ?? 'General',
      imageUrl: json['image'] as String? ?? '',
      rating: (ratingMap['rate'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (ratingMap['count'] as num?)?.toInt() ?? 0,
    );
  }
}

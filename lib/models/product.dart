class Product {
  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.discountPercentage,
    required this.rating,
    required this.stock,
    required this.brand,
    required this.thumbnail,
    required this.images,
  });

  final int id;
  final String title;
  final String description;
  final String category;
  final double price;
  final double discountPercentage;
  final double rating;
  final int stock;
  final String brand;
  final String thumbnail;
  final List<String> images;

  /// Selling price after DummyJSON's `discountPercentage` is applied.
  double get discountedPrice => price - (price * discountPercentage / 100);

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      price: (json['price'] as num).toDouble(),
      discountPercentage: (json['discountPercentage'] as num).toDouble(),
      rating: (json['rating'] as num).toDouble(),
      stock: json['stock'] as int,
      // Not every category includes a brand (e.g. groceries) — DummyJSON
      // omits the key entirely rather than sending null for those.
      brand: json['brand'] as String? ?? 'Generic',
      thumbnail: json['thumbnail'] as String,
      images: (json['images'] as List<dynamic>? ?? <dynamic>[])
          .map((e) => e as String)
          .toList(),
    );
  }
}

import 'package:flutter/material.dart';

enum ProductCategory { top, bottom, shoes, accessory }

extension ProductCategoryX on ProductCategory {
  String get label => switch (this) {
        ProductCategory.top => 'Tops',
        ProductCategory.bottom => 'Bottoms',
        ProductCategory.shoes => 'Shoes',
        ProductCategory.accessory => 'Accessories',
      };

  IconData get icon => switch (this) {
        ProductCategory.top => Icons.checkroom,
        ProductCategory.bottom => Icons.dry_cleaning,
        ProductCategory.shoes => Icons.hiking,
        ProductCategory.accessory => Icons.watch,
      };
}

/// Which garment illustration is drawn for a product.
enum GarmentType {
  tee,
  hoodie,
  sweater,
  jacket,
  jeans,
  chinos,
  cargo,
  sneaker,
  runner,
  boot,
  watch,
  backpack,
}

extension GarmentTypeX on GarmentType {
  /// width / height of the drawing
  double get aspect => switch (this) {
        GarmentType.tee ||
        GarmentType.hoodie ||
        GarmentType.sweater ||
        GarmentType.jacket =>
          1.07,
        GarmentType.jeans || GarmentType.chinos || GarmentType.cargo => 0.55,
        GarmentType.sneaker || GarmentType.runner => 2.2,
        GarmentType.boot => 1.55,
        GarmentType.watch => 0.6,
        GarmentType.backpack => 0.85,
      };
}

class Product {
  final String id;
  final String name;
  final String brand;
  final String description;
  final double price;
  final double rating;
  final int reviews;
  final ProductCategory category;
  final GarmentType garment;
  final List<String> tags;
  final List<String> sizes;
  final Color color;
  final String colorName;

  /// Optional real photo (https URL). If null or it fails to load,
  /// the vector illustration of the garment is shown instead.
  final String? imageUrl;

  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.description,
    required this.price,
    required this.rating,
    required this.reviews,
    required this.category,
    required this.garment,
    required this.tags,
    required this.sizes,
    required this.color,
    required this.colorName,
    this.imageUrl,
  });

  String get defaultSize => sizes[(sizes.length - 1) ~/ 2];

  /// Used to keep cart lines on disk.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'brand': brand,
        'description': description,
        'price': price,
        'rating': rating,
        'reviews': reviews,
        'category': category.name,
        'garment': garment.name,
        'tags': tags,
        'sizes': sizes,
        // ignore: deprecated_member_use
        'color': color.value,
        'colorName': colorName,
        'imageUrl': imageUrl,
      };

  factory Product.fromJson(Map<String, dynamic> json) {
    final sizes = (json['sizes'] as List?)?.cast<String>() ?? const <String>[];
    return Product(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      description: json['description'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviews: (json['reviews'] as num?)?.toInt() ?? 0,
      category: ProductCategory.values.byName(json['category'] as String),
      garment: GarmentType.values.byName(json['garment'] as String),
      tags: (json['tags'] as List?)?.cast<String>() ?? const <String>[],
      sizes: sizes.isEmpty ? const ['One size'] : sizes,
      color: Color((json['color'] as num?)?.toInt() ?? 0xFF9AA0A6),
      colorName: json['colorName'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
    );
  }
}

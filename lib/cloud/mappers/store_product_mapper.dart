import 'package:flutter/material.dart';

import '../../models/product.dart' as store;
import '../models/product.dart';

/// Lets a cloud product live in the app-wide CartProvider.
extension CloudProductMapper on Product {
  store.Product toStoreProduct() {
    final c = category.toLowerCase();
    late store.ProductCategory cat;
    late store.GarmentType garment;
    List<String> sizes = const ['One size'];

    if (c.contains("men's")) {
      cat = store.ProductCategory.top;
      garment = store.GarmentType.tee;
      sizes = const ['S', 'M', 'L', 'XL'];
    } else if (c.contains("women's")) {
      cat = store.ProductCategory.top;
      garment = store.GarmentType.sweater;
      sizes = const ['S', 'M', 'L', 'XL'];
    } else {
      cat = store.ProductCategory.accessory;
      garment = c.contains('jewel')
          ? store.GarmentType.watch
          : store.GarmentType.backpack;
    }

    return store.Product(
      id: 'api_$id',
      name: title,
      brand: 'Cloud Store',
      description: description,
      price: price,
      rating: rating,
      reviews: reviewCount,
      category: cat,
      garment: garment,
      tags: [category],
      sizes: sizes,
      color: const Color(0xFF9AA0A6),
      colorName: 'Standard',
      imageUrl: imageUrl.isEmpty ? null : imageUrl,
    );
  }
}

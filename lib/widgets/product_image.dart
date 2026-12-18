import 'package:flutter/material.dart';

import '../data/product_photos.dart';
import '../models/product.dart';
import 'garment_painter.dart';

/// Product "photo": shows `imageUrl` if provided (and loadable),
/// otherwise a studio-style illustration of the garment.
class ProductImage extends StatelessWidget {
  final Product product;
  final double padding;

  const ProductImage({super.key, required this.product, this.padding = 16});

  Widget _illustration() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6F6FA), Color(0xFFE2E2EA)],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Center(
          child: AspectRatio(
            aspectRatio: product.garment.aspect,
            child: CustomPaint(
              painter: GarmentPainter(product.garment, product.color),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = photoUrlOf(product);
    if (url == null) return _illustration();
    // real product photo (from the cloud API): white studio background
    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(padding.clamp(0.0, 12.0).toDouble()),
        child: Image.network(
          url,
          fit: BoxFit.contain,
          // lets ANY image link work in Chrome (no CORS problems)
          webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => _illustration(),
          loadingBuilder: (_, child, progress) =>
              progress == null ? child : _illustration(),
        ),
      ),
    );
  }
}

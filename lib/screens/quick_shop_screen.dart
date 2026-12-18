import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/products_data.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../widgets/product_image.dart';
import 'cart_screen.dart';

/// LW9 - Screen 1: 6 products with "Add to Cart" toggles and a live badge.
/// Stateless on purpose: all cart state lives in CartProvider.
class QuickShopScreen extends StatelessWidget {
  const QuickShopScreen({super.key});

  static final List<Product> _featured = [
    for (final id in ['t1', 'b1', 's1', 't4', 'b2', 'a1'])
      kProducts.firstWhere((p) => p.id == id),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Shop'),
        actions: [
          // Consumer = granular rebuild: only the badge rebuilds
          Consumer<CartProvider>(
            builder: (context, cart, _) => IconButton(
              tooltip: 'Cart',
              icon: Badge(
                label: Text('${cart.count}'),
                isLabelVisible: cart.count > 0,
                child: const Icon(Icons.shopping_cart, size: 28),
              ),
              onPressed: () => Navigator.of(context).push(
                // NO parameters passed: CartScreen reads the same provider
                MaterialPageRoute(builder: (_) => const CartScreen()),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(
                  'Add items, open the cart, remove something, come back - '
                  'both screens always stay in sync.',
                  style:
                      TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: _featured.length,
                  itemBuilder: (_, i) => _QuickShopRow(product: _featured[i]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickShopRow extends StatelessWidget {
  final Product product;
  const _QuickShopRow({required this.product});

  @override
  Widget build(BuildContext context) {
    // watch = listen: this row rebuilds when the cart changes
    final inCart = context.watch<CartProvider>().contains(product);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ProductImage(product: product, padding: 6),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('\$${product.price.toStringAsFixed(2)}',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.primary)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    inCart ? Colors.red.shade100 : Colors.blue.shade50,
                foregroundColor: inCart ? Colors.red : Colors.blue,
              ),
              onPressed: () {
                // read = do NOT listen: used inside callbacks
                context.read<CartProvider>().toggleItem(product);
              },
              child: Text(inCart ? 'Remove' : 'Add to Cart'),
            ),
          ],
        ),
      ),
    );
  }
}

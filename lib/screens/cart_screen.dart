import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/cart_provider.dart';
import '../widgets/product_image.dart';

/// LW9 - Screen 2: selected products, removal, total, Clear All.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  Widget _smallButton(IconData icon, String tip, VoidCallback onTap,
      {Color? color}) {
    return IconButton(
      tooltip: tip,
      icon: Icon(icon, size: 22, color: color),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      onPressed: onTap,
    );
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shopping_bag_outlined,
                size: 72, color: Colors.grey),
            const SizedBox(height: 12),
            const Text('Your cart is empty',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Continue shopping'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // watch: the whole screen listens to the warehouse
    final cart = context.watch<CartProvider>();
    final items = cart.items;

    return Scaffold(
      appBar: AppBar(title: Text('My cart (${cart.count})')),
      body: items.isEmpty
          ? _emptyState(context)
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final it = items[i];
                          final p = it.product;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 56,
                                    height: 56,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: ProductImage(
                                          product: p, padding: 4),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(p.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold)),
                                        Text(
                                            '${it.size} · \$${p.price.toStringAsFixed(2)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600)),
                                      ],
                                    ),
                                  ),
                                  // read = callbacks only
                                  _smallButton(
                                      Icons.remove_circle_outline,
                                      'Less',
                                      () => context
                                          .read<CartProvider>()
                                          .changeQty(it, -1)),
                                  Text('${it.qty}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  _smallButton(
                                      Icons.add_circle_outline,
                                      'More',
                                      () => context
                                          .read<CartProvider>()
                                          .changeQty(it, 1)),
                                  _smallButton(
                                      Icons.delete_outline,
                                      'Remove',
                                      () => context
                                          .read<CartProvider>()
                                          .removeItem(it),
                                      color: Colors.red),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Material(
                      elevation: 12,
                      color: Theme.of(context).colorScheme.surface,
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text('Total',
                                        style: TextStyle(fontSize: 16)),
                                  ),
                                  Text(
                                    '\$${cart.totalPrice.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                          minimumSize:
                                              const Size.fromHeight(48),
                                          foregroundColor: Colors.red),
                                      onPressed: () => context
                                          .read<CartProvider>()
                                          .clear(),
                                      icon: const Icon(Icons.delete_sweep),
                                      label: const Text('Clear All'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                          minimumSize:
                                              const Size.fromHeight(48)),
                                      onPressed: () {
                                        context.read<CartProvider>().clear();
                                        showDialog<void>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            icon: const Icon(
                                                Icons.check_circle,
                                                color: Colors.green,
                                                size: 48),
                                            title: const Text('Order placed!'),
                                            content: const Text(
                                                'Thank you for shopping at THREADLY.'),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.of(ctx).pop(),
                                                child: const Text('OK'),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                      child: const Text('Checkout'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

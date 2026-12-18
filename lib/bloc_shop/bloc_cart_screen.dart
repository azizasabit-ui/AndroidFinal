import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/cart/cart_bloc.dart';
import '../widgets/product_image.dart';

/// LW12 - Screen 3: cart view.
///   BlocBuilder  -> draws the items and the total
///   BlocListener -> one-time SnackBar when the cart becomes empty
class BlocCartScreen extends StatelessWidget {
  const BlocCartScreen({super.key});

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

  @override
  Widget build(BuildContext context) {
    return BlocListener<CartBloc, CartState>(
      listenWhen: (prev, curr) => prev.count > 0 && curr.count == 0,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Cart is empty now'),
          ));
      },
      child: Scaffold(
        appBar: AppBar(
          title: BlocBuilder<CartBloc, CartState>(
            builder: (context, state) => Text('Cart (${state.count})'),
          ),
        ),
        body: BlocBuilder<CartBloc, CartState>(
          builder: (context, state) {
            if (state.items.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shopping_bag_outlined,
                        size: 72, color: Colors.grey),
                    const SizedBox(height: 12),
                    const Text('Your cart is empty',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    FilledButton.tonal(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Back to catalog'),
                    ),
                  ],
                ),
              );
            }
            final bloc = context.read<CartBloc>();
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: state.items.length,
                        itemBuilder: (_, i) {
                          final line = state.items[i];
                          final p = line.product;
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
                                            '${line.size} · \$${p.price.toStringAsFixed(2)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey)),
                                      ],
                                    ),
                                  ),
                                  _smallButton(
                                      Icons.remove_circle_outline,
                                      'Less',
                                      () => bloc.add(ChangeQuantityEvent(
                                          p.id, line.size, -1))),
                                  Text('${line.quantity}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  _smallButton(
                                      Icons.add_circle_outline,
                                      'More',
                                      () => bloc.add(ChangeQuantityEvent(
                                          p.id, line.size, 1))),
                                  _smallButton(
                                      Icons.delete_outline,
                                      'Remove',
                                      () => bloc.add(RemoveProductEvent(p.id,
                                          size: line.size)),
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
                                    '\$${state.totalPrice.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                      foregroundColor: Colors.red),
                                  onPressed: () =>
                                      bloc.add(const ClearCartEvent()),
                                  icon: const Icon(Icons.delete_sweep),
                                  label: const Text('Clear All'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_cubit.dart';
import '../blocs/cart/cart_bloc.dart';
import '../data/products_data.dart';
import '../models/product.dart';
import '../widgets/product_image.dart';
import 'bloc_cart_screen.dart';
import 'login_screen.dart';

/// LW12 - Screen 2: catalog. "Add" dispatches AddProductEvent;
/// the AppBar badge is a BlocBuilder<CartBloc, CartState>.
class BlocCatalogScreen extends StatelessWidget {
  const BlocCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BLoC Catalog'),
        actions: [
          // live badge: rebuilds whenever CartState changes
          BlocBuilder<CartBloc, CartState>(
            builder: (context, state) => IconButton(
              tooltip: 'Cart',
              icon: Badge(
                label: Text('${state.count}'),
                isLabelVisible: state.count > 0,
                child: const Icon(Icons.shopping_cart),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BlocCartScreen()),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () {
              context.read<AuthCubit>().logout();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            children: [
              BlocBuilder<AuthCubit, AuthState>(
                builder: (context, state) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      state is AuthSuccess
                          ? 'Welcome, ${state.username}!'
                          : 'Welcome!',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: kProducts.length,
                  itemBuilder: (_, i) => _CatalogRow(product: kProducts[i]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogRow extends StatelessWidget {
  final Product product;
  const _CatalogRow({required this.product});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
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
                          fontWeight: FontWeight.w800, color: primary)),
                  // buildWhen: this small part rebuilds ONLY when the
                  // quantity of THIS product changes
                  BlocBuilder<CartBloc, CartState>(
                    buildWhen: (prev, curr) =>
                        prev.quantityOf(product.id) !=
                        curr.quantityOf(product.id),
                    builder: (context, state) {
                      final q = state.quantityOf(product.id);
                      return q == 0
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text('In cart: $q',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.green)),
                            );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () =>
                  context.read<CartBloc>().add(AddProductEvent(product)),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }
}

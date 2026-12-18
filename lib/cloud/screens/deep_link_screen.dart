import 'package:flutter/material.dart';

import '../models/product.dart';
import '../../services/product_api.dart';
import 'product_detail_screen.dart';

/// Opened by a deep link (narxoz://store/product/{id}).
/// Loads that one product, then shows its detail page.
/// 3 states again: loading -> product -> error with retry.
class DeepLinkScreen extends StatefulWidget {
  final int productId;
  final ProductApi? api; // injectable for tests
  const DeepLinkScreen({super.key, required this.productId, this.api});

  @override
  State<DeepLinkScreen> createState() => _DeepLinkScreenState();
}

class _DeepLinkScreenState extends State<DeepLinkScreen> {
  late final ProductApi _api = widget.api ?? ProductApi();
  Product? _product;
  ApiException? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _load();
  }

  Future<void> _load() async {
    try {
      final product = await _api.fetchProduct(widget.productId);
      if (!mounted) return;
      setState(() {
        _product = product;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiException(title: 'Unexpected error', message: '$e');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    if (product != null) return ProductDetailScreen(product: product);

    return Scaffold(
      appBar: AppBar(title: Text('Product #${widget.productId}')),
      body: Center(
        child: _loading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.link_off, size: 64, color: Colors.redAccent),
                    const SizedBox(height: 12),
                    Text(_error?.title ?? 'Error',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(_error?.message ?? '', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry Connection'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

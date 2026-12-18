import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/cart_provider.dart';
import '../../screens/cart_screen.dart';
import '../models/product.dart';
import '../../services/product_api.dart';
import '../widgets/network_photo.dart';
import 'product_detail_screen.dart';

/// LW10: Cloud Product Explorer.
/// Three production UI states: Loading -> Success (list) -> Error + Retry.
class ProductExplorerScreen extends StatefulWidget {
  final ProductApi? api; // injectable for tests
  const ProductExplorerScreen({super.key, this.api});

  @override
  State<ProductExplorerScreen> createState() => _ProductExplorerScreenState();
}

class _ProductExplorerScreenState extends State<ProductExplorerScreen> {
  late final ProductApi _api = widget.api ?? ProductApi();

  List<Product> _products = [];
  bool _isLoading = true; // state 1
  ApiException? _error; // state 3

  @override
  void initState() {
    super.initState();
    _load(); // _isLoading is already true -> first frame shows the spinner
  }

  /// Retry button / AppBar refresh: back to the loading state, then fetch.
  void _retry() {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    _load();
  }

  /// Pull-to-refresh: keep the list on screen while loading.
  Future<void> _refresh() => _load(isPullToRefresh: true);

  Future<void> _load({bool isPullToRefresh = false}) async {
    try {
      final loaded = await _api.fetchProducts();
      if (!mounted) return;
      setState(() {
        _products = loaded;
        _isLoading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      _onError(e, isPullToRefresh);
    } catch (e) {
      _onError(
        ApiException(title: 'Unexpected error', message: '$e'),
        isPullToRefresh,
      );
    }
  }

  void _onError(ApiException e, bool isPullToRefresh) {
    if (!mounted) return;
    if (isPullToRefresh && _products.isNotEmpty) {
      // keep showing old data, just tell the user
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Refresh failed: ${e.title}'),
        ));
      return;
    }
    setState(() {
      _error = e;
      _isLoading = false;
    });
  }

  // ---------------- Deep link simulator ----------------
  Future<void> _showDeepLinkDialog() async {
    final raw = await showDialog<String>(
      context: context,
      builder: (_) => const _DeepLinkDialog(),
    );
    if (raw == null || !mounted) return;
    _openDeepLink(raw);
  }

  void _openDeepLink(String raw) {
    final uri = Uri.tryParse(raw);
    final id = int.tryParse(
        uri != null && uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '');
    final found = id == null ? null : _products.where((p) => p.id == id);
    if (found != null && found.isNotEmpty) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ProductDetailScreen(product: found.first),
      ));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text(_products.isEmpty
          ? 'Load the products first'
          : 'Product for "$raw" not found'),
    ));
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cloud Explorer'),
        actions: [
          IconButton(
            tooltip: 'Simulate deep link',
            icon: const Icon(Icons.link),
            onPressed: _showDeepLinkDialog,
          ),
          Consumer<CartProvider>(
            builder: (context, cart, _) => IconButton(
              tooltip: 'Cart',
              icon: Badge(
                label: Text('${cart.count}'),
                isLabelVisible: cart.count > 0,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CartScreen()),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Reload',
            icon: const Icon(Icons.refresh),
            onPressed: _retry,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return _buildLoading(); // state 1
    if (_error != null) return _buildError(_error!); // state 3
    return _buildList(); // state 2
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Fetching live data from the cloud...',
              style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildError(ApiException e) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              e.statusCode == null ? Icons.wifi_off_rounded : Icons.cloud_off,
              size: 72,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 16),
            Text(e.title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(e.message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: _products.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _ProductTile(
          product: _products[index],
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => ProductDetailScreen(product: _products[index]),
          )),
        ),
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  const _ProductTile({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                tag: 'product_image_${product.id}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 90,
                    height: 90,
                    color: Colors.white,
                    padding: const EdgeInsets.all(4),
                    child: NetworkPhoto(url: product.imageUrl),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: primary.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        product.category.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: primary),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '\$${product.price.toStringAsFixed(2)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: primary),
                          ),
                        ),
                        const Icon(Icons.star, size: 16, color: Colors.amber),
                        const SizedBox(width: 2),
                        Text(product.rating.toStringAsFixed(1),
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_ios,
                            size: 12, color: Colors.grey),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Own StatefulWidget so the controller is disposed safely.
class _DeepLinkDialog extends StatefulWidget {
  const _DeepLinkDialog();

  @override
  State<_DeepLinkDialog> createState() => _DeepLinkDialogState();
}

class _DeepLinkDialogState extends State<_DeepLinkDialog> {
  final _controller = TextEditingController(text: 'narxoz://store/product/3');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Simulate Deep Link'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Type a link as if you tapped it in Telegram / WhatsApp:',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.link),
              labelText: 'Deep link',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Open link'),
        ),
      ],
    );
  }
}

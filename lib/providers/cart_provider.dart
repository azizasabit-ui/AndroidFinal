import 'dart:async';

import 'package:flutter/foundation.dart';

import '../blocs/cart/cart_bloc.dart';
import '../models/product.dart';

/// One line in the cart (read-only copy for the Provider-based screens).
class CartItem {
  final Product product;
  final String size;
  final int qty;
  const CartItem(this.product, this.size, this.qty);

  double get subtotal => product.price * qty;
}

/// LW9 -> LW12 migration step.
/// The single source of truth for the cart is now [CartBloc].
/// This ChangeNotifier only ADAPTS it, so the older Provider screens
/// (Quick Shop, product page, Cloud tab...) and the new BLoC screens
/// always show exactly the same cart.
class CartProvider extends ChangeNotifier {
  final CartBloc _bloc;
  late final StreamSubscription<CartState> _sub;

  CartProvider(this._bloc) {
    // every new CartState -> tell the Provider widgets to rebuild
    _sub = _bloc.stream.listen((_) => notifyListeners());
  }

  CartState get _state => _bloc.state;

  List<CartItem> get items => List.unmodifiable(
      _state.items.map((l) => CartItem(l.product, l.size, l.quantity)));

  bool get isEmpty => _state.items.isEmpty;
  int get count => _state.count;
  double get totalPrice => _state.totalPrice;

  bool contains(Product p) => _state.quantityOf(p.id) > 0;

  void toggleItem(Product p) => contains(p)
      ? _bloc.add(RemoveProductEvent(p.id))
      : _bloc.add(AddProductEvent(p));

  void addItem(Product p, {String? size, int qty = 1}) =>
      _bloc.add(AddProductEvent(p, size: size, quantity: qty));

  void changeQty(CartItem item, int delta) =>
      _bloc.add(ChangeQuantityEvent(item.product.id, item.size, delta));

  void removeItem(CartItem item) =>
      _bloc.add(RemoveProductEvent(item.product.id, size: item.size));

  void clear() => _bloc.add(const ClearCartEvent());

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

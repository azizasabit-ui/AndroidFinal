import 'package:equatable/equatable.dart';

import '../../models/product.dart';

/// Everything that can happen to the cart is an EVENT (a small message).
abstract class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

class AddProductEvent extends CartEvent {
  final Product product;
  final String? size; // null -> the product's default size
  final int quantity;
  const AddProductEvent(this.product, {this.size, this.quantity = 1});

  @override
  List<Object?> get props => [product.id, size, quantity];
}

class RemoveProductEvent extends CartEvent {
  final String productId;
  final String? size; // null -> remove every size of this product
  const RemoveProductEvent(this.productId, {this.size});

  @override
  List<Object?> get props => [productId, size];
}

/// +1 / -1 on a cart line (a line that reaches 0 disappears).
class ChangeQuantityEvent extends CartEvent {
  final String productId;
  final String size;
  final int delta;
  const ChangeQuantityEvent(this.productId, this.size, this.delta);

  @override
  List<Object?> get props => [productId, size, delta];
}

class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}

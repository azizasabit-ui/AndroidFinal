import 'package:equatable/equatable.dart';

import '../../models/product.dart';

/// One immutable line of the cart.
class CartLine extends Equatable {
  final Product product;
  final String size;
  final int quantity;

  const CartLine({
    required this.product,
    required this.size,
    required this.quantity,
  });

  double get subtotal => product.price * quantity;

  Map<String, dynamic> toJson() => {
        'product': product.toJson(),
        'size': size,
        'quantity': quantity,
      };

  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
        product: Product.fromJson(json['product'] as Map<String, dynamic>),
        size: json['size'] as String,
        quantity: (json['quantity'] as num).toInt(),
      );

  CartLine copyWith({int? quantity}) => CartLine(
        product: product,
        size: size,
        quantity: quantity ?? this.quantity,
      );

  @override
  List<Object?> get props => [product.id, size, quantity];
}

/// The whole cart at one moment. Never modified: a new object is emitted.
class CartState extends Equatable {
  final List<CartLine> items;
  final double totalPrice;
  final int count; // total number of units (used by the badge)

  const CartState({
    required this.items,
    required this.totalPrice,
    required this.count,
  });

  const CartState.empty()
      : items = const [],
        totalPrice = 0.0,
        count = 0;

  /// Totals are always calculated from the lines, never set by hand.
  factory CartState.fromItems(List<CartLine> items) => CartState(
        items: List.unmodifiable(items),
        totalPrice: items.fold(0.0, (sum, l) => sum + l.subtotal),
        count: items.fold(0, (sum, l) => sum + l.quantity),
      );

  int quantityOf(String productId) => items
      .where((l) => l.product.id == productId)
      .fold(0, (sum, l) => sum + l.quantity);

  @override
  List<Object?> get props => [items, totalPrice, count];
}

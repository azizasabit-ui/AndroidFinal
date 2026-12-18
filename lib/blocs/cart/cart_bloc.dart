import 'package:flutter_bloc/flutter_bloc.dart';

import 'cart_event.dart';
import 'cart_state.dart';

export 'cart_event.dart';
export 'cart_state.dart';

/// LW12: event-driven cart. UI -> add(Event) -> on<Event> handler -> emit(State).
class CartBloc extends Bloc<CartEvent, CartState> {
  final void Function(CartState state)? _onChanged;

  /// [initial]   : lines restored from disk on start
  /// [onChanged] : called after EVERY new state (used to save the cart)
  CartBloc({
    List<CartLine> initial = const [],
    void Function(CartState state)? onChanged,
  })  : _onChanged = onChanged,
        super(initial.isEmpty
            ? const CartState.empty()
            : CartState.fromItems(initial)) {
    on<AddProductEvent>(_onAdd);
    on<RemoveProductEvent>(_onRemove);
    on<ChangeQuantityEvent>(_onChangeQuantity);
    on<ClearCartEvent>(_onClear);
  }

  @override
  void onChange(Change<CartState> change) {
    super.onChange(change);
    _onChanged?.call(change.nextState);
  }

  void _onAdd(AddProductEvent event, Emitter<CartState> emit) {
    final size = event.size ?? event.product.defaultSize;
    final lines = [...state.items]; // copy: the old state stays untouched
    final i = lines.indexWhere(
        (l) => l.product.id == event.product.id && l.size == size);
    if (i >= 0) {
      lines[i] = lines[i].copyWith(quantity: lines[i].quantity + event.quantity);
    } else {
      lines.add(CartLine(
          product: event.product, size: size, quantity: event.quantity));
    }
    emit(CartState.fromItems(lines));
  }

  void _onRemove(RemoveProductEvent event, Emitter<CartState> emit) {
    final lines = state.items
        .where((l) => !(l.product.id == event.productId &&
            (event.size == null || l.size == event.size)))
        .toList();
    emit(CartState.fromItems(lines));
  }

  void _onChangeQuantity(ChangeQuantityEvent event, Emitter<CartState> emit) {
    final lines = <CartLine>[];
    for (final l in state.items) {
      if (l.product.id == event.productId && l.size == event.size) {
        final q = l.quantity + event.delta;
        if (q > 0) lines.add(l.copyWith(quantity: q));
      } else {
        lines.add(l);
      }
    }
    emit(CartState.fromItems(lines));
  }

  void _onClear(ClearCartEvent event, Emitter<CartState> emit) {
    emit(const CartState.empty()); // equal to the old empty state -> no emit
  }
}

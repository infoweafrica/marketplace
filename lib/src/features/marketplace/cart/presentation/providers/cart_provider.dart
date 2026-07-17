import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../product/domain/entities/product.dart';

class CartEntry {
  final String productId;
  final String name;
  final String image;
  final double price;
  final int quantity;
  final String currency;
  final String sellerId;
  final String sellerName;

  const CartEntry({
    required this.productId,
    required this.name,
    this.image = '',
    required this.price,
    this.quantity = 1,
    this.currency = 'MWK',
    this.sellerId = '',
    this.sellerName = '',
  });

  double get total => price * quantity;
}

class CartState {
  final List<CartEntry> items;
  final String userId;

  const CartState({this.items = const [], this.userId = ''});

  bool get isEmpty => items.isEmpty;
  int get length => items.length;
  CartEntry operator [](int index) => items[index];

  CartState copyWith({List<CartEntry>? items, String? userId}) =>
      CartState(items: items ?? this.items, userId: userId ?? this.userId);
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  void addToCart(Product product) {
    final existing = state.items.indexWhere((i) => i.productId == product.id);
    if (existing >= 0) {
      final updated = [...state.items];
      updated[existing] = CartEntry(
        productId: product.id,
        name: product.name,
        image: product.imageUrls.isNotEmpty ? product.imageUrls.first : '',
        price: product.price,
        quantity: updated[existing].quantity + 1,
        currency: product.currency,
        sellerId: product.sellerId,
        sellerName: product.sellerName,
      );
      state = state.copyWith(items: updated);
    } else {
      state = state.copyWith(items: [
        ...state.items,
        CartEntry(
          productId: product.id,
          name: product.name,
          image: product.imageUrls.isNotEmpty ? product.imageUrls.first : '',
          price: product.price,
          currency: product.currency,
          sellerId: product.sellerId,
          sellerName: product.sellerName,
        ),
      ]);
    }
  }

  void removeFromCart(String productId) {
    state = state.copyWith(items: state.items.where((i) => i.productId != productId).toList());
  }

  void incrementQuantity(String productId) {
    final idx = state.items.indexWhere((i) => i.productId == productId);
    if (idx >= 0) {
      final updated = [...state.items];
      updated[idx] = CartEntry(
        productId: updated[idx].productId,
        name: updated[idx].name,
        image: updated[idx].image,
        price: updated[idx].price,
        quantity: updated[idx].quantity + 1,
        currency: updated[idx].currency,
        sellerId: updated[idx].sellerId,
        sellerName: updated[idx].sellerName,
      );
      state = state.copyWith(items: updated);
    }
  }

  void decrementQuantity(String productId) {
    final idx = state.items.indexWhere((i) => i.productId == productId);
    if (idx >= 0) {
      if (state.items[idx].quantity <= 1) {
        removeFromCart(productId);
      } else {
        final updated = [...state.items];
        updated[idx] = CartEntry(
          productId: updated[idx].productId,
          name: updated[idx].name,
          image: updated[idx].image,
          price: updated[idx].price,
          quantity: updated[idx].quantity - 1,
          currency: updated[idx].currency,
          sellerId: updated[idx].sellerId,
          sellerName: updated[idx].sellerName,
        );
        state = state.copyWith(items: updated);
      }
    }
  }

  double get totalAmount => state.items.fold(0.0, (s, e) => s + e.total);

  int get itemCount => state.items.length;

  void clear() => state = const CartState();

  void updateQuantity(String productId, int change) {
    if (change > 0) {
      incrementQuantity(productId);
    } else {
      decrementQuantity(productId);
    }
  }
}

/// A single cart provider shared across the app — accessed with a userId parameter for consistency.
final cartProvider = StateNotifierProvider.family.autoDispose<CartNotifier, CartState, String>((ref, userId) {
  return CartNotifier();
});
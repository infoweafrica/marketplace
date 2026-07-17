import 'package:equatable/equatable.dart';

class CartItem extends Equatable {
  final String productId;
  final String productName;
  final String productImage;
  final double price;
  final String currency;
  final String sellerId;
  final String sellerName;
  final int quantity;
  final int maxQuantity;
  final DateTime addedAt;

  const CartItem({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.currency,
    required this.sellerId,
    required this.sellerName,
    this.quantity = 1,
    this.maxQuantity = 10,
    required this.addedAt,
  });

  double get totalPrice => price * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(
      productId: productId,
      productName: productName,
      productImage: productImage,
      price: price,
      currency: currency,
      sellerId: sellerId,
      sellerName: sellerName,
      quantity: quantity ?? this.quantity,
      maxQuantity: maxQuantity,
      addedAt: addedAt,
    );
  }

  @override
  List<Object?> get props => [productId, quantity, price, currency];
}

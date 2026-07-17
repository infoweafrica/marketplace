import 'package:equatable/equatable.dart';

enum OrderStatus {
  pending,
  confirmed,
  processing,
  shipped,
  delivered,
  cancelled,
  disputed;

  String get displayName => switch (this) {
    OrderStatus.pending => 'Pending',
    OrderStatus.confirmed => 'Confirmed',
    OrderStatus.processing => 'Processing',
    OrderStatus.shipped => 'Shipped',
    OrderStatus.delivered => 'Delivered',
    OrderStatus.cancelled => 'Cancelled',
    OrderStatus.disputed => 'Disputed',
  };
}

enum PaymentStatus { unpaid, pending, paid, failed, refunded }

class Order extends Equatable {
  final String id;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;
  final String sellerId;
  final String sellerName;
  final List<OrderItem> items;
  final double totalAmount;
  final String currency;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final String? transactionId;
  final String? shippingAddress;
  final String? deliveryNotes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Order({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
    required this.sellerId,
    required this.sellerName,
    required this.items,
    required this.totalAmount,
    required this.currency,
    this.status = OrderStatus.pending,
    this.paymentStatus = PaymentStatus.unpaid,
    this.transactionId,
    this.shippingAddress,
    this.deliveryNotes,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [id, buyerId, sellerId, status, totalAmount];
}

class OrderItem extends Equatable {
  final String productId;
  final String productName;
  final String productImage;
  final double price;
  final int quantity;
  final String currency;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.quantity,
    required this.currency,
  });

  double get totalPrice => price * quantity;

  @override
  List<Object?> get props => [productId, quantity, price];
}

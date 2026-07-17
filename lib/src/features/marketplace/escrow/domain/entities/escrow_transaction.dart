/// Escrow transaction states matching the 3-step secure flow.
enum EscrowStatus {
  /// Step 0: Waiting for buyer to initiate payment
  pendingBuyerPayment,

  /// Step 1: Funds held by WeAfrica — seller can now deliver
  fundsHeld,

  /// Step 2: Seller has marked as delivered — awaiting buyer confirmation
  awaitingConfirmation,

  /// Step 3a: Buyer confirmed receipt — funds released to seller
  completed,

  /// Step 3b: Dispute raised — admin arbitration required
  disputed,

  /// Resolved by admin
  resolvedBuyer, // Buyer refunded
  resolvedSeller, // Seller paid

  /// Timed out or cancelled
  cancelled,
  expired,
}

class EscrowTransaction {
  final String id;
  final String listingId;
  final String listingTitle;
  final String buyerId;
  final String sellerId;
  final double amount;
  final String currency;
  final EscrowStatus status;
  final String? paymentProvider; // flutterwave, paychangu, airtel_money, tnm_mpamba
  final String? paymentReference;
  final DateTime createdAt;
  final DateTime? fundsHeldAt;
  final DateTime? deliveredAt;
  final DateTime? confirmedAt;
  final DateTime? completedAt;
  final DateTime? expiresAt; // Auto-cancel after 72 hours if no delivery
  final String? disputeReason;
  final String? disputeRaisedBy;
  final DateTime? disputeRaisedAt;
  final String? resolution;
  final String? resolutionNotes;

  const EscrowTransaction({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.buyerId,
    required this.sellerId,
    required this.amount,
    this.currency = 'MWK',
    this.status = EscrowStatus.pendingBuyerPayment,
    this.paymentProvider,
    this.paymentReference,
    required this.createdAt,
    this.fundsHeldAt,
    this.deliveredAt,
    this.confirmedAt,
    this.completedAt,
    this.expiresAt,
    this.disputeReason,
    this.disputeRaisedBy,
    this.disputeRaisedAt,
    this.resolution,
    this.resolutionNotes,
  });

  EscrowTransaction copyWith({
    EscrowStatus? status,
    String? paymentProvider,
    String? paymentReference,
    DateTime? fundsHeldAt,
    DateTime? deliveredAt,
    DateTime? confirmedAt,
    DateTime? completedAt,
    String? disputeReason,
    String? disputeRaisedBy,
    DateTime? disputeRaisedAt,
    String? resolution,
    String? resolutionNotes,
  }) {
    return EscrowTransaction(
      id: id,
      listingId: listingId,
      listingTitle: listingTitle,
      buyerId: buyerId,
      sellerId: sellerId,
      amount: amount,
      currency: currency,
      status: status ?? this.status,
      paymentProvider: paymentProvider ?? this.paymentProvider,
      paymentReference: paymentReference ?? this.paymentReference,
      createdAt: createdAt,
      fundsHeldAt: fundsHeldAt ?? this.fundsHeldAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      completedAt: completedAt ?? this.completedAt,
      expiresAt: expiresAt,
      disputeReason: disputeReason ?? this.disputeReason,
      disputeRaisedBy: disputeRaisedBy ?? this.disputeRaisedBy,
      disputeRaisedAt: disputeRaisedAt ?? this.disputeRaisedAt,
      resolution: resolution ?? this.resolution,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
    );
  }

  factory EscrowTransaction.fromJson(Map<String, dynamic> json) {
    return EscrowTransaction(
      id: json['id'] as String,
      listingId: json['listing_id'] as String,
      listingTitle: json['listing_title'] as String? ?? '',
      buyerId: json['buyer_id'] as String,
      sellerId: json['seller_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String? ?? 'MWK',
      status: _parseStatus(json['status'] as String?),
      paymentProvider: json['payment_provider'] as String?,
      paymentReference: json['payment_reference'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      fundsHeldAt: json['funds_held_at'] != null ? DateTime.parse(json['funds_held_at'] as String) : null,
      deliveredAt: json['delivered_at'] != null ? DateTime.parse(json['delivered_at'] as String) : null,
      confirmedAt: json['confirmed_at'] != null ? DateTime.parse(json['confirmed_at'] as String) : null,
      completedAt: json['completed_at'] != null ? DateTime.parse(json['completed_at'] as String) : null,
      expiresAt: json['expires_at'] != null ? DateTime.parse(json['expires_at'] as String) : null,
      disputeReason: json['dispute_reason'] as String?,
      disputeRaisedBy: json['dispute_raised_by'] as String?,
      disputeRaisedAt: json['dispute_raised_at'] != null ? DateTime.parse(json['dispute_raised_at'] as String) : null,
      resolution: json['resolution'] as String?,
      resolutionNotes: json['resolution_notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'listing_id': listingId,
      'listing_title': listingTitle,
      'buyer_id': buyerId,
      'seller_id': sellerId,
      'amount': amount,
      'currency': currency,
      'status': status.name,
      'payment_provider': paymentProvider,
      'payment_reference': paymentReference,
      'created_at': createdAt.toIso8601String(),
      'funds_held_at': fundsHeldAt?.toIso8601String(),
      'delivered_at': deliveredAt?.toIso8601String(),
      'confirmed_at': confirmedAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'dispute_reason': disputeReason,
      'dispute_raised_by': disputeRaisedBy,
      'dispute_raised_at': disputeRaisedAt?.toIso8601String(),
      'resolution': resolution,
      'resolution_notes': resolutionNotes,
    };
  }

  static EscrowStatus _parseStatus(String? status) {
    if (status == null) return EscrowStatus.pendingBuyerPayment;
    return EscrowStatus.values.firstWhere(
      (e) => e.name == status,
      orElse: () => EscrowStatus.pendingBuyerPayment,
    );
  }

  /// Whether the transaction is in a final state
  bool get isFinal => [
    EscrowStatus.completed,
    EscrowStatus.resolvedBuyer,
    EscrowStatus.resolvedSeller,
    EscrowStatus.cancelled,
    EscrowStatus.expired,
  ].contains(status);
}
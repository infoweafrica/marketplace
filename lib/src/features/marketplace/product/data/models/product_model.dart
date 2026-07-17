import '../../domain/entities/product.dart';

/// Product model for JSON serialization and Hive storage
class ProductModel {
  final String id;
  final String name;
  final String description;
  final double price;
  final String currency;
  final List<String> imageUrls;
  final String categoryId;
  final String categoryName;
  final String sellerId;
  final String sellerName;
  final int stockQuantity;
  final bool isAvailable;
  final double? rating;
  final int? reviewCount;
  final int viewCount;
  final int shareCount;
  final String? location;
  final String? countryCode;
  final DateTime createdAt;
  final DateTime updatedAt;
  DateTime? cachedAt;

  final bool isSponsored;
  final DateTime? sponsoredUntil;
  final int sponsoredPriority;
  final String condition;
  final DateTime? expiresAt;
  final bool autoRenewed;

  ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.currency,
    required this.imageUrls,
    required this.categoryId,
    required this.categoryName,
    required this.sellerId,
    required this.sellerName,
    required this.stockQuantity,
    required this.isAvailable,
    this.rating,
    this.reviewCount,
    this.viewCount = 0,
    this.shareCount = 0,
    this.location,
    this.countryCode,
    required this.createdAt,
    required this.updatedAt,
    this.cachedAt,
    this.isSponsored = false,
    this.sponsoredUntil,
    this.sponsoredPriority = 0,
    this.condition = 'New',
    this.expiresAt,
    this.autoRenewed = false,
  });

  /// Convert from JSON (API/Supabase response)
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      price: (json['price'] as num).toDouble(),
      currency: json['currency'] as String? ?? 'MWK',
      imageUrls:
          (json['image_urls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      categoryId: json['category_id'] as String? ?? '',
      categoryName: json['category_name'] as String? ?? '',
      sellerId: json['seller_id'] as String? ?? '',
      sellerName: json['seller_name'] as String? ?? '',
      stockQuantity: json['stock_quantity'] as int? ?? 0,
      isAvailable: json['is_available'] as bool? ?? true,
      rating: (json['rating'] as num?)?.toDouble(),
      reviewCount: json['review_count'] as int?,
      viewCount: json['view_count'] as int? ?? 0,
      shareCount: json['share_count'] as int? ?? 0,
      location: json['location'] as String?,
      countryCode: json['country_code'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      isSponsored: json['is_sponsored'] as bool? ?? false,
      sponsoredUntil: json['sponsored_until'] != null
          ? DateTime.parse(json['sponsored_until'] as String)
          : null,
      sponsoredPriority: json['sponsored_priority'] as int? ?? 0,
      condition: json['condition'] as String? ?? 'New',
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : null,
      autoRenewed: json['auto_renewed'] as bool? ?? false,
    );
  }

  /// Convert to JSON (API request)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'currency': currency,
      'image_urls': imageUrls,
      'category_id': categoryId,
      'category_name': categoryName,
      'seller_id': sellerId,
      'seller_name': sellerName,
      'stock_quantity': stockQuantity,
      'is_available': isAvailable,
      'rating': rating,
      'review_count': reviewCount,
      'view_count': viewCount,
      'share_count': shareCount,
      'location': location,
      'country_code': countryCode,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'condition': condition,
      'expires_at': expiresAt?.toIso8601String(),
      'auto_renewed': autoRenewed,
    };
  }

  /// Map to domain entity
  Product toEntity() {
    return Product(
      id: id,
      name: name,
      description: description,
      price: price,
      currency: currency,
      imageUrls: imageUrls,
      categoryId: categoryId,
      categoryName: categoryName,
      sellerId: sellerId,
      sellerName: sellerName,
      stockQuantity: stockQuantity,
      isAvailable: isAvailable,
      rating: rating,
      reviewCount: reviewCount,
      viewCount: viewCount,
      shareCount: shareCount,
      location: location,
      countryCode: countryCode,
      createdAt: createdAt,
      updatedAt: updatedAt,
      cachedAt: cachedAt,
      condition: condition,
      expiresAt: expiresAt,
      autoRenewed: autoRenewed,
    );
  }

  /// Create from domain entity
  factory ProductModel.fromEntity(Product entity) {
    return ProductModel(
      id: entity.id,
      name: entity.name,
      description: entity.description,
      price: entity.price,
      currency: entity.currency,
      imageUrls: entity.imageUrls,
      categoryId: entity.categoryId,
      categoryName: entity.categoryName,
      sellerId: entity.sellerId,
      sellerName: entity.sellerName,
      stockQuantity: entity.stockQuantity,
      isAvailable: entity.isAvailable,
      rating: entity.rating,
      reviewCount: entity.reviewCount,
      viewCount: entity.viewCount,
      shareCount: entity.shareCount,
      location: entity.location,
      countryCode: entity.countryCode,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      cachedAt: entity.cachedAt,
      condition: entity.condition,
      expiresAt: entity.expiresAt,
      autoRenewed: entity.autoRenewed,
    );
  }
}

/// Category model
class CategoryModel {
  final String id;
  final String name;
  final String? iconUrl;
  final String? description;
  final int productCount;
  final int sortOrder;

  CategoryModel({
    required this.id,
    required this.name,
    this.iconUrl,
    this.description,
    this.productCount = 0,
    this.sortOrder = 0,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      iconUrl: json['icon_url'] as String?,
      description: json['description'] as String?,
      productCount: json['product_count'] as int? ?? 0,
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  ProductCategory toEntity() {
    return ProductCategory(
      id: id,
      name: name,
      iconUrl: iconUrl,
      description: description,
      productCount: productCount,
      sortOrder: sortOrder,
    );
  }
}

import '../entities/product.dart';

/// Abstract repository for product operations
abstract class ProductRepository {
  /// Get paginated products, optionally filtered by category and search
  Future<List<Product>> getProducts({
    String? categoryId,
    String? searchQuery,
    int page,
    int limit,
    String? countryCode,
    String? sortBy,
    String? condition,
  });

  /// Get a single product by ID
  Future<Product?> getProductById(String id);

  /// Get featured / trending products
  Future<List<Product>> getFeaturedProducts({int limit = 10});

  /// Get all available categories
  Future<List<ProductCategory>> getCategories();

  /// Get products from a specific seller
  Future<List<Product>> getSellerProducts(
    String sellerId, {
    int page = 1,
    int limit = 20,
  });

  /// Search products with debounce (local cache fallback)
  Future<List<Product>> searchProducts(String query, {int limit = 20});

  /// Create a new product (seller)
  Future<Product> createProduct({
    required String name,
    required String description,
    required double price,
    required String currency,
    required List<String> imageUrls,
    required String categoryId,
    required String categoryName,
    required int stockQuantity,
    String? location,
  });

  /// Update an existing product (seller)
  Future<Product> updateProduct({
    required String id,
    String? name,
    String? description,
    double? price,
    List<String>? imageUrls,
    String? categoryId,
    String? categoryName,
    int? stockQuantity,
    bool? isAvailable,
    DateTime? expiresAt,
    bool? autoRenewed,
  });

  /// Delete a product (seller/admin)
  Future<void> deleteProduct(String id);

  /// Get cached products count (for offline indicator)
  Future<int> getCachedProductsCount();

  /// Fire-and-forget view counter — called once per product detail view.
  Future<void> incrementViewCount(String productId);

  /// Fire-and-forget share counter — called once per completed share action.
  Future<void> incrementShareCount(String productId);
}

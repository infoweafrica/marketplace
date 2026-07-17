import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/product.dart';
import 'product_provider.dart';

final productsByCategoryProvider = FutureProvider.family<List<Product>, String>(
  (ref, categoryId) async {
    final repo = ref.read(productRepositoryProvider);

    return repo.getProducts(categoryId: categoryId);
  },
);

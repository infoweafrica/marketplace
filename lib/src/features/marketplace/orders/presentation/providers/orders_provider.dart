import 'package:flutter_riverpod/flutter_riverpod.dart';

final ordersProvider = StateProvider<int>((ref) => 0);

final buyerOrdersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return [];
});

final sellerOrdersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return [];
});
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/delivery_repository.dart';
import '../../domain/entities/delivery_entities.dart';

export '../../data/delivery_repository.dart' show deliveryRepositoryProvider;

final myDriverProfileProvider = FutureProvider.autoDispose.family<DriverProfile?, String>((ref, userId) {
  return ref.watch(deliveryRepositoryProvider).getMyDriverProfile(userId);
});

final availableDeliveriesProvider = FutureProvider.autoDispose<List<Delivery>>((ref) {
  return ref.watch(deliveryRepositoryProvider).getAvailableDeliveries();
});

final myDeliveriesProvider = FutureProvider.autoDispose.family<List<Delivery>, String>((ref, driverId) {
  return ref.watch(deliveryRepositoryProvider).getMyDeliveries(driverId);
});

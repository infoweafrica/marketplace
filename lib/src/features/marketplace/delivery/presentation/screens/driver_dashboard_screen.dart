import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/delivery_entities.dart';
import '../providers/delivery_provider.dart';

class DriverDashboardScreen extends ConsumerStatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  ConsumerState<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends ConsumerState<DriverDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please sign in first.')));
    }
    final profileAsync = ref.watch(myDriverProfileProvider(user.uid));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Dashboard'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: 'Available'), Tab(text: 'My Deliveries')],
        ),
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (profile) {
          if (profile == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('You need a driver profile before you can accept deliveries.', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.push('/drivers/become-driver'),
                      child: const Text('Apply to Drive'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!profile.isActive) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.hourglass_top, size: 48, color: Colors.orange),
                    SizedBox(height: 12),
                    Text(
                      'Your driver application is pending approval.\nWe\'ll notify you once you\'re approved to start delivering.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return Column(
            children: [
              _OnlineToggle(profile: profile),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _AvailableDeliveriesTab(profile: profile),
                    _MyDeliveriesTab(profile: profile),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OnlineToggle extends ConsumerWidget {
  final DriverProfile profile;
  const _OnlineToggle({required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: profile.isOnline ? Colors.green.withValues(alpha: 0.08) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: profile.isOnline,
        onChanged: (v) async {
          await ref.read(deliveryRepositoryProvider).setOnlineStatus(profile.id, v);
          ref.invalidate(myDriverProfileProvider(profile.userId));
        },
        title: Text(profile.isOnline ? 'Online — visible for new deliveries' : 'Offline'),
      ),
    );
  }
}

class _AvailableDeliveriesTab extends ConsumerWidget {
  final DriverProfile profile;
  const _AvailableDeliveriesTab({required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!profile.isOnline) {
      return const Center(child: Text('Go online to see available deliveries.'));
    }
    final async = ref.watch(availableDeliveriesProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (deliveries) {
        if (deliveries.isEmpty) return const Center(child: Text('No deliveries available right now.'));
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: deliveries.length,
          itemBuilder: (context, i) {
            final d = deliveries[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (d.pickupAddress.isNotEmpty)
                      Text('Pickup: ${d.pickupAddress}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (d.deliveryAddress.isNotEmpty) Text('Deliver to: ${d.deliveryAddress}'),
                    const SizedBox(height: 6),
                    Text(
                      'Fee: ${CurrencyFormatter.format(d.deliveryFee, d.currency)}',
                      style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          await ref.read(deliveryRepositoryProvider).claimDelivery(d.id, profile.id);
                          ref.invalidate(availableDeliveriesProvider);
                          ref.invalidate(myDeliveriesProvider(profile.id));
                        },
                        child: const Text('Claim Delivery'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

Color _statusColor(String status) => switch (status) {
      'accepted' => Colors.blue,
      'picking_up' => Colors.purple,
      'in_transit' => Colors.indigo,
      'delivered' => Colors.green,
      'cancelled' || 'failed' => Colors.red,
      _ => Colors.orange,
    };

class _MyDeliveriesTab extends ConsumerWidget {
  final DriverProfile profile;
  const _MyDeliveriesTab({required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myDeliveriesProvider(profile.id));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (deliveries) {
        if (deliveries.isEmpty) return const Center(child: Text('You have no deliveries yet.'));
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: deliveries.length,
          itemBuilder: (context, i) {
            final d = deliveries[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(
                          d.deliveryAddress.isNotEmpty ? 'Deliver to: ${d.deliveryAddress}' : 'Delivery #${d.id.substring(0, 6)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: _statusColor(d.status).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                        child: Text(d.status.replaceAll('_', ' '), style: TextStyle(color: _statusColor(d.status), fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Text('Fee: ${CurrencyFormatter.format(d.deliveryFee, d.currency)}'),
                    if (_nextStatus(d.status) != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            await ref.read(deliveryRepositoryProvider).updateDeliveryStatus(d.id, _nextStatus(d.status)!);
                            ref.invalidate(myDeliveriesProvider(profile.id));
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _nextStatus(d.status) == 'delivered' ? Colors.green : null,
                          ),
                          child: Text(_nextActionLabel(d.status)!),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String? _nextStatus(String status) => switch (status) {
        'accepted' => 'picking_up',
        'picking_up' => 'in_transit',
        'in_transit' => 'delivered',
        _ => null,
      };

  String? _nextActionLabel(String status) => switch (status) {
        'accepted' => 'Mark Picked Up',
        'picking_up' => 'Start Delivery',
        'in_transit' => 'Mark Delivered',
        _ => null,
      };
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/orders_provider.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: _OrdersAppBar(),
        body: TabBarView(
          children: [
            _OrdersTab(type: _OrdersTabType.buyer),
            _OrdersTab(type: _OrdersTabType.seller),
            _DeliveryTab(),
          ],
        ),
      ),
    );
  }
}

enum _OrdersTabType { buyer, seller }

class _OrdersAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _OrdersAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 48);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: BackButton(),
      title: const Text('My Orders'),
      bottom: const TabBar(
        tabs: [
          Tab(text: 'Buyer'),
          Tab(text: 'Seller'),
          Tab(text: 'Delivery'),
        ],
      ),
    );
  }
}

class _OrdersTab extends ConsumerWidget {
  final _OrdersTabType type;

  const _OrdersTab({required this.type});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = type == _OrdersTabType.buyer
        ? ref.watch(buyerOrdersProvider)
        : ref.watch(sellerOrdersProvider);

    return ordersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('Failed to load orders: $error')),
      data: (orders) {
        if (orders.isEmpty) {
          return _EmptyOrders(
            icon: type == _OrdersTabType.buyer
                ? Icons.shopping_bag
                : Icons.store,
            title: type == _OrdersTabType.buyer
                ? 'No buyer orders yet'
                : 'No seller orders yet',
            subtitle: type == _OrdersTabType.buyer
                ? 'Items you buy will appear here.'
                : 'Orders from your customers will appear here.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            if (type == _OrdersTabType.buyer) {
              ref.invalidate(buyerOrdersProvider);
            } else {
              ref.invalidate(sellerOrdersProvider);
            }
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final order = orders[index];
              return _OrderCard(order: order);
            },
          ),
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final id = order['id']?.toString() ?? '';
    final status = order['status']?.toString() ?? 'pending';
    final paymentStatus = order['payment_status']?.toString() ?? 'unpaid';
    final amount = order['total_amount']?.toString() ?? '0';
    final currency = order['currency']?.toString() ?? 'MWK';
    final createdAt = order['created_at']?.toString() ?? '';

    return Card(
      child: ListTile(
        leading: const Icon(Icons.receipt_long),
        title: Text('Order ${id.length > 8 ? id.substring(0, 8) : id}'),
        subtitle: Text('$status · Payment: $paymentStatus\n$createdAt'),
        isThreeLine: true,
        trailing: Text(
          '$currency $amount',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _DeliveryTab extends StatelessWidget {
  const _DeliveryTab();

  @override
  Widget build(BuildContext context) {
    return const _EmptyOrders(
      icon: Icons.local_shipping,
      title: 'No deliveries yet',
      subtitle: 'Pickup and delivery tracking will appear here.',
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyOrders({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

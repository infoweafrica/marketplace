import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import '../providers/service_provider.dart';
import '../../data/service_repository.dart';

class MyServiceBookingsScreen extends ConsumerStatefulWidget {
  const MyServiceBookingsScreen({super.key});

  @override
  ConsumerState<MyServiceBookingsScreen> createState() => _MyServiceBookingsScreenState();
}

class _MyServiceBookingsScreenState extends ConsumerState<MyServiceBookingsScreen>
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

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        title: const Text('My Bookings'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: 'As Customer'), Tab(text: 'As Provider')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _CustomerBookingsTab(userId: user.uid),
          _ProviderBookingsTab(userId: user.uid),
        ],
      ),
    );
  }
}

Color _statusColor(String status) => switch (status) {
      'confirmed' => Colors.blue,
      'in_progress' => Colors.purple,
      'completed' => Colors.green,
      'cancelled' => Colors.grey,
      'disputed' => Colors.red,
      _ => Colors.orange,
    };

class _CustomerBookingsTab extends ConsumerWidget {
  final String userId;
  const _CustomerBookingsTab({required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myBookingsAsCustomerProvider(userId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (bookings) {
        if (bookings.isEmpty) return const Center(child: Text('You have no bookings yet.'));
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: bookings.length,
          itemBuilder: (context, i) {
            final b = bookings[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(b.scheduledDate != null
                    ? '${b.scheduledDate!.year}-${b.scheduledDate!.month.toString().padLeft(2, '0')}-${b.scheduledDate!.day.toString().padLeft(2, '0')}${b.scheduledTime != null ? ' at ${b.scheduledTime}' : ''}'
                    : 'Date TBD'),
                subtitle: Text('${b.currency} ${b.price?.toStringAsFixed(0) ?? '-'}'),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: _statusColor(b.status).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                  child: Text(b.status.replaceAll('_', ' '), style: TextStyle(color: _statusColor(b.status), fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ProviderBookingsTab extends ConsumerWidget {
  final String userId;
  const _ProviderBookingsTab({required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myBookingsAsProviderProvider(userId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (bookings) {
        if (bookings.isEmpty) return const Center(child: Text('No incoming bookings yet.'));
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: bookings.length,
          itemBuilder: (context, i) {
            final b = bookings[i];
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
                          b.scheduledDate != null
                              ? '${b.scheduledDate!.year}-${b.scheduledDate!.month.toString().padLeft(2, '0')}-${b.scheduledDate!.day.toString().padLeft(2, '0')}${b.scheduledTime != null ? ' at ${b.scheduledTime}' : ''}'
                              : 'Date TBD',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: _statusColor(b.status).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                        child: Text(b.status.replaceAll('_', ' '), style: TextStyle(color: _statusColor(b.status), fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ]),
                    if (b.customerNotes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text('Note: ${b.customerNotes}', style: TextStyle(color: Colors.grey[700])),
                    ],
                    const SizedBox(height: 10),
                    if (b.status == 'pending' || b.status == 'confirmed')
                      Row(children: [
                        if (b.status == 'pending') ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _updateStatus(ref, b.id, 'cancelled', userId),
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                              child: const Text('Decline'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _updateStatus(ref, b.id, 'confirmed', userId),
                              child: const Text('Confirm'),
                            ),
                          ),
                        ] else ...[
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _updateStatus(ref, b.id, 'completed', userId),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                              child: const Text('Mark Completed'),
                            ),
                          ),
                        ],
                      ]),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _updateStatus(WidgetRef ref, String bookingId, String status, String providerId) async {
    await ref.read(serviceRepositoryProvider).updateBookingStatus(bookingId, status);
    ref.invalidate(myBookingsAsProviderProvider(providerId));
  }
}

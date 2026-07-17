import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';
import '../providers/wallet_provider.dart';

class SellerEarningsScreen extends ConsumerWidget {
  const SellerEarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletAsync = ref.watch(walletProvider);
    final transactionsAsync = ref.watch(walletTransactionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Seller Earnings')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(walletProvider);
          ref.invalidate(walletTransactionsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            walletAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Failed to load: $e'),
              data: (wallet) {
                final totalEarned = (wallet?['total_earned'] as num?)?.toDouble() ?? 0;
                final currency = wallet?['currency']?.toString() ?? 'MWK';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Earned', style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 8),
                        Text(
                          CurrencyFormatter.format(totalEarned, currency),
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Text('Sales Income', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            transactionsAsync.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
              error: (e, _) => Text('Failed to load transactions: $e'),
              data: (transactions) {
                final income = transactions.where((t) => t['transaction_type'] == 'sale_income').toList();
                if (income.isEmpty) {
                  return const Card(
                    child: ListTile(
                      leading: Icon(Icons.trending_up),
                      title: Text('No sales income yet'),
                      subtitle: Text('Money from completed sales will appear here.'),
                    ),
                  );
                }
                return Column(
                  children: income.map((tx) {
                    final amount = (tx['amount'] as num?)?.toDouble() ?? 0;
                    final currency = tx['currency']?.toString() ?? 'MWK';
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.arrow_downward, color: Colors.green),
                        title: Text(CurrencyFormatter.format(amount, currency)),
                        subtitle: Text(tx['description']?.toString() ?? ''),
                        trailing: Text(tx['created_at']?.toString().split('T').first ?? ''),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

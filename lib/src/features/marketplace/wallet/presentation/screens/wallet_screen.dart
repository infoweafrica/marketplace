import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/wallet_provider.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletAsync = ref.watch(walletProvider);
    final transactionsAsync = ref.watch(walletTransactionsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Wallet'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(walletProvider);
          ref.invalidate(walletTransactionsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            walletAsync.when(
              loading: () => const _BalanceCard.loading(),
              error: (error, _) => _BalanceCard.error(userFacingMessage(error)),
              data: (wallet) => _BalanceCard(wallet: wallet),
            ),
            const SizedBox(height: 20),
            const _WalletActionTile(
              icon: Icons.arrow_circle_up,
              route: '/withdraw',
              title: 'Withdraw Funds',
              subtitle: 'Send your available balance to mobile money',
            ),
            const _WalletActionTile(
              icon: Icons.account_balance_wallet,
              route: '/seller-earnings',
              title: 'Seller Earnings',
              subtitle: 'Track money from your sales',
            ),
            const _WalletActionTile(
              icon: Icons.payments,
              route: '/payment-methods',
              title: 'Payment Methods',
              subtitle: 'Mobile money, card and bank options',
            ),
            const _WalletActionTile(
              icon: Icons.workspace_premium,
              route: '/premium-trusted',
              title: 'Premium Trusted',
              subtitle: 'Upgrade visibility and trust badge',
            ),
            const SizedBox(height: 20),
            Text(
              'Transactions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            transactionsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, _) => Text('Failed to load transactions: $error'),
              data: (transactions) {
                if (transactions.isEmpty) {
                  return const Card(
                    child: ListTile(
                      leading: Icon(Icons.receipt_long),
                      title: Text('No transactions yet'),
                      subtitle: Text('Your wallet history will appear here.'),
                    ),
                  );
                }

                return Column(
                  children: transactions
                      .map((tx) => _TransactionTile(tx: tx))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final Map<String, dynamic>? wallet;
  final bool isLoading;
  final String? error;

  const _BalanceCard({this.wallet}) : isLoading = false, error = null;
  const _BalanceCard.loading() : wallet = null, isLoading = true, error = null;
  const _BalanceCard.error(this.error) : wallet = null, isLoading = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final available = (wallet?['available_balance'] as num?)?.toDouble() ?? 0;
    final pending = (wallet?['pending_balance'] as num?)?.toDouble() ?? 0;
    final withdrawn = (wallet?['withdrawn_balance'] as num?)?.toDouble() ?? 0;
    final currency = wallet?['currency']?.toString() ?? 'MWK';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Text('Failed to load wallet: $error')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Available Balance', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                Text(
                  '$currency ${available.toStringAsFixed(0)}',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MiniBalance(
                        label: 'Pending',
                        value: pending,
                        currency: currency,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniBalance(
                        label: 'Withdrawn',
                        value: withdrawn,
                        currency: currency,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _MiniBalance extends StatelessWidget {
  final String label;
  final double value;
  final String currency;

  const _MiniBalance({
    required this.label,
    required this.value,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            const SizedBox(height: 4),
            Text(
              '$currency ${value.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? route;

  const _WalletActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.route,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: route == null ? null : () => context.push(route!),
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final Map<String, dynamic> tx;

  const _TransactionTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final amount = (tx['amount'] as num?)?.toDouble() ?? 0;
    final currency = tx['currency']?.toString() ?? 'MWK';
    final type = tx['transaction_type']?.toString() ?? 'transaction';
    final status = tx['status']?.toString() ?? '';
    final description = tx['description']?.toString() ?? '';
    final createdAt = tx['created_at']?.toString() ?? '';

    return Card(
      child: ListTile(
        leading: const Icon(Icons.receipt_long),
        title: Text('$currency ${amount.toStringAsFixed(0)} · $type'),
        subtitle: Text('$description\n$status · $createdAt'),
        isThreeLine: true,
      ),
    );
  }
}

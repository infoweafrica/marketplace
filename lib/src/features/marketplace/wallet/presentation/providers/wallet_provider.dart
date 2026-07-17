import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/wallet_repository.dart';

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository();
});

final walletProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  return ref.read(walletRepositoryProvider).fetchWallet();
});

final walletTransactionsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.read(walletRepositoryProvider).fetchTransactions();
});

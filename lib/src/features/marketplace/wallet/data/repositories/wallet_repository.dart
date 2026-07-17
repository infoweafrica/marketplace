import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../../core/network/supabase_database_datasource.dart';

class WalletRepository {
  final SupabaseDatabaseDataSource _database = SupabaseDatabaseDataSource(
    dio: Dio(),
  );

  Future<Map<String, dynamic>?> fetchWallet() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final wallets = await _database.fetch(
      'seller_wallets',
      filters: {'user_id': 'eq.${user.uid}'},
      limit: 1,
    );

    if (wallets.isEmpty) return null;
    return wallets.first;
  }

  Future<List<Map<String, dynamic>>> fetchTransactions() async {
    final wallet = await fetchWallet();
    if (wallet == null) return [];

    final walletId = wallet['id'];

    return _database.fetch(
      'wallet_transactions',
      filters: {'wallet_id': 'eq.$walletId'},
      orderBy: 'created_at.desc',
      limit: 50,
    );
  }

  /// Requests a withdrawal — atomic on the DB side (see
  /// request_withdrawal RPC): checks available balance, deducts it, and
  /// records the withdrawal + ledger entry together or not at all.
  Future<String> requestWithdrawal({
    required double amount,
    required String method,
    String? recipientPhone,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('You must be signed in to withdraw funds.');
    }
    final result = await _database.rpc(
      'request_withdrawal',
      params: {
        'p_user_id': user.uid,
        'p_amount': amount,
        'p_method': method,
        'p_recipient_phone': recipientPhone,
      },
    );
    return result.toString();
  }
}

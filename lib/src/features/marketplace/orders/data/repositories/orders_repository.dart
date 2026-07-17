import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../../core/network/supabase_database_datasource.dart';

class OrdersRepository {
  final SupabaseDatabaseDataSource _database = SupabaseDatabaseDataSource(
    dio: Dio(),
  );

  Future<List<Map<String, dynamic>>> fetchBuyerOrders() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    return _database.fetch(
      'orders',
      filters: {'buyer_id': 'eq.${user.uid}'},
      orderBy: 'created_at.desc',
      limit: 50,
    );
  }

  Future<List<Map<String, dynamic>>> fetchSellerOrders() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    return _database.fetch(
      'orders',
      filters: {'seller_id': 'eq.${user.uid}'},
      orderBy: 'created_at.desc',
      limit: 50,
    );
  }
}

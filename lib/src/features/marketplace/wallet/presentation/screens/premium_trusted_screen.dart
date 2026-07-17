import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../../core/network/supabase_database_datasource.dart';

class PremiumTrustedScreen extends StatefulWidget {
  const PremiumTrustedScreen({super.key});

  @override
  State<PremiumTrustedScreen> createState() => _PremiumTrustedScreenState();
}

class _PremiumTrustedScreenState extends State<PremiumTrustedScreen> {
  bool _loading = false;

  Future<void> _requestPremiumTrusted() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _loading = true);

    try {
      final db = SupabaseDatabaseDataSource(dio: Dio());

      await db.insert('identity_verifications', {
        'user_id': user.uid,
        'verification_type': 'premium_trusted',
        'government_id_type': 'premium_trusted_request',
        'verification_status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Premium Trusted request submitted')),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Request failed: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('Premium Trusted'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.workspace_premium),
              title: Text('Premium Trusted Badge'),
              subtitle: Text(
                'Show buyers that your business is verified and trusted.',
              ),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.trending_up),
              title: Text('Higher Visibility'),
              subtitle: Text(
                'Premium trusted sellers can appear higher in search and home recommendations.',
              ),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.verified_user),
              title: Text('Trust Protection'),
              subtitle: Text(
                'Combine ID verification, business verification and reviews.',
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loading ? null : _requestPremiumTrusted,
            icon: const Icon(Icons.workspace_premium),
            label: Text(_loading ? 'Submitting...' : 'Request Premium Trusted'),
          ),
        ],
      ),
    );
  }
}

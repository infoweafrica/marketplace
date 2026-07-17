import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';

class PrivacySecurityScreen extends ConsumerWidget {
  const PrivacySecurityScreen({super.key});

  Future<void> _sendPasswordReset(BuildContext context, String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset link sent to $email')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send reset link: $e')),
      );
    }
  }

  Widget _statusRow(BuildContext context, String title, bool verified, String route) {
    return ListTile(
      leading: Icon(
        verified ? Icons.verified : Icons.radio_button_unchecked,
        color: verified ? Colors.green : Colors.grey,
      ),
      title: Text(title),
      subtitle: Text(verified ? 'Verified' : 'Not verified'),
      trailing: const Icon(Icons.chevron_right, size: 18),
      onTap: () => context.push(route),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & Security')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Verification', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                _statusRow(context, 'ID Verification', user?.idVerified ?? false, '/id-verification'),
                const Divider(height: 1),
                _statusRow(context, 'Business Verification', user?.businessVerified ?? false, '/business-verification'),
                const Divider(height: 1),
                _statusRow(context, 'Premium Trusted', user?.premiumTrusted ?? false, '/premium-trusted'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Account Security', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Change Password'),
              subtitle: Text(
                (user?.email != null && user!.email!.isNotEmpty)
                    ? 'Send a reset link to ${user.email}'
                    : 'Add an email to your profile to enable password reset',
              ),
              enabled: user?.email != null && user!.email!.isNotEmpty,
              onTap: (user?.email != null && user!.email!.isNotEmpty)
                  ? () => _sendPasswordReset(context, user.email!)
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.phone_android),
              title: const Text('Phone Number'),
              subtitle: Text(
                (user?.phoneNumber.isNotEmpty ?? false) ? user!.phoneNumber : 'Not set',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

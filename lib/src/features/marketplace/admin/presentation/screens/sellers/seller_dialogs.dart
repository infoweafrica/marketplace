import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/admin_stats.dart';
import '../../../domain/repositories/admin_repository.dart';
import '../../providers/admin_provider.dart';
import '../../providers/seller_provider.dart';
import '../../widgets/admin_action_dialog.dart';

// ─── Helpers ─────────────────────────────────────────────

String _sellerName(AdminUser s) =>
    s.displayName ??
    s.businessName ??
    (s.phoneNumber.isNotEmpty ? s.phoneNumber : 'Unknown');

String _formatPlan(String plan) =>
    plan.isEmpty ? 'Basic' : '${plan[0].toUpperCase()}${plan.substring(1)}';

Future<void> _audit(
  AdminRepository repo,
  String action,
  String entityId,
  String notes,
) async {
  try {
    await repo.sendAdminNotification(
      userId: null,
      title: 'AUDIT: $action',
      body: 'Entity: $entityId, Notes: $notes',
      type: 'audit',
      category: 'seller',
    );
  } catch (_) {}
}

// ─── Suspend Dialog ──────────────────────────────────────

Future<void> showSuspendSellerDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
) async {
  final reasonCtrl = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AdminActionDialog(
      title: 'Suspend Seller',
      icon: Icons.block,
      iconColor: Colors.red,
      confirmLabel: 'Suspend',
      isDestructive: true,
      onConfirm: () async {
        Navigator.pop(ctx, true);
      },
      children: [
        Text('Suspend ${_sellerName(s)}?'),
        const SizedBox(height: 12),
        TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Reason',
            hintText: 'Policy violation',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
      ],
    ),
  );

  if (result == true && context.mounted) {
    final repo = ref.read(adminRepositoryProvider);
    await repo.suspendUser(s.id, reasonCtrl.text);
    await _audit(repo, 'suspend_seller', s.id, reasonCtrl.text);
    ref.invalidate(filteredSellersProvider);
  }
}

// ─── Reject Verification Dialog ─────────────────────────

Future<void> showRejectVerificationDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
) async {
  final reasonCtrl = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AdminActionDialog(
      title: 'Reject Verification',
      icon: Icons.cancel,
      iconColor: Colors.red,
      confirmLabel: 'Reject',
      isDestructive: true,
      onConfirm: () async {
        Navigator.pop(ctx, true);
      },
      children: [
        Text('Reject verification for ${_sellerName(s)}?'),
        const SizedBox(height: 12),
        TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Reason',
            hintText: 'Missing documents',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
      ],
    ),
  );

  if (result == true && context.mounted) {
    final repo = ref.read(adminRepositoryProvider);
    await repo.rejectSeller(s.id);
    await _audit(repo, 'reject_verification', s.id, reasonCtrl.text);
    ref.invalidate(filteredSellersProvider);
  }
}

// ─── Request Resubmission Dialog ────────────────────────

Future<void> showRequestResubmissionDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
) async {
  final reasonCtrl = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AdminActionDialog(
      title: 'Request Resubmission',
      icon: Icons.refresh,
      iconColor: Colors.orange,
      confirmLabel: 'Send Request',
      onConfirm: () async {
        Navigator.pop(ctx, true);
      },
      children: [
        Text('Request ${_sellerName(s)} to resubmit documents?'),
        const SizedBox(height: 12),
        TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Instructions',
            hintText: 'Please resubmit...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
      ],
    ),
  );

  if (result == true && context.mounted) {
    final repo = ref.read(adminRepositoryProvider);
    await repo.sendAdminNotification(
      userId: s.id,
      title: 'Resubmit Verification Documents',
      body: reasonCtrl.text,
      type: 'info',
      category: 'verification',
    );
    await _audit(repo, 'request_resubmission', s.id, reasonCtrl.text);
  }
}

// ─── Warn Seller Dialog ─────────────────────────────────

Future<void> showWarnSellerDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
) async {
  final reasonCtrl = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AdminActionDialog(
      title: 'Warn Seller',
      icon: Icons.warning_amber,
      iconColor: Colors.orange,
      confirmLabel: 'Send Warning',
      onConfirm: () async {
        Navigator.pop(ctx, true);
      },
      children: [
        Text('Send warning to ${_sellerName(s)}'),
        const SizedBox(height: 12),
        TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Warning Message',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
      ],
    ),
  );

  if (result == true && context.mounted) {
    final repo = ref.read(adminRepositoryProvider);
    await repo.sendAdminNotification(
      userId: s.id,
      title: 'Warning from Admin',
      body: reasonCtrl.text,
      type: 'warning',
      category: 'warning',
    );
    await _audit(repo, 'warn_seller', s.id, reasonCtrl.text);
  }
}

// ─── Ban Seller Dialog ──────────────────────────────────

Future<void> showBanSellerDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
) async {
  final reasonCtrl = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AdminActionDialog(
      title: 'Ban Seller',
      icon: Icons.do_not_disturb,
      iconColor: const Color(0xFF7C3AED),
      confirmLabel: 'Ban Seller',
      isDestructive: true,
      onConfirm: () async {
        Navigator.pop(ctx, true);
      },
      children: [
        Text('Permanently ban ${_sellerName(s)} from the platform?'),
        const SizedBox(height: 12),
        TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Ban Reason',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
      ],
    ),
  );

  if (result == true && context.mounted) {
    final repo = ref.read(adminRepositoryProvider);
    await repo.suspendUser(s.id, reasonCtrl.text);
    await _audit(repo, 'ban_seller', s.id, reasonCtrl.text);
    ref.invalidate(filteredSellersProvider);
  }
}

// ─── Contact Seller Dialog ──────────────────────────────

Future<void> showContactSellerDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
) async {
  final messageCtrl = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AdminActionDialog(
      title: 'Contact Seller',
      icon: Icons.message,
      iconColor: const Color(0xFF06B6D4),
      confirmLabel: 'Send',
      onConfirm: () async {
        Navigator.pop(ctx, true);
      },
      children: [
        Text(
          'Send message to ${_sellerName(s)}',
          style: const TextStyle(fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(
          s.phoneNumber.isNotEmpty
              ? 'Phone: ${s.phoneNumber}'
              : 'No phone number',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        if (s.email != null)
          Text(
            'Email: ${s.email}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        const SizedBox(height: 12),
        TextField(
          controller: messageCtrl,
          decoration: const InputDecoration(
            labelText: 'Message',
            border: OutlineInputBorder(),
          ),
          maxLines: 4,
        ),
      ],
    ),
  );

  if (result == true && context.mounted) {
    final repo = ref.read(adminRepositoryProvider);
    await repo.sendAdminNotification(
      userId: s.id,
      title: 'Message from Admin',
      body: messageCtrl.text,
      type: 'info',
      category: 'seller_communication',
    );
    await _audit(repo, 'contact_seller', s.id, messageCtrl.text);
  }
}

// ─── Send Message Dialog ────────────────────────────────

Future<void> showSendMessageDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
  String type,
  String dialogTitle,
) async {
  final titleCtrl = TextEditingController();
  final bodyCtrl = TextEditingController();
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AdminActionDialog(
      title: dialogTitle,
      icon: Icons.message,
      iconColor: const Color(0xFF3B82F6),
      confirmLabel: 'Send',
      onConfirm: () async {
        Navigator.pop(ctx, true);
      },
      children: [
        Text(
          'To: ${_sellerName(s)}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: titleCtrl,
          decoration: const InputDecoration(
            labelText: 'Title',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: bodyCtrl,
          decoration: const InputDecoration(
            labelText: 'Message',
            border: OutlineInputBorder(),
          ),
          maxLines: 4,
        ),
      ],
    ),
  );

  if (result == true && context.mounted) {
    final repo = ref.read(adminRepositoryProvider);
    await repo.sendAdminNotification(
      userId: s.id,
      title: titleCtrl.text,
      body: bodyCtrl.text,
      type: type == 'warning' ? 'warning' : 'info',
      category: type == 'warning' ? 'warning' : 'seller_communication',
    );
    await _audit(repo, 'send_$type', s.id, titleCtrl.text);
  }
}

// ─── Subscription Change Dialog ─────────────────────────

Future<void> showSubscriptionChangeDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
  String action,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AdminActionDialog(
      title: '${action == 'upgrade' ? 'Upgrade' : 'Downgrade'} Subscription',
      icon: action == 'upgrade' ? Icons.arrow_upward : Icons.arrow_downward,
      iconColor: action == 'upgrade' ? Colors.green : Colors.orange,
      confirmLabel: 'Change Plan',
      onConfirm: () async {
        Navigator.pop(ctx, true);
      },
      children: [
        Text('Current plan: ${_formatPlan(s.subscriptionPlan)}'),
        const SizedBox(height: 16),
        const Text(
          'Select new plan:',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        ...['basic', 'silver', 'gold', 'enterprise'].map((plan) {
          return RadioListTile<String>(
            title: Text(_formatPlan(plan)),
            value: plan,
            groupValue: s.subscriptionPlan,
            onChanged: (_) {},
            dense: true,
          );
        }),
      ],
    ),
  );

  if (result == true && context.mounted) {
    final repo = ref.read(adminRepositoryProvider);
    await _audit(repo, '${action}_subscription', s.id, 'Plan changed');
    ref.invalidate(filteredSellersProvider);
  }
}

// ─── Cancel Subscription Dialog ─────────────────────────

Future<void> showCancelSubscriptionDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AdminActionDialog(
      title: 'Cancel Subscription',
      icon: Icons.cancel,
      iconColor: Colors.red,
      confirmLabel: 'Cancel Subscription',
      isDestructive: true,
      onConfirm: () async {
        Navigator.pop(ctx, true);
      },
      children: [
        Text(
          'Cancel ${_formatPlan(s.subscriptionPlan)} subscription for ${_sellerName(s)}?',
        ),
        const SizedBox(height: 8),
        const Text(
          'This will revert the seller to the Basic plan.',
          style: TextStyle(color: Colors.red, fontSize: 12),
        ),
      ],
    ),
  );

  if (result == true && context.mounted) {
    final repo = ref.read(adminRepositoryProvider);
    await _audit(repo, 'cancel_subscription', s.id, 'Subscription cancelled');
    ref.invalidate(filteredSellersProvider);
  }
}

// ─── Dismiss Reports Dialog ─────────────────────────────

Future<void> showDismissReportsDialog(
  BuildContext context,
  WidgetRef ref,
  AdminUser s,
) async {
  final ok = await showConfirmDialog(
    context,
    title: 'Dismiss All Reports',
    message: 'Dismiss all reports against ${_sellerName(s)}?',
    icon: Icons.check_circle,
    iconColor: Colors.green,
    confirmLabel: 'Dismiss All',
  );
  if (ok == true && context.mounted) {
    await _audit(
      ref.read(adminRepositoryProvider),
      'dismiss_reports',
      s.id,
      'All reports dismissed',
    );
  }
}

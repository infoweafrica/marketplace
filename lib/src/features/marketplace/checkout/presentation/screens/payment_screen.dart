import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/domain/entities/user.dart';
import 'package:weafrica_marketplace/src/features/marketplace/cart/presentation/providers/cart_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/notifications/presentation/services/notification_service.dart';
import 'package:weafrica_marketplace/src/features/marketplace/payments/domain/entities/payment.dart';
import 'package:weafrica_marketplace/src/features/marketplace/payments/presentation/providers/payment_provider.dart';
import 'package:weafrica_marketplace/src/shared_widgets/loading_button.dart';

enum PaymentStep { reviewing, processing, success, failed, pendingConfirmation }

class PaymentScreen extends ConsumerStatefulWidget {
  final String orderId;
  final double amount;
  final String currency;
  final String? sellerId;

  const PaymentScreen({
    super.key,
    required this.orderId,
    required this.amount,
    this.currency = 'MWK',
    this.sellerId,
  });

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  final _phoneCtrl = TextEditingController();
  PaymentStep _step = PaymentStep.reviewing;
  String? _transactionId;
  String? _error;
  bool get _isProcessing => _step == PaymentStep.processing;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        leading: _isProcessing
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.canPop(context)
                    ? context.canPop()
                          ? context.pop()
                          : context.go('/')
                    : context.go('/checkout'),
              ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_step == PaymentStep.reviewing)
              _buildReviewStep(theme, user)
            else if (_step == PaymentStep.processing)
              _buildProcessingStep(theme)
            else if (_step == PaymentStep.success)
              _buildResultStep(theme, true)
            else if (_step == PaymentStep.failed)
              _buildResultStep(theme, false)
            else if (_step == PaymentStep.pendingConfirmation)
              _buildPendingConfirmationStep(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewStep(ThemeData theme, WeAfricaUser? user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order #${_shortId(widget.orderId)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Amount',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  CurrencyFormatter.format(widget.amount, widget.currency),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Mobile Money Payment',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          // This screen only ever runs the PayChangu mobile-money charge — the
          // choice between Cash on Delivery / Pay on Collection / mobile money
          // happens one step earlier, at checkout. Listing those options again
          // here (with a permanent green checkmark on all of them) previously
          // implied a user could still pick "Cash on Delivery" on this screen
          // and avoid being charged, which isn't true — this screen always
          // charges via PayChangu regardless of which tile was tapped.
          'PayChangu will automatically route your payment to Airtel Money or TNM Mpamba based on your number.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        _paymentOption(
          Icons.phone_android,
          'Airtel Money',
          'Supported',
        ),
        _paymentOption(
          Icons.account_balance_wallet,
          'TNM Mpamba',
          'Supported',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Mobile Money Phone Number',
            hintText: '+265 88 123 4567',
            prefixIcon: const Icon(Icons.phone_android),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            helperText: user?.phoneNumber.isNotEmpty == true
                ? 'Using: ${user?.phoneNumber}'
                : null,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'How it works',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        _infoRow('1', 'Enter your mobile money number', theme),
        _infoRow('2', 'Confirm payment through PayChangu', theme),
        _infoRow(
          '3',
          'Use Airtel Money, TNM Mpamba, card, COD, or collection',
          theme,
        ),
        _infoRow('4', 'Your order will be confirmed after payment', theme),
        const SizedBox(height: 24),
        LoadingButton(
          isLoading: false,
          onPressed: () =>
              _processPayment(user?.phoneNumber ?? _phoneCtrl.text.trim()),
          label:
              'Pay ${CurrencyFormatter.format(widget.amount, widget.currency)}',
          icon: Icons.credit_card,
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _error!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildProcessingStep(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 80),
          const CircularProgressIndicator(strokeWidth: 3),
          const SizedBox(height: 24),
          Text(
            'Processing PayChangu Payment',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please wait...',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(
                    Icons.phone_android,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Check your phone or payment app',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Complete Airtel Money, TNM Mpamba, card, COD, or collection confirmation',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultStep(ThemeData theme, bool success) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 80),
          Icon(
            success ? Icons.check_circle : Icons.cancel,
            size: 80,
            color: success ? Colors.green : Colors.red,
          ),
          const SizedBox(height: 24),
          Text(
            success ? 'Payment Successful' : 'Payment Failed',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            success
                ? 'Your order has been confirmed'
                : _error ?? 'Payment could not be completed',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (success) ...[
            const SizedBox(height: 8),
            Text(
              'Transaction: ${_transactionId ?? widget.orderId}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => Navigator.canPop(context)
                ? context.canPop()
                      ? context.pop()
                      : context.go('/')
                : context.go('/checkout'),
            child: Text(success ? 'Continue Shopping' : 'Try Again'),
          ),
          if (success)
            TextButton(
              onPressed: () => context.go('/orders'),
              child: const Text('View My Orders'),
            ),
        ],
      ),
    );
  }

  Widget _buildPendingConfirmationStep(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 80),
          Icon(Icons.hourglass_top, size: 80, color: Colors.orange.shade700),
          const SizedBox(height: 24),
          Text(
            'Still Confirming',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Your mobile money confirmation is taking longer than usual. '
            'If you approved the prompt on your phone, your order will update '
            'automatically — check My Orders in a few minutes.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(
            'Transaction: ${_transactionId ?? widget.orderId}',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => context.go('/orders'),
            child: const Text('View My Orders'),
          ),
        ],
      ),
    );
  }

  Future<void> _processPayment(String phoneNumber) async {
    if (phoneNumber.isEmpty) {
      setState(() => _error = 'Please enter a valid phone number');
      return;
    }
    setState(() {
      _step = PaymentStep.processing;
      _error = null;
    });

    try {
      final user = ref.read(currentUserProvider);

      // Use the PayChangu payment provider (stays in-app)
      final paymentNotifier = ref.read(paymentNotifierProvider.notifier);

      await paymentNotifier.initiatePayment(
        PaymentRequest(
          orderId: widget.orderId,
          amount: widget.amount,
          currency: widget.currency,
          phoneNumber: phoneNumber,
          provider: PaymentProvider.paychangu,
          description: 'Order #${_shortId(widget.orderId)}',
          customerName: user?.displayName ?? 'Customer',
          customerEmail: user?.email,
        ),
      );

      var result = ref.read(paymentNotifierProvider).result;
      _transactionId = result?.transactionId ?? '';

      if (result?.status == PaymentStatus.failed || result == null) {
        setState(() {
          _step = PaymentStep.failed;
          _error =
              result?.message ??
              'Payment was not successful. Please try again.';
        });
        return;
      }

      // A mobile-money charge being "accepted" only means the USSD prompt was
      // sent — the customer still has to approve it on their phone. Trusting
      // that as final success let a buyer see "Payment Successful" before
      // any money had actually moved. Poll the gateway's own verify endpoint
      // (real server-side truth, not the client-side charge-request flag)
      // until it actually resolves, instead of declaring success early.
      if (result.status != PaymentStatus.success && (_transactionId?.isNotEmpty ?? false)) {
        const maxAttempts = 8;
        for (var attempt = 0; attempt < maxAttempts; attempt++) {
          await Future.delayed(const Duration(seconds: 4));
          if (!mounted) return;
          await ref
              .read(paymentNotifierProvider.notifier)
              .checkTransactionStatus(_transactionId!);
          result = ref.read(paymentNotifierProvider).result;
          if (result?.status == PaymentStatus.success ||
              result?.status == PaymentStatus.failed) {
            break;
          }
        }
      }

      if (result?.status == PaymentStatus.success) {
        if (widget.sellerId != null) {
          ref
              .read(notificationServiceProvider)
              .newOrderReceived(widget.sellerId!, widget.orderId);
        }
        if (user != null) {
          ref.read(cartProvider(user.uid).notifier).clear();
        }
        setState(() => _step = PaymentStep.success);
      } else if (result?.status == PaymentStatus.failed) {
        setState(() {
          _step = PaymentStep.failed;
          _error =
              result?.message ??
              'Payment was not successful. Please try again.';
        });
      } else {
        // Still pending after the polling window — don't claim success or
        // failure; the order stays unpaid until verified for real.
        setState(() => _step = PaymentStep.pendingConfirmation);
      }
    } catch (e) {
      setState(() {
        _step = PaymentStep.failed;
        _error = 'Payment processing error: $e';
      });
    }
  }

  Widget _paymentOption(IconData icon, String title, String subtitle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: Colors.green),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.check_circle_outline, color: Colors.green),
      ),
    );
  }

  Widget _infoRow(String number, String text, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }

  String _shortId(String id) => id.length > 8 ? id.substring(0, 8) : id;
}

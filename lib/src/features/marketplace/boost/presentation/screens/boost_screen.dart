import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/core/utils/vat_calculator.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/payments/domain/entities/payment.dart';
import 'package:weafrica_marketplace/src/features/marketplace/payments/presentation/providers/payment_provider.dart';
import '../../domain/entities/monetization_product.dart';
import '../providers/boost_provider.dart';
import '../../../ads/rewarded_ad_controller.dart';

/// Boost / Promotional Upgrade Screen — Aligned with Master Product Specification
class BoostScreen extends ConsumerStatefulWidget {
  final String targetId;
  final String targetName;

  const BoostScreen({super.key, required this.targetId, required this.targetName});

  @override
  ConsumerState<BoostScreen> createState() => _BoostScreenState();
}

class _BoostScreenState extends ConsumerState<BoostScreen> {
  bool _showPaymentSheet = false;
  MonetizationProduct? _selectedProduct;
  final _phoneCtrl = TextEditingController();
  String? _paymentError;
  bool _isWatchingAd = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isProcessing = ref.watch(paymentProcessingProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(
        title: const Text('Promote Listing', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeaderCard(theme),
                const SizedBox(height: 16),
                _buildFreeAdBoostCard(theme),
                const SizedBox(height: 20),
                _buildSectionLabel(theme, '🔥 INDIVIDUAL AD UPGRADES'),
                const SizedBox(height: 10),
                _buildProductCard(theme, product: MonetizationProduct.spotlight3Day, icon: Icons.flash_on, color: const Color(0xFFFFB300), extraInfo: 'Appears in top banner carousel above search results', isProcessing: isProcessing),
                const SizedBox(height: 10),
                _buildProductCard(theme, product: MonetizationProduct.spotlight7Day, icon: Icons.auto_awesome, color: const Color(0xFFFF6D00), extraInfo: 'Maximum visibility — best value for serious sellers', highlightTag: 'BEST VALUE', isProcessing: isProcessing),
                const SizedBox(height: 10),
                _buildProductCard(theme, product: MonetizationProduct.urgent7Day, icon: Icons.warning_amber, color: const Color(0xFFD32F2F), extraInfo: 'Red 🚨 URGENT SALE badge on listing card', isProcessing: isProcessing),
                const SizedBox(height: 10),
                _buildProductCard(theme, product: MonetizationProduct.bumpUp5Pack, icon: Icons.refresh, color: const Color(0xFF4CAF50), extraInfo: 'Auto-refreshes to top of search daily for 5 days', isProcessing: isProcessing),
                const SizedBox(height: 28),
                _buildSectionLabel(theme, '🏪 MERCHANT STOREFRONT SUBSCRIPTIONS'),
                const SizedBox(height: 10),
                _buildProductCard(theme, product: MonetizationProduct.silverMonthly, icon: Icons.store, color: const Color(0xFF78909C), extraInfo: 'Up to 100 active ads • CSV bulk upload • Custom store URL', isSubscription: true, isProcessing: isProcessing),
                const SizedBox(height: 10),
                _buildProductCard(theme, product: MonetizationProduct.goldMonthly, icon: Icons.business, color: const Color(0xFF1A237E), extraInfo: 'Unlimited ads • REST API • Branded banner • Full analytics', isSubscription: true, highlightTag: 'ENTERPRISE', isProcessing: isProcessing),
                const SizedBox(height: 20),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => context.pop(),
                    style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), side: const BorderSide(color: Colors.grey)),
                    child: const Text('Skip Upgrades (Submit standard listing)', style: TextStyle(color: Colors.grey)),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFFFE0B2))),
                  child: const Row(children: [
                    Icon(Icons.info_outline, color: Color(0xFFE65100), size: 20),
                    SizedBox(width: 10),
                    Expanded(child: Text('All promotional fees include 17.5% MRA Digital Service Tax.', style: TextStyle(fontSize: 12, color: Color(0xFFE65100)))),
                  ]),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
          if (_showPaymentSheet && _selectedProduct != null) _buildPaymentInterceptorSheet(theme, isProcessing),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: WeAfricaTheme.goldGradient, borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        const Icon(Icons.trending_up, color: Color(0xFF0F172A), size: 40),
        const SizedBox(height: 8),
        Text('Boost "${widget.targetName}"', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        const Text('Choose a promotional tier to get more views and sell faster', style: TextStyle(fontSize: 13, color: Color(0xFF555555)), textAlign: TextAlign.center),
      ]),
    );
  }

  Widget _buildFreeAdBoostCard(ThemeData theme) {
    final hasActiveBoostAsync = ref.watch(hasActiveBoostProvider(widget.targetId));
    final alreadyBoosted = hasActiveBoostAsync.valueOrNull ?? false;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.green, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.play_circle_fill, color: Colors.green, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Watch an Ad — Boost Free for 24h', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.green)),
                  const SizedBox(height: 2),
                  Text(
                    alreadyBoosted ? 'This listing already has an active boost.' : 'No cost — just watch a short video ad.',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: (alreadyBoosted || _isWatchingAd) ? null : _watchAdForFreeBoost,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: _isWatchingAd
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Watch', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  void _watchAdForFreeBoost() {
    setState(() => _isWatchingAd = true);
    RewardedAdController.showForReward(
      onRewardEarned: () async {
        try {
          await ref.read(monetizationRepositoryProvider).applyFreeAdBoost(listingId: widget.targetId);
          ref.invalidate(hasActiveBoostProvider(widget.targetId));
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('🎉 Listing boosted for 24 hours!'), backgroundColor: Colors.green),
          );
        } catch (e) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to apply boost: $e')),
          );
        } finally {
          if (mounted) setState(() => _isWatchingAd = false);
        }
      },
      onFailed: (message) {
        if (!mounted) return;
        setState(() => _isWatchingAd = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      },
    );
  }

  Widget _buildSectionLabel(ThemeData theme, String label) {
    return Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey.shade600, letterSpacing: 1.2));
  }

  Widget _buildProductCard(
    ThemeData theme, {
    required MonetizationProduct product,
    required IconData icon,
    required Color color,
    required String extraInfo,
    required bool isProcessing,
    bool isSubscription = false,
    String? highlightTag,
  }) {
    final vatBreakdown = ref.watch(vatBreakdownProvider(product));
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlightTag != null ? color : const Color(0xFFE5E5E5), width: highlightTag != null ? 2 : 1),
        boxShadow: highlightTag != null ? [BoxShadow(color: color.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 2))] : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: isProcessing ? null : () => _onProductSelected(product),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 50, height: 50, decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 26)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(product.displayName, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: highlightTag != null ? color : null))),
                    if (highlightTag != null)
                      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)), child: Text(highlightTag, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color))),
                  ]),
                  const SizedBox(height: 4),
                  Text(product.tagline, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 2),
                  Text(extraInfo, style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontStyle: FontStyle.italic)),
                ])),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(VatCalculator.formatMwk(product.priceMwk), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: product.isAdUpgrade ? WeAfricaTheme.accent : color)),
                      const SizedBox(width: 6),
                      Text('${product.durationDays} days', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ]),
                    const SizedBox(height: 2),
                    Text('VAT (17.5%): ${vatBreakdown['vat_formatted']}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ]),
                  ElevatedButton(
                    onPressed: isProcessing ? null : () => _onProductSelected(product),
                    style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
                    child: Text(isSubscription ? 'Subscribe' : 'Select', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  void _onProductSelected(MonetizationProduct product) {
    setState(() { _selectedProduct = product; _showPaymentSheet = true; });
  }

  Widget _buildPaymentInterceptorSheet(ThemeData theme, bool isProcessing) {
    final product = _selectedProduct!;
    final vatBreakdown = ref.watch(vatBreakdownProvider(product));
    final selectedGateway = ref.watch(selectedPaymentGatewayProvider);

    return GestureDetector(
      onTap: () {},
      child: Container(
        color: Colors.black54,
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Confirm Purchase', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(onPressed: isProcessing ? null : () => setState(() => _showPaymentSheet = false), icon: const Icon(Icons.close)),
                ]),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(product.displayName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 8),
                    _buildSummaryRow('Gross Amount', VatCalculator.formatMwkDecimal(product.priceMwk)),
                    const SizedBox(height: 4),
                    _buildSummaryRow('VAT (17.5% MRA)', vatBreakdown['vat_formatted'] as String),
                    const Divider(height: 16),
                    _buildSummaryRow('Total Charge', vatBreakdown['gross_formatted'] as String, bold: true),
                  ]),
                ),
                const SizedBox(height: 16),
                const Text('Pay via Mobile Money', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _buildGatewayOption('Airtel Money', Icons.account_balance_wallet, const Color(0xFFE53935), 'malipo', selectedGateway)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildGatewayOption('TNM Mpamba', Icons.phone_android, const Color(0xFF1565C0), 'elipa_mw', selectedGateway)),
                ]),
                const SizedBox(height: 14),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Mobile Money Phone Number',
                    hintText: 'e.g. 0991234567',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                if (_paymentError != null) ...[
                  const SizedBox(height: 10),
                  Text(_paymentError!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isProcessing ? null : () => _processPayment(selectedGateway, product),
                    style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: isProcessing
                        ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text('Pay ${VatCalculator.formatMwk(product.priceMwk)} via ${selectedGateway == 'malipo' ? 'Airtel Money' : 'TNM Mpamba'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(onPressed: isProcessing ? null : () => setState(() => _showPaymentSheet = false), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGatewayOption(String label, IconData icon, Color color, String gatewayKey, String selectedGateway) {
    final isSelected = selectedGateway == gatewayKey;
    return GestureDetector(
      onTap: () => ref.read(selectedPaymentGatewayProvider.notifier).state = gatewayKey,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(color: isSelected ? color.withValues(alpha: 0.1) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: isSelected ? color : Colors.grey.shade300, width: isSelected ? 2 : 1)),
        child: Column(children: [
          Icon(icon, color: isSelected ? color : Colors.grey, size: 28),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500, color: isSelected ? color : Colors.grey), textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool bold = false}) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
      Text(value, style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: bold ? WeAfricaTheme.accent : Colors.black87)),
    ]);
  }

  Future<void> _processPayment(String gateway, MonetizationProduct product) async {
    if (_phoneCtrl.text.trim().isEmpty) {
      setState(() => _paymentError = 'Please enter your mobile money phone number.');
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) {
      setState(() => _paymentError = 'You must be signed in to purchase this.');
      return;
    }

    ref.read(paymentProcessingProvider.notifier).state = true;
    setState(() => _paymentError = null);
    try {
      // Real charge via PayChangu — this used to be a local dialog that
      // never checked the PIN it collected and never called any payment
      // gateway at all. referenceType 'boost'/'subscription' keeps this off
      // the orders foreign key, since neither is a real order.
      final result = await ref.read(paymentRepositoryProvider).initiatePayment(
        PaymentRequest(
          referenceType: product.isSubscription ? 'subscription' : 'boost',
          referenceId: widget.targetId,
          amount: product.priceMwk,
          currency: 'MWK',
          phoneNumber: _phoneCtrl.text.trim(),
          provider: PaymentProvider.paychangu,
          description: '${product.displayName} for ${widget.targetName}',
          customerName: user.displayName ?? 'WeAfrica Customer',
          customerEmail: user.email,
        ),
      );

      if (!result.success) {
        setState(() => _paymentError = (result.message?.isNotEmpty ?? false) ? result.message! : 'Payment failed. Please try again.');
        return;
      }

      // Payment succeeded — now actually record it in the VAT-compliant
      // ledger and activate the upgrade. Previously nothing after the fake
      // dialog ever reached this repository at all.
      final monetization = ref.read(monetizationRepositoryProvider);
      if (product.isSubscription) {
        await monetization.subscribeMerchantPlan(
          userId: user.uid,
          product: product,
          gateway: gateway,
          gatewayReference: result.transactionId,
        );
      } else {
        await monetization.purchasePromotionalUpgrade(
          userId: user.uid,
          listingId: widget.targetId,
          product: product,
          gateway: gateway,
          gatewayReference: result.transactionId,
        );
      }

      if (!mounted) return;
      setState(() => _showPaymentSheet = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ ${product.displayName} activated!'), backgroundColor: Colors.green),
      );
      context.pop(true);
    } catch (e) {
      setState(() => _paymentError = 'Something went wrong: $e');
    } finally {
      ref.read(paymentProcessingProvider.notifier).state = false;
    }
  }}

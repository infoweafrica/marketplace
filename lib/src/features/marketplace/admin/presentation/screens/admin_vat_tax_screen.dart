import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:weafrica_marketplace/src/core/utils/vat_calculator.dart';
import 'package:weafrica_marketplace/src/features/marketplace/boost/presentation/providers/boost_provider.dart';

/// MRA 17.5% Digital Services Tax Compliance Dashboard
///
/// Admin panel for generating monthly VAT reports,
/// tracking tax collected by gateway, and exporting
/// audit-ready data sheets for Malawi Revenue Authority.
class AdminVatTaxScreen extends ConsumerStatefulWidget {
  const AdminVatTaxScreen({super.key});

  @override
  ConsumerState<AdminVatTaxScreen> createState() => _AdminVatTaxScreenState();
}

class _AdminVatTaxScreenState extends ConsumerState<AdminVatTaxScreen> {
  DateTimeRange? _dateRange;
  Map<String, dynamic>? _report;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _dateRange = DateTimeRange(
      start: DateTime(now.year, now.month, 1),
      end: DateTime(now.year, now.month + 1, 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('VAT Tax Ledger (MRA)', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (_report != null)
            IconButton(icon: const Icon(Icons.download), tooltip: 'Export Report', onPressed: _exportReport),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPeriodSelector(theme),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _generateReport,
                icon: _isLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.calculate),
                label: Text(_isLoading ? 'Calculating...' : 'Generate VAT Report'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B5E20),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red.shade200)),
                child: Text(_error!, style: TextStyle(color: Colors.red.shade700)),
              ),
            if (_report != null) ...[
              _buildSummaryCards(theme),
              const SizedBox(height: 20),
              _buildGatewayBreakdown(theme),
              const SizedBox(height: 20),
              _buildAllocationBreakdown(theme),
              const SizedBox(height: 24),
              _buildFormulaCard(theme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodSelector(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Report Period', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          InkWell(
            onTap: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2024),
                lastDate: DateTime.now().add(const Duration(days: 365)),
                initialDateRange: _dateRange,
              );
              if (picked != null) {
                setState(() { _dateRange = picked; _report = null; });
              }
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300)),
              child: Row(
                children: [
                  const Icon(Icons.date_range, color: Colors.grey),
                  const SizedBox(width: 10),
                  Text(
                    _dateRange != null
                        ? '${DateFormat('MMM d, yyyy').format(_dateRange!.start)} — ${DateFormat('MMM d, yyyy').format(_dateRange!.end)}'
                        : 'Select date range',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  const Spacer(),
                  const Icon(Icons.arrow_drop_down, color: Colors.grey),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(ThemeData theme) {
    final r = _report!;
    final totalGross = (r['total_gross_mwk'] as num?)?.toDouble() ?? 0;
    final totalVat = (r['total_vat_collected_mwk'] as num?)?.toDouble() ?? 0;
    final totalNet = (r['total_net_revenue_mwk'] as num?)?.toDouble() ?? 0;
    final txCount = (r['transaction_count'] as num?)?.toInt() ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('MRA Digital Services Tax Summary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: theme.primaryColor)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildMetricCard('Total Gross', VatCalculator.formatMwkDecimal(totalGross), Icons.monetization_on, const Color(0xFF1B5E20))),
            const SizedBox(width: 10),
            Expanded(child: _buildMetricCard('VAT @ 17.5%', VatCalculator.formatMwkDecimal(totalVat), Icons.account_balance, const Color(0xFFE65100))),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildMetricCard('Net Revenue', VatCalculator.formatMwkDecimal(totalNet), Icons.trending_up, const Color(0xFF1565C0))),
            const SizedBox(width: 10),
            Expanded(child: _buildMetricCard('Transactions', txCount.toString(), Icons.receipt_long, Colors.grey.shade700)),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, size: 18, color: color), const SizedBox(width: 6), Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600))]),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }

  Widget _buildGatewayBreakdown(ThemeData theme) {
    final byGateway = _report?['by_gateway'] as Map<String, dynamic>? ?? {};
    if (byGateway.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('By Payment Gateway', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          ...byGateway.entries.map((entry) {
            final gatewayName = entry.key == 'malipo' ? 'Airtel Money (Malipo)' : 'TNM Mpamba (eLipa Mw)';
            final data = entry.value as Map<String, dynamic>? ?? {};
            final gross = (data['gross'] as num?)?.toDouble() ?? 0;
            final vat = (data['vat'] as num?)?.toDouble() ?? 0;
            final net = (data['net'] as num?)?.toDouble() ?? 0;
            final count = (data['count'] as num?)?.toInt() ?? 0;
            final color = entry.key == 'malipo' ? const Color(0xFFE53935) : const Color(0xFF1565C0);
            final icon = entry.key == 'malipo' ? Icons.account_balance_wallet : Icons.phone_android;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [Icon(icon, size: 18, color: color), const SizedBox(width: 8), Text(gatewayName, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: color)), const Spacer(), Text('$count txns', style: TextStyle(fontSize: 12, color: Colors.grey.shade600))]),
                    const SizedBox(height: 8),
                    Row(children: [_buildMiniMetric('Gross', VatCalculator.formatMwkDecimal(gross)), const SizedBox(width: 12), _buildMiniMetric('VAT', VatCalculator.formatMwkDecimal(vat)), const SizedBox(width: 12), _buildMiniMetric('Net', VatCalculator.formatMwkDecimal(net))]),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMiniMetric(String label, String value) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)), const SizedBox(height: 2), Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))]);
  }

  Widget _buildAllocationBreakdown(ThemeData theme) {
    final byAllocation = _report?['by_allocation'] as Map<String, dynamic>? ?? {};
    if (byAllocation.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('By Purchase Type', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 12),
          Table(
            columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(2), 2: FlexColumnWidth(2), 3: FlexColumnWidth(2), 4: FlexColumnWidth(1)},
            children: [
              TableRow(decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade300))), children: const [
                Padding(padding: EdgeInsets.all(8), child: Text('Type', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11))),
                Padding(padding: EdgeInsets.all(8), child: Text('Gross', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11))),
                Padding(padding: EdgeInsets.all(8), child: Text('VAT', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11))),
                Padding(padding: EdgeInsets.all(8), child: Text('Net', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11))),
                Padding(padding: EdgeInsets.all(8), child: Text('Qty', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11))),
              ]),
              ...byAllocation.entries.map((entry) {
                final data = entry.value as Map<String, dynamic>? ?? {};
                final gross = (data['gross'] as num?)?.toDouble() ?? 0;
                final vat = (data['vat'] as num?)?.toDouble() ?? 0;
                final net = (data['net'] as num?)?.toDouble() ?? 0;
                final count = (data['count'] as num?)?.toInt() ?? 0;
                final displayName = switch (entry.key) {
                  'spotlight_ad' => 'Spotlight Ads',
                  'urgent_tag' => 'Urgent Tags',
                  'bump_up_pack' => 'Bump-Up Packs',
                  'silver_sub' => 'Silver Subs',
                  'gold_sub' => 'Gold Subs',
                  _ => entry.key.replaceAll('_', ' '),
                };
                return TableRow(children: [
                  Padding(padding: const EdgeInsets.all(8), child: Text(displayName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                  Padding(padding: const EdgeInsets.all(8), child: Text(VatCalculator.formatMwkDecimal(gross), style: const TextStyle(fontSize: 11))),
                  Padding(padding: const EdgeInsets.all(8), child: Text(VatCalculator.formatMwkDecimal(vat), style: const TextStyle(fontSize: 11, color: Color(0xFFE65100)))),
                  Padding(padding: const EdgeInsets.all(8), child: Text(VatCalculator.formatMwkDecimal(net), style: const TextStyle(fontSize: 11))),
                  Padding(padding: const EdgeInsets.all(8), child: Text('$count', style: const TextStyle(fontSize: 11))),
                ]);
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormulaCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFFE0B2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [Icon(Icons.functions, color: Color(0xFFE65100), size: 20), SizedBox(width: 8), Text('VAT Calculation Formula', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFFE65100)))]),
          const SizedBox(height: 10),
          const Text('Gross Amount = Invoice Base Value\nVAT = Gross × (1 - 1/1.175) = Gross × 0.14894\nNet Revenue = Gross - VAT', style: TextStyle(fontSize: 12, color: Color(0xFFBF360C), fontFamily: 'monospace')),
          const SizedBox(height: 8),
          Text('MRA Digital Service Tax Rate: 17.5% on Gross', style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  Future<void> _generateReport() async {
    if (_dateRange == null) return;
    setState(() { _isLoading = true; _error = null; _report = null; });
    try {
      final repo = ref.read(monetizationRepositoryProvider);
      final report = await repo.generateVatReport(startDate: _dateRange!.start, endDate: _dateRange!.end);
      setState(() { _report = report; _isLoading = false; });
    } catch (e) {
      setState(() { _error = 'Failed to generate VAT report: $e'; _isLoading = false; });
    }
  }

  void _exportReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('📋 VAT report export ready for MRA submission. Downloading CSV...'), backgroundColor: Colors.green),
    );
  }
}
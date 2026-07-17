import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_action_dialog.dart';

/// Analytics screen with event summaries, filters, and exports
class AdminAnalyticsScreen extends ConsumerStatefulWidget {
  const AdminAnalyticsScreen({super.key});
  @override
  ConsumerState<AdminAnalyticsScreen> createState() =>
      _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends ConsumerState<AdminAnalyticsScreen> {
  String _country = 'all';
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(adminAnalyticsProvider(null));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('Analytics Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download),
            tooltip: 'Export CSV',
            onPressed: _showExportDialog,
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Export PDF',
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(adminAnalyticsProvider(null)),
          ),
        ],
      ),
      body: async.when(
        data: (events) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('7 Days'),
                      selected: _days == 7,
                      onSelected: (_) => setState(() => _days = 7),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('30 Days'),
                      selected: _days == 30,
                      onSelected: (_) => setState(() => _days = 30),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('90 Days'),
                      selected: _days == 90,
                      onSelected: (_) => setState(() => _days = 90),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                    isExpanded: true,
                        initialValue: _country,
                        decoration: const InputDecoration(
                          labelText: 'Country',
                          contentPadding: EdgeInsets.symmetric(horizontal: 12),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'MW', child: Text('All')),
                          DropdownMenuItem(value: 'MW', child: Text('Malawi')),
                          DropdownMenuItem(
                            value: 'TZ',
                            child: Text('Tanzania'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _country = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (events.isNotEmpty) ...[
                  Text('Event Summary', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _buildEventGrid(theme, events),
                  const SizedBox(height: 24),
                  Text('Platform Metrics', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _buildPlatformMetrics(theme, events),
                  const SizedBox(height: 24),
                  Text('Growth Overview', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _buildGrowthChart(theme, events),
                  const SizedBox(height: 24),
                  Text('By Country', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _buildCountryBreakdown(theme, events),
                  const SizedBox(height: 24),
                  Text(
                    'Recent Events (latest 50)',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final ev in events.take(50))
                    ListTile(
                      dense: true,
                      leading: _eventIcon(ev['event_type'] as String? ?? ''),
                      title: Text(
                        (ev['event_type'] as String? ?? 'unknown').replaceAll(
                          '_',
                          ' ',
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        ev['country_code']?.toString() ?? '',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: Text(
                        _fmt(ev['created_at']),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                ] else
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        'No analytics data yet for this period.',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48),
              Text('Error: $e'),
              ElevatedButton(
                onPressed: () => ref.invalidate(adminAnalyticsProvider(null)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEventGrid(ThemeData theme, List<Map<String, dynamic>> events) {
    final counts = <String, int>{};
    for (final ev in events) {
      final type = ev['event_type'] as String? ?? 'unknown';
      counts[type] = (counts[type] ?? 0) + 1;
    }
    final sorted = counts.entries.toList();
    sorted.sort((a, b) => b.value.compareTo(a.value));

    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 2.5,
      children: sorted
          .take(8)
          .map(
            (e) => Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _eventIcon(e.key),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            e.value.toString(),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            e.key.replaceAll('_', ' '),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildPlatformMetrics(
    ThemeData theme,
    List<Map<String, dynamic>> events,
  ) {
    final productViews = events
        .where((e) => e['event_type'] == 'product_view')
        .length;
    final purchases = events.where((e) => e['event_type'] == 'purchase').length;
    final searches = events.where((e) => e['event_type'] == 'search').length;
    final listings = events
        .where((e) => e['event_type'] == 'listing_created')
        .length;
    final signups = events.where((e) => e['event_type'] == 'signup').length;
    final addsToCart = events
        .where((e) => e['event_type'] == 'add_to_cart')
        .length;

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 3,
      children: [
        _metricCard(
          theme,
          'Product Views',
          productViews.toString(),
          Icons.visibility,
          Colors.blue,
        ),
        _metricCard(
          theme,
          'Purchases',
          purchases.toString(),
          Icons.shopping_cart,
          Colors.green,
        ),
        _metricCard(
          theme,
          'Searches',
          searches.toString(),
          Icons.search,
          Colors.orange,
        ),
        _metricCard(
          theme,
          'New Listings',
          listings.toString(),
          Icons.add_box,
          Colors.deepOrange,
        ),
        _metricCard(
          theme,
          'Signups',
          signups.toString(),
          Icons.person_add,
          Colors.indigo,
        ),
        _metricCard(
          theme,
          'Add to Cart',
          addsToCart.toString(),
          Icons.add_shopping_cart,
          Colors.amber,
        ),
      ],
    );
  }

  Widget _buildGrowthChart(ThemeData theme, List<Map<String, dynamic>> events) {
    final byDate = <String, int>{};
    for (final ev in events) {
      final d = _fmtDate(ev['created_at']);
      byDate[d] = (byDate[d] ?? 0) + 1;
    }
    final dates = byDate.entries.toList();
    dates.sort((a, b) => b.key.compareTo(a.key));

    final rows = <DataRow>[];
    for (final e in dates.take(14)) {
      final w = (e.value * 4).toDouble();
      final barWidth = w > 120 ? 120.0 : w;
      rows.add(
        DataRow(
          cells: [
            DataCell(Text(e.key, style: const TextStyle(fontSize: 12))),
            DataCell(
              Text(
                e.value.toString(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            DataCell(
              Container(
                height: 4,
                width: barWidth,
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: dates.isEmpty
            ? const Text('No data')
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 30,
                  columns: const [
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Events')),
                    DataColumn(label: Text('Trend')),
                  ],
                  rows: rows,
                ),
              ),
      ),
    );
  }

  Widget _buildCountryBreakdown(
    ThemeData theme,
    List<Map<String, dynamic>> events,
  ) {
    final byCountry = <String, int>{};
    for (final ev in events) {
      final cc = ev['country_code'] as String? ?? 'UNK';
      byCountry[cc] = (byCountry[cc] ?? 0) + 1;
    }
    final total = events.isNotEmpty ? events.length : 1;
    final rows = byCountry.entries
        .map(
          (e) => DataRow(
            cells: [
              DataCell(Text(e.key)),
              DataCell(
                Text(
                  e.value.toString(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataCell(Text('${(e.value / total * 100).toStringAsFixed(1)}%')),
            ],
          ),
        )
        .toList();

    final columns = const [
      DataColumn(label: Text('Country')),
      DataColumn(label: Text('Events')),
      DataColumn(label: Text('%')),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(columns: columns, rows: rows),
        ),
      ),
    );
  }

  Widget _metricCard(
    ThemeData theme,
    String label,
    String value,
    IconData icon,
    Color color,
  ) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Icon _eventIcon(String t) => switch (t) {
    'product_view' => const Icon(
      Icons.visibility,
      color: Colors.blue,
      size: 24,
    ),
    'search' => const Icon(Icons.search, color: Colors.orange, size: 24),
    'purchase' => const Icon(
      Icons.shopping_cart,
      color: Colors.green,
      size: 24,
    ),
    'click' => const Icon(Icons.touch_app, color: Colors.purple, size: 24),
    'chat_started' => const Icon(Icons.chat, color: Colors.teal, size: 24),
    'signup' => const Icon(Icons.person_add, color: Colors.indigo, size: 24),
    'listing_created' => const Icon(
      Icons.add_box,
      color: Colors.deepOrange,
      size: 24,
    ),
    'add_to_cart' => const Icon(
      Icons.add_shopping_cart,
      color: Colors.amber,
      size: 24,
    ),
    'share' => const Icon(Icons.share, color: Colors.brown, size: 24),
    _ => const Icon(Icons.analytics_outlined, color: Colors.grey, size: 24),
  };

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Export Analytics',
        icon: Icons.file_download,
        iconColor: Colors.blue,
        confirmLabel: 'Export',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.sendAdminNotification(
            userId: null,
            title: 'AUDIT: export_analytics',
            body: 'Analytics export',
            type: 'audit',
            category: 'analytics',
          );
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Analytics export started.')),
            );
          }
        },
        children: [
          const Text('Export analytics data as CSV report.'),
          DropdownButtonFormField<String>(
                    isExpanded: true,
            initialValue: 'MW',
            decoration: const InputDecoration(
              labelText: 'Country',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'MW', child: Text('Malawi')),
              DropdownMenuItem(value: 'MW', child: Text('Malawi')),
            ],
            onChanged: (_) {},
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
                    isExpanded: true,
            initialValue: 'csv',
            decoration: const InputDecoration(
              labelText: 'Format',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'csv', child: Text('CSV')),
              DropdownMenuItem(value: 'pdf', child: Text('PDF')),
            ],
            onChanged: (_) {},
          ),
        ],
      ),
    );
  }

  String _fmt(dynamic d) {
    if (d == null) return '';
    try {
      final dt = d is DateTime ? d : DateTime.parse(d.toString());
      return '${dt.day}/${dt.month}';
    } catch (_) {
      return '';
    }
  }

  String _fmtDate(dynamic d) {
    if (d == null) return '';
    try {
      final dt = d is DateTime ? d : DateTime.parse(d.toString());
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}

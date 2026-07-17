import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/core/constants/app_constants.dart';
import '../providers/business_provider.dart';

class BusinessDirectoryScreen extends ConsumerStatefulWidget {
  const BusinessDirectoryScreen({super.key});
  @override
  ConsumerState<BusinessDirectoryScreen> createState() => _BusinessDirectoryScreenState();
}

class _BusinessDirectoryScreenState extends ConsumerState<BusinessDirectoryScreen> {
  String _query = '';
  String? _category;

  @override
  Widget build(BuildContext context) {
    final businessesAsync = ref.watch(businessDirectoryProvider(BusinessSearchParams(query: _query, category: _category)));

    return Scaffold(
      appBar: AppBar(title: const Text('Business Directory', style: TextStyle(fontWeight: FontWeight.w700))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search businesses...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _categoryChip('All', null),
              ...AppConstants.productCategories.map((e) => _categoryChip(e.value, e.key)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: businessesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (businesses) {
              if (businesses.isEmpty) {
                return const Center(child: Text('No businesses found.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: businesses.length,
                itemBuilder: (_, i) {
                  final b = businesses[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundImage: b.bannerUrl != null ? NetworkImage(b.bannerUrl!) : null,
                        child: b.bannerUrl == null ? const Icon(Icons.storefront) : null,
                      ),
                      title: Row(children: [
                        Flexible(child: Text(b.businessName, overflow: TextOverflow.ellipsis)),
                        if (b.businessVerified) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.verified, size: 14, color: Colors.blue)),
                      ]),
                      subtitle: Text(b.address.isEmpty ? (b.category ?? '') : b.address, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/business/${b.userId}'),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _categoryChip(String label, String? value) {
    final selected = _category == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => setState(() => _category = value),
      ),
    );
  }
}

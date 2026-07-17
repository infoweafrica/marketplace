import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:weafrica_marketplace/src/core/storage/hive_boxes.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../../../../location/providers/marketplace_location_provider.dart';

class LocationSettingsScreen extends ConsumerStatefulWidget {
  const LocationSettingsScreen({super.key});
  @override
  ConsumerState<LocationSettingsScreen> createState() => _LocationSettingsScreenState();
}

class _LocationSettingsScreenState extends ConsumerState<LocationSettingsScreen> {
  static const _regionKey = 'location_region';
  static const _areaKey = 'location_area';
  static const _addressKey = 'location_address';

  late String _selectedRegion;
  late String _selectedCity;
  late String _selectedArea;
  late final TextEditingController _addressCtrl;

  @override
  void initState() {
    super.initState();
    final box = Hive.box(HiveBoxes.userPreferencesBox);
    _selectedRegion = box.get(_regionKey, defaultValue: 'Central') as String;
    _selectedCity = ref.read(marketplaceLocationProvider);
    _selectedArea = box.get(_areaKey, defaultValue: 'Area 3') as String;
    _addressCtrl = TextEditingController(text: box.get(_addressKey, defaultValue: '') as String);
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final box = Hive.box(HiveBoxes.userPreferencesBox);
    await box.put(_regionKey, _selectedRegion);
    await box.put(_areaKey, _selectedArea);
    await box.put(_addressKey, _addressCtrl.text.trim());
    await ref.read(marketplaceLocationProvider.notifier).setCity(_selectedCity);
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Location updated!'), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(title: const Text('Location Settings'), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Select Region', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: ['Northern', 'Central', 'Southern'].map((r) => ChoiceChip(label: Text(r), selected: _selectedRegion == r, onSelected: (v) => setState(() => _selectedRegion = r), selectedColor: WeAfricaTheme.accent.withValues(alpha: 0.2), labelStyle: TextStyle(color: _selectedRegion == r ? WeAfricaTheme.accentDark : Colors.grey))).toList()),
          const SizedBox(height: 20),
          const Text('Select City', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: supportedCities.map((c) => ChoiceChip(label: Text(c), selected: _selectedCity == c, onSelected: (v) => setState(() => _selectedCity = c), selectedColor: WeAfricaTheme.accent.withValues(alpha: 0.2))).toList()),
          const SizedBox(height: 20),
          const Text('Select Area', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: List.generate(12, (i) => 'Area ${i+1}').map((a) => ChoiceChip(label: Text(a), selected: _selectedArea == a, onSelected: (v) => setState(() => _selectedArea = a), selectedColor: WeAfricaTheme.accent.withValues(alpha: 0.2))).toList()),
          const SizedBox(height: 20),
          const Text('Detailed Address', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          TextField(controller: _addressCtrl, decoration: const InputDecoration(hintText: 'Street, plot number, landmark...'), maxLines: 3),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: _save,
            style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A), minimumSize: const Size(double.infinity, 52)),
            child: const Text('Save Location', style: TextStyle(fontWeight: FontWeight.w700)),
          )),
          const SizedBox(height: 40),
        ]),
      ),
    );
  }
}

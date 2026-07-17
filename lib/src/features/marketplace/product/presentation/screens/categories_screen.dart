import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cats = [
      ('Vehicles', Icons.directions_car_rounded, '/vehicles'),
      ('Business Directory', Icons.storefront_rounded, '/business-directory'),
      ('Phones & Tablets', Icons.phone_iphone_rounded, '/phones-tablets'),
      ('Electronics', Icons.devices_rounded, '/electronics'),
      ('Property', Icons.home_work_rounded, '/property'),
      ('Secondhand', Icons.recycling_rounded, '/secondhand'),
      ('Jobs', Icons.work_outline_rounded, '/jobs'),
      ('Services', Icons.handyman_rounded, '/services'),
      ('Fashion', Icons.checkroom_rounded, '/fashion'),
      ('Home & Garden', Icons.chair_rounded, '/home-garden'),
      ('Agriculture', Icons.agriculture_rounded, '/agriculture'),
      ('B2B', Icons.business_center_rounded, '/wholesale-marketplace'),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Categories'),
      ),
      body: ListView.separated(
        itemCount: cats.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final c = cats[i];
          return ListTile(
            leading: Icon(c.$2),
            title: Text(c.$1),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(c.$3),
          );
        },
      ),
    );
  }
}

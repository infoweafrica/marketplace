import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'src/app_admin.dart';

/// Web-only admin panel entry point.
/// Run with: flutter run -t lib/main_admin.dart -d chrome
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    const ProviderScope(
      child: WeAfricaAdminApp(),
    ),
  );
}
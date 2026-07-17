import 'package:hive_flutter/hive_flutter.dart';

/// Hive box names and type IDs
class HiveBoxes {
  HiveBoxes._();

  static const String authBox = 'auth';
  static const String productsBox = 'products';
  static const String cartBox = 'cart';
  static const String ordersBox = 'orders';
  static const String userPreferencesBox = 'userPreferences';
  static const String searchHistoryBox = 'searchHistory';
  static const String categoriesBox = 'categories';

  static Future<void> initialize() async {
    await Hive.initFlutter();

    await Future.wait([
      Hive.openBox(authBox),
      Hive.openBox(productsBox),
      Hive.openBox(cartBox),
      Hive.openBox(ordersBox),
      Hive.openBox(userPreferencesBox),
      Hive.openBox(searchHistoryBox),
      Hive.openBox(categoriesBox),
    ]);
  }

  static Future<void> clearAll() async {
    await Future.wait([
      Hive.box(authBox).clear(),
      Hive.box(cartBox).clear(),
      Hive.box(ordersBox).clear(),
      Hive.box(searchHistoryBox).clear(),
    ]);
  }

  static Future<void> clearCache() async {
    await Future.wait([
      Hive.box(productsBox).clear(),
      Hive.box(categoriesBox).clear(),
    ]);
  }
}

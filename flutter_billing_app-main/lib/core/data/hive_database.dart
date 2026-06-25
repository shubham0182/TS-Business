import 'package:hive_flutter/hive_flutter.dart';
import '../../features/product/data/models/product_model.dart';
import '../../features/shop/data/models/shop_model.dart';
import '../../features/auth/data/models/user_model.dart';

class HiveDatabase {
  static const String productBoxName = 'products';
  static const String shopBoxName = 'shop';
  static const String settingsBoxName = 'settings';
  static const String syncBoxName = 'sync_queue';

  static Future<void> init() async {
    await Hive.initFlutter();

    // Register Adapters
    Hive.registerAdapter(ProductModelAdapter());
    Hive.registerAdapter(ShopModelAdapter());
    Hive.registerAdapter(UserModelAdapter());

    // Open all boxes in parallel for faster startup
    await Future.wait([
      Hive.openBox<ProductModel>(productBoxName),
      Hive.openBox<ShopModel>(shopBoxName),
      Hive.openBox(settingsBoxName), // Generic box for simple key-value
      Hive.openBox(syncBoxName), // Sync queue box
    ]);
  }

  static Box<ProductModel> get productBox =>
      Hive.box<ProductModel>(productBoxName);
  static Box<ShopModel> get shopBox => Hive.box<ShopModel>(shopBoxName);
  static Box get settingsBox => Hive.box(settingsBoxName);
  static Box get syncBox => Hive.box(syncBoxName);
}

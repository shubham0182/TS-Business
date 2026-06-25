import 'package:fpdart/fpdart.dart';
import '../../../../core/data/firestore_service.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/data/sync_service.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/shop.dart';
import '../../domain/repositories/shop_repository.dart';
import '../models/shop_model.dart';

class ShopRepositoryImpl implements ShopRepository {
  static const String shopKey = 'shop_details';
  final SyncService _syncService = SyncService();

  @override
  Future<Either<Failure, Shop>> getShop() async {
    try {
      final box = HiveDatabase.shopBox;
      final shop = box.get(shopKey);
      if (shop != null) {
        return Right(shop);
      }
      final remote = await FirestoreService.loadShop();
      if (remote != null && (remote['name'] as String?)?.isNotEmpty == true) {
        final shop = ShopModel(
          name: remote['name'] as String? ?? '',
          addressLine1: remote['addressLine1'] as String? ?? '',
          addressLine2: remote['addressLine2'] as String? ?? '',
          phoneNumber: remote['phoneNumber'] as String? ?? '',
          upiId: remote['upiId'] as String? ?? '',
          footerText: remote['footerText'] as String? ?? '',
        );
        await box.put(shopKey, shop);
        return Right(shop);
      }
      return const Right(Shop());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateShop(Shop shop) async {
    try {
      final box = HiveDatabase.shopBox;
      final model = ShopModel.fromEntity(shop);
      await box.put(shopKey, model);
      try {
        await FirestoreService.saveShop({
          'name': shop.name,
          'addressLine1': shop.addressLine1,
          'addressLine2': shop.addressLine2,
          'phoneNumber': shop.phoneNumber,
          'upiId': shop.upiId,
          'footerText': shop.footerText,
        });
      } catch (_) {
        _syncService.addToQueue('shop_update', {
          'name': shop.name,
          'addressLine1': shop.addressLine1,
          'addressLine2': shop.addressLine2,
          'phoneNumber': shop.phoneNumber,
          'upiId': shop.upiId,
          'footerText': shop.footerText,
        });
      }
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}

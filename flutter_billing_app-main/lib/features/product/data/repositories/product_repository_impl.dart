import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hive/hive.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/data/sync_service.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  static const String _barcodeIndexKey = '_barcode_index';

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  final SyncService _syncService = SyncService();

  String? get _userEmail => _auth.currentUser?.email;

  Map<String, String> _buildIndex(Box<ProductModel> box) {
    final index = <String, String>{};
    for (final entry in box.toMap().entries) {
      index[entry.value.barcode] = entry.key;
    }
    return index;
  }

  Map<String, String> _loadIndex() {
    final settings = HiveDatabase.settingsBox;
    final raw = settings.get(_barcodeIndexKey);
    if (raw is Map) {
      return Map<String, String>.from(raw);
    }
    final box = HiveDatabase.productBox;
    final index = _buildIndex(box);
    settings.put(_barcodeIndexKey, index);
    return index;
  }

  void _saveIndex(Map<String, String> index) {
    HiveDatabase.settingsBox.put(_barcodeIndexKey, index);
  }

  DocumentReference _productsDoc(String productId) {
    final email = _userEmail;
    if (email == null) throw Exception('User not authenticated');
    return _firestore
        .collection('businesses')
        .doc(email)
        .collection('products')
        .doc(productId);
  }

  Future<void> _syncToFirestore(String type, Product product) async {
    try {
      final email = _userEmail;
      if (email == null) return;
      if (type == 'product_delete') {
        await _productsDoc(product.id).delete();
      } else {
        await _productsDoc(product.id).set({
          'name': product.name,
          'barcode': product.barcode,
          'price': product.price,
          'stock': product.stock,
          'imageUrl': product.imageUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      _syncService.addToQueue(type, {
        'id': product.id,
        'name': product.name,
        'barcode': product.barcode,
        'price': product.price,
        'stock': product.stock,
        'imageUrl': product.imageUrl,
      });
    }
  }

  @override
  Future<Either<Failure, List<Product>>> getProducts() async {
    try {
      final box = HiveDatabase.productBox;
      final products = box.values.toList();
      return Right(products);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Product>> getProductByBarcode(String barcode) async {
    try {
      final box = HiveDatabase.productBox;
      final index = _loadIndex();
      final id = index[barcode];
      if (id == null) {
        return Left(CacheFailure('Product not found for barcode: $barcode'));
      }
      final product = box.get(id);
      if (product == null) {
        return Left(CacheFailure('Product not found for barcode: $barcode'));
      }
      return Right(product);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> addProduct(Product product) async {
    try {
      final box = HiveDatabase.productBox;
      final model = ProductModel.fromEntity(product);
      await box.put(model.id, model);
      final index = _loadIndex();
      index[product.barcode] = product.id;
      _saveIndex(index);
      _syncToFirestore('product_add', product);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateProduct(Product product) async {
    try {
      final box = HiveDatabase.productBox;
      final existing = box.get(product.id);
      final model = ProductModel.fromEntity(product);
      await box.put(model.id, model);
      final index = _loadIndex();
      if (existing != null && existing.barcode != product.barcode) {
        index.remove(existing.barcode);
      }
      index[product.barcode] = product.id;
      _saveIndex(index);
      _syncToFirestore('product_update', product);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteProduct(String id) async {
    try {
      final box = HiveDatabase.productBox;
      final existing = box.get(id);
      await box.delete(id);
      if (existing != null) {
        final index = _loadIndex();
        index.remove(existing.barcode);
        _saveIndex(index);
        _syncToFirestore('product_delete', existing);
      }
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}

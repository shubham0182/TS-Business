import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'hive_database.dart';

class SyncOperation {
  final String id;
  final String type;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  int retries;

  SyncOperation({
    required this.id,
    required this.type,
    required this.data,
    required this.createdAt,
    this.retries = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'data': data,
    'createdAt': createdAt.toIso8601String(),
    'retries': retries,
  };

  factory SyncOperation.fromJson(Map<String, dynamic> json) => SyncOperation(
    id: json['id'] as String,
    type: json['type'] as String,
    data: Map<String, dynamic>.from(json['data'] as Map),
    createdAt: DateTime.parse(json['createdAt'] as String),
    retries: json['retries'] as int? ?? 0,
  );
}

class SyncService {
  static const int maxRetries = 5;
  static const String queueKey = 'pending_ops';

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _userEmail => _auth.currentUser?.email;

  bool _isSyncing = false;

  bool get isSyncing => _isSyncing;

  /// Add an operation to the sync queue
  void addToQueue(String type, Map<String, dynamic> data) {
    final box = HiveDatabase.syncBox;
    final ops = _getQueue();
    ops.add(SyncOperation(
      id: const Uuid().v4(),
      type: type,
      data: data,
      createdAt: DateTime.now(),
    ));
    box.put(queueKey, ops.map((o) => o.toJson()).toList());
  }

  List<SyncOperation> _getQueue() {
    final box = HiveDatabase.syncBox;
    final raw = box.get(queueKey);
    if (raw is List) {
      return raw
          .map((e) => SyncOperation.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  /// Number of pending operations
  int get pendingCount => _getQueue().length;

  /// Process all queued operations when online
  Future<void> processQueue() async {
    if (_isSyncing) return;
    final email = _userEmail;
    if (email == null) return;

    _isSyncing = true;

    try {
      final ops = _getQueue();
      if (ops.isEmpty) {
        _isSyncing = false;
        return;
      }

      final opsToRetry = <SyncOperation>[];

      for (final op in ops) {
        try {
          await _processOp(op, email);
        } catch (_) {
          op.retries++;
          if (op.retries < maxRetries) {
            opsToRetry.add(op);
          }
        }
      }

      final box = HiveDatabase.syncBox;
      box.put(queueKey, opsToRetry.map((o) => o.toJson()).toList());
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _processOp(SyncOperation op, String email) async {
    final businessDoc = _firestore.collection('businesses').doc(email);

    switch (op.type) {
      case 'product_add':
      case 'product_update':
        await _processProductUpsert(businessDoc, op);
        break;
      case 'product_delete':
        await _processProductDelete(businessDoc, op);
        break;
      case 'shop_update':
        await _processShopUpdate(businessDoc, op);
        break;
    }
  }

  Future<void> _processProductUpsert(
    DocumentReference businessDoc,
    SyncOperation op,
  ) async {
    await businessDoc.collection('products').doc(op.data['id']).set({
      'name': op.data['name'],
      'barcode': op.data['barcode'],
      'price': op.data['price'],
      'stock': op.data['stock'],
      'imageUrl': op.data['imageUrl'],
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _processProductDelete(
    DocumentReference businessDoc,
    SyncOperation op,
  ) async {
    await businessDoc.collection('products').doc(op.data['id']).delete();
  }

  Future<void> _processShopUpdate(
    DocumentReference businessDoc,
    SyncOperation op,
  ) async {
    await businessDoc.collection('shop').doc('details').set({
      ...op.data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

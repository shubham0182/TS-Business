import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static String? get _userEmail => _auth.currentUser?.email;

  static DocumentReference? _businessDocOrNull() {
    final email = _userEmail;
    if (email == null) return null;
    return _firestore.collection('businesses').doc(email);
  }

  static DocumentReference _businessDoc() {
    final email = _userEmail;
    if (email == null) throw Exception('User not authenticated');
    return _firestore.collection('businesses').doc(email);
  }

  static Future<void> saveTheme(String theme) async {
    try {
      await _businessDoc().collection('settings').doc('theme').set({
        'mode': theme,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  static Future<String?> loadTheme() async {
    try {
      final docRef = _businessDocOrNull();
      if (docRef == null) return null;
      final doc = await docRef.collection('settings').doc('theme').get();
      if (doc.exists) return doc.data()?['mode'] as String?;
    } catch (_) {}
    return null;
  }

  static Future<void> saveShop(Map<String, dynamic> shopData) async {
    try {
      await _businessDoc().collection('shop').doc('details').set({
        ...shopData,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> loadShop() async {
    try {
      final doc = await _businessDoc().collection('shop').doc('details').get();
      if (doc.exists) return doc.data();
    } catch (_) {}
    return null;
  }

  static Future<bool> hasShopData() async {
    try {
      final doc = await _businessDoc().collection('shop').doc('details').get();
      if (!doc.exists) return false;
      final data = doc.data();
      if (data == null) return false;
      return (data['name'] as String?)?.isNotEmpty == true;
    } catch (_) {}
    return false;
  }
}

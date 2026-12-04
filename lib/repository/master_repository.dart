import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:khujo_app/models/master_model.dart';

class MasterRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _productsRef =>
      _firestore.collection('products_master');
  CollectionReference get _brandsRef => _firestore.collection('brands_master');

  // ==========================================
  // PRODUCTS MASTER
  // ==========================================

  // Stream all products (No compound index required; sorted in memory)
  Stream<List<ProductMasterModel>> getProductsMaster({bool activeOnly = false}) {
    return _productsRef.snapshots().map((snapshot) {
      // Auto-seed default masters if collection is completely empty
      if (snapshot.docs.isEmpty) {
        seedInitialMasters().catchError((e) {
          // Ignore background seed error
        });
      }

      final list = snapshot.docs.map((doc) {
        return ProductMasterModel.fromDoc(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).where((item) => !activeOnly || item.isActive).toList();

      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  // Add Product
  Future<void> addProduct({
    required String name,
    String description = '',
    String iconUrl = '',
  }) async {
    await _productsRef.add({
      'name': name.trim(),
      'description': description.trim(),
      'iconUrl': iconUrl.trim(),
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update Product
  Future<void> updateProduct({
    required String id,
    required String name,
    required String description,
    required bool isActive,
  }) async {
    await _productsRef.doc(id).update({
      'name': name.trim(),
      'description': description.trim(),
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Delete Product
  Future<void> deleteProduct(String id) async {
    await _productsRef.doc(id).delete();
  }

  // ==========================================
  // BRANDS MASTER
  // ==========================================

  // Stream all brands (No compound index required; sorted in memory)
  Stream<List<BrandMasterModel>> getBrandsMaster({bool activeOnly = false}) {
    return _brandsRef.snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) {
        return BrandMasterModel.fromDoc(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).where((item) => !activeOnly || item.isActive).toList();

      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  // Add Brand
  Future<void> addBrand({
    required String name,
    String logoUrl = '',
  }) async {
    await _brandsRef.add({
      'name': name.trim(),
      'logoUrl': logoUrl.trim(),
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update Brand
  Future<void> updateBrand({
    required String id,
    required String name,
    required bool isActive,
  }) async {
    await _brandsRef.doc(id).update({
      'name': name.trim(),
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Delete Brand
  Future<void> deleteBrand(String id) async {
    await _brandsRef.doc(id).delete();
  }

  // ==========================================
  // SEED INITIAL MASTERS DATA TO FIREBASE
  // ==========================================
  Future<void> seedInitialMasters() async {
    final batch = _firestore.batch();

    // Default Products Master
    final defaultProducts = [
      {'name': 'Smart Board Panel', 'description': 'Interactive flat panel displays for classroom and boardroom'},
      {'name': 'PTZ Camera', 'description': 'Pan-Tilt-Zoom conference and broadcasting cameras'},
      {'name': 'Mic', 'description': 'Wireless collar, podium, and ceiling array microphones'},
      {'name': 'Lights', 'description': 'Studio and smart ambient conference room lighting'},
      {'name': 'Projector', 'description': 'High-lumen digital presentation projectors'},
      {'name': 'Audio Speaker System', 'description': 'Wall mount, soundbar, and PA audio systems'},
    ];

    for (final p in defaultProducts) {
      final docId = p['name']!.toLowerCase().replaceAll(' ', '_');
      final ref = _productsRef.doc(docId);
      batch.set(
        ref,
        {
          'name': p['name'],
          'description': p['description'],
          'iconUrl': '',
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    // Default Brands Master
    final defaultBrands = [
      'PencilAi',
      'Teachmintx',
      'Maxhub',
      'Evota',
      'LG',
      'Samsung',
      'ViewSonic',
      'BenQ',
      'Logitech',
      'Aver',
    ];

    for (final b in defaultBrands) {
      final docId = b.toLowerCase().replaceAll(' ', '_');
      final ref = _brandsRef.doc(docId);
      batch.set(
        ref,
        {
          'name': b,
          'logoUrl': '',
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    await batch.commit();
  }
}


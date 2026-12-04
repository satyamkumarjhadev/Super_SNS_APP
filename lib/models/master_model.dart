import 'package:cloud_firestore/cloud_firestore.dart';

class ProductMasterModel {
  final String id;
  final String name;
  final String description;
  final String iconUrl;
  final bool isActive;
  final DateTime? createdAt;

  ProductMasterModel({
    required this.id,
    required this.name,
    this.description = '',
    this.iconUrl = '',
    this.isActive = true,
    this.createdAt,
  });

  factory ProductMasterModel.fromDoc(Map<String, dynamic> doc, String docId) {
    DateTime? created;
    if (doc['createdAt'] is Timestamp) {
      created = (doc['createdAt'] as Timestamp).toDate();
    }
    return ProductMasterModel(
      id: docId,
      name: doc['name'] ?? '',
      description: doc['description'] ?? '',
      iconUrl: doc['iconUrl'] ?? '',
      isActive: doc['isActive'] ?? true,
      createdAt: created,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'iconUrl': iconUrl,
      'isActive': isActive,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

class BrandMasterModel {
  final String id;
  final String name;
  final String logoUrl;
  final bool isActive;
  final DateTime? createdAt;

  BrandMasterModel({
    required this.id,
    required this.name,
    this.logoUrl = '',
    this.isActive = true,
    this.createdAt,
  });

  factory BrandMasterModel.fromDoc(Map<String, dynamic> doc, String docId) {
    DateTime? created;
    if (doc['createdAt'] is Timestamp) {
      created = (doc['createdAt'] as Timestamp).toDate();
    }
    return BrandMasterModel(
      id: docId,
      name: doc['name'] ?? '',
      logoUrl: doc['logoUrl'] ?? '',
      isActive: doc['isActive'] ?? true,
      createdAt: created,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'logoUrl': logoUrl,
      'isActive': isActive,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}


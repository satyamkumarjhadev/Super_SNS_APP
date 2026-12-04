import 'package:cloud_firestore/cloud_firestore.dart';

class ComplaintModel {
  final String complaintId;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final String locationArea;

  final String productName;
  final String brandName;
  final String modelNo;
  final String serviceType; // 'Installation' | 'Repairing' | 'Service'
  final String remarks;
  final List<String> photoUrls;

  // Status: 'pending_assignment' | 'assigned' | 'in_progress' | 'resolved' | 'cancelled'
  final String status;

  // Assigned Service Provider details
  final String assignedProviderId;
  final String assignedProviderName;
  final String assignedProviderPhone;
  final DateTime? assignedAt;

  // Completion details
  final String completionNotes;
  final DateTime? completedAt;

  final DateTime createdAt;
  final DateTime updatedAt;

  ComplaintModel({
    required this.complaintId,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    this.customerAddress = '',
    required this.locationArea,
    required this.productName,
    required this.brandName,
    this.modelNo = '',
    required this.serviceType,
    required this.remarks,
    this.photoUrls = const [],
    this.status = 'pending_assignment',
    this.assignedProviderId = '',
    this.assignedProviderName = '',
    this.assignedProviderPhone = '',
    this.assignedAt,
    this.completionNotes = '',
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ComplaintModel.fromDoc(Map<String, dynamic> doc, String docId) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      return DateTime.now();
    }

    return ComplaintModel(
      complaintId: docId,
      customerId: doc['customerId'] ?? '',
      customerName: doc['customerName'] ?? '',
      customerPhone: doc['customerPhone'] ?? '',
      customerAddress: doc['customerAddress'] ?? '',
      locationArea: doc['locationArea'] ?? '',
      productName: doc['productName'] ?? '',
      brandName: doc['brandName'] ?? '',
      modelNo: doc['modelNo'] ?? '',
      serviceType: doc['serviceType'] ?? 'Service',
      remarks: doc['remarks'] ?? '',
      photoUrls: List<String>.from(doc['photoUrls'] ?? []),
      status: doc['status'] ?? 'pending_assignment',
      assignedProviderId: doc['assignedProviderId'] ?? '',
      assignedProviderName: doc['assignedProviderName'] ?? '',
      assignedProviderPhone: doc['assignedProviderPhone'] ?? '',
      assignedAt: doc['assignedAt'] != null ? parseDate(doc['assignedAt']) : null,
      completionNotes: doc['completionNotes'] ?? '',
      completedAt: doc['completedAt'] != null ? parseDate(doc['completedAt']) : null,
      createdAt: parseDate(doc['createdAt']),
      updatedAt: parseDate(doc['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerAddress': customerAddress,
      'locationArea': locationArea,
      'productName': productName,
      'brandName': brandName,
      'modelNo': modelNo,
      'serviceType': serviceType,
      'remarks': remarks,
      'photoUrls': photoUrls,
      'status': status,
      'assignedProviderId': assignedProviderId,
      'assignedProviderName': assignedProviderName,
      'assignedProviderPhone': assignedProviderPhone,
      'assignedAt': assignedAt != null ? Timestamp.fromDate(assignedAt!) : null,
      'completionNotes': completionNotes,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}


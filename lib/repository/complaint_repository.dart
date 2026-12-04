import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:khujo_app/models/complaint_model.dart';

class ComplaintRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  CollectionReference get _complaintsRef =>
      _firestore.collection('complaints');

  // Upload Photo to Firebase Storage
  Future<String> uploadComplaintPhoto({
    required File imageFile,
    required String customerId,
  }) async {
    final fileName =
        'complaint_${customerId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage.ref().child('complaints/$customerId/$fileName');
    final uploadTask = await ref.putFile(imageFile);
    return await uploadTask.ref.getDownloadURL();
  }

  // Create New Complaint / Ticket
  Future<String> createComplaint({
    required String customerId,
    required String customerName,
    required String customerPhone,
    required String customerAddress,
    required String locationArea,
    required String productName,
    required String brandName,
    required String modelNo,
    required String serviceType,
    required String remarks,
    required List<String> photoUrls,
  }) async {
    final now = DateTime.now();
    final docRef = _complaintsRef.doc();

    final complaint = ComplaintModel(
      complaintId: docRef.id,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      customerAddress: customerAddress,
      locationArea: locationArea,
      productName: productName,
      brandName: brandName,
      modelNo: modelNo,
      serviceType: serviceType,
      remarks: remarks,
      photoUrls: photoUrls,
      status: 'pending_assignment',
      createdAt: now,
      updatedAt: now,
    );

    await docRef.set(complaint.toMap());
    return docRef.id;
  }

  // Stream Customer Complaints
  Stream<List<ComplaintModel>> getCustomerComplaints(String customerId) {
    return _complaintsRef
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) {
        return ComplaintModel.fromDoc(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
      // Sort in memory by createdAt descending
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  // Admin: Stream All Complaints with optional status filter
  Stream<List<ComplaintModel>> getAllComplaints({String? statusFilter}) {
    Query query = _complaintsRef;
    if (statusFilter != null && statusFilter != 'all') {
      query = query.where('status', isEqualTo: statusFilter);
    }
    return query.snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) {
        return ComplaintModel.fromDoc(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  // Service Provider: Stream Assigned Complaints
  Stream<List<ComplaintModel>> getAssignedComplaints(String providerId) {
    return _complaintsRef
        .where('assignedProviderId', isEqualTo: providerId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) {
        return ComplaintModel.fromDoc(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );
      }).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  // Admin: Assign Ticket to Service Provider
  Future<void> assignComplaintToProvider({
    required String complaintId,
    required String providerId,
    required String providerName,
    required String providerPhone,
  }) async {
    await _complaintsRef.doc(complaintId).update({
      'assignedProviderId': providerId,
      'assignedProviderName': providerName,
      'assignedProviderPhone': providerPhone,
      'assignedAt': FieldValue.serverTimestamp(),
      'status': 'assigned',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Service Provider: Accept assigned ticket
  Future<void> acceptComplaint({
    required String complaintId,
  }) async {
    await _complaintsRef.doc(complaintId).update({
      'status': 'accepted',
      'acceptedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Service Provider: Reject / Decline assigned ticket (returns to Admin)
  Future<void> rejectComplaint({
    required String complaintId,
    String reason = '',
  }) async {
    await _complaintsRef.doc(complaintId).update({
      'status': 'pending_assignment',
      'assignedProviderId': '',
      'assignedProviderName': '',
      'assignedProviderPhone': '',
      'assignedAt': null,
      'lastRejectionReason': reason,
      'rejectedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update Status (e.g. 'in_progress', 'resolved', 'cancelled')
  Future<void> updateComplaintStatus({
    required String complaintId,
    required String status,
    String? completionNotes,
  }) async {
    final Map<String, dynamic> data = {
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (completionNotes != null) {
      data['completionNotes'] = completionNotes;
    }
    if (status == 'resolved') {
      data['completedAt'] = FieldValue.serverTimestamp();
    }

    await _complaintsRef.doc(complaintId).update(data);
  }
}


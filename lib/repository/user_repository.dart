import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:khujo_app/models/user_model.dart';

class UserRepository {
  final _firestore = FirebaseFirestore.instance;

  // ✅ Get user data by ID (stream)
  Stream<UserModel> getUserDataById(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((
      snapshot,
    ) {
      if (snapshot.exists) {
        final data = snapshot.data() as Map<String, dynamic>;
        return UserModel.fromDoc(data, snapshot.id);
      } else {
        throw Exception("User not found");
      }
    });
  }

  // Admin: Get all service providers (case-insensitive & robust)
  Stream<List<UserModel>> getAllServiceProviders() {
    return _firestore.collection('users').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromDoc(doc.data() as Map<String, dynamic>, doc.id))
          .where((u) =>
              u.userType.trim().toLowerCase() == 'service provider' ||
              u.userRoles.any((r) => r.trim().toLowerCase() == 'service provider'))
          .toList();
    });
  }

  // Admin: Get all service providers pending approval
  Stream<List<UserModel>> getPendingServiceProviders() {
    return _firestore
        .collection('users')
        .where('userType', isEqualTo: 'Service Provider')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromDoc(doc.data(), doc.id))
          .toList();
    });
  }

  // Admin: Get all users with optional filter
  Stream<List<UserModel>> getAllUsers({String? filterType}) {
    Query query = _firestore.collection('users');
    if (filterType != null && filterType.isNotEmpty) {
      query = query.where('userType', isEqualTo: filterType);
    }
    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromDoc(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    });
  }

  // Admin: Approve or Reject a Service Provider
  Future<void> updateProviderApproval({
    required String uid,
    required bool isApproved,
    required String status,
  }) async {
    await _firestore.collection('users').doc(uid).update({
      'isApprovedByAdmin': isApproved,
      'approvalStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateProviderApprovalStatus({
    required String userId,
    required String status,
  }) async {
    await updateProviderApproval(
      uid: userId,
      isApproved: status == 'approved',
      status: status,
    );
  }
}
